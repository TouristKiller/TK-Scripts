-- Moving, swapping and copying pads: by dragging, from the menu and with the
-- button. Everything that belongs to a pad has to come along, and one undo has
-- to bring all of it back.
RIG_W,RIG_H=tonumber(arg[3]) or 1280,tonumber(arg[4]) or 900
local kind=arg[2] or "tracks" ENGINE=kind~="rs5k" and kind or nil
local L=dofile("./app.lua") local RIG,app=L.RIG,L.app
local r,json=reaper,require("core.json")
local Kit,Drum,Deck,RS5K=require("ui.machine.kit"),require("core.drum"),require("core.seq.deck"),require("core.rs5k")
local Params,PadBase,Tracks=require("core.seq.rs5k_params"),require("core.seq.pad_base"),require("core.seq.tracks")
local Patterns,Euclid=require("core.seq.patterns"),require("core.seq.euclid")
local n,bad=0,0 local function ok(w,c,x) n=n+1 if not c then bad=bad+1 print("FAIL "..w..(x~=nil and ("  got "..tostring(x)) or "")) end end
local state=app.sequencer
L.go(30)
local function pad(p) return Kit.open(app).pads[p] end
local function file(p) return (tostring(pad(p).path):match("[^/]*$")) end
local function deck() return Deck.open(state,L.root) end
local function base(p,k) return PadBase.get(pad(p).row.track,pad(p).row.fx,k) end
local function steps(p,seq) local o={} for i=1,16 do o[i]=(seq or deck().seq).pattern[p][i] end return table.concat(o) end
-- all of a pad in one line, whatever kind of kit it is in
local function what(p)
  local q=pad(p) local row=q.row local o={file(p),q.name}
  for _,k in ipairs{"pitch","pan","volume","attack","release"} do o[#o+1]=string.format("%s %.3f",k,base(p,k)) end
  local a,b=RS5K.get_range(row.track,row.fx) o[#o+1]=string.format("%.3f-%.3f",a,b)
  if Drum.is(row.fx) then for _,k in ipairs{"Choke","Filter","Decay","Play"} do o[#o+1]=string.format("%s %.3f",k,Drum.get(row.track,row.fx,k)) end end
  if not row.container then o[#o+1]=string.format("vol %.3f",r.GetMediaTrackInfo_Value(row.track,"D_VOL")) local fx={} for i=0,r.TrackFX_GetCount(row.track)-1 do fx[#fx+1]=select(2,r.TrackFX_GetFXName(row.track,i,"")) end o[#o+1]="["..table.concat(fx,",").."]" end
  return table.concat(o," | ") end
-- the place of a pad: its note, its track, its lane, and who hears its output
local function place(p)
  local row=pad(p).row if row.note~=35+p then return "note "..tostring(row.note) end
  if row.container then return end
  if Tracks.collect_lane_tracks(L.root)[p]~=row.track then return "lane" end
  if Drum.is(row.fx) then local bus=require("core.seq_bus").find_bus(L.root)
    if math.floor(Drum.get(row.track,row.fx,"Output")+.5)~=p-1 then return "output" end
    for i=0,r.GetTrackNumSends(bus,0)-1 do if r.GetTrackSendInfo_Value(bus,0,i,"P_DESTTRACK")==row.track then local c=r.GetTrackSendInfo_Value(bus,0,i,"I_SRCCHAN") return c~=(p-1)*2 and "send "..c or nil end end return "no send" end end
local function all_placed(w) for p=1,16 do if pad(p).row then local x=place(p) if x then ok(w..": place of pad "..p,false,x) return end end end ok(w..": places",true) end
local function depths() local o={} for i,t in ipairs(RIG.tracks) do o[i]=math.floor(t.val.I_FOLDERDEPTH or 0) end return table.concat(o," ") end

-- something to tell the pads by
do local a,b=pad(1),pad(3)
  Params.set_pad_base(a.row.track,a.row.fx,"pitch",-5) Params.set_pad_base(b.row.track,b.row.fx,"pan",40) RS5K.set_range(b.row.track,b.row.fx,.1,.8)
  if Drum.is(a.row.fx) then Drum.set(a.row.track,a.row.fx,"Choke",3) Drum.set(b.row.track,b.row.fx,"Filter",-30) end
  if not a.row.container then r.SetMediaTrackInfo_Value(a.row.track,"D_VOL",.5) r.TrackFX_AddByName(a.row.track,"ReaComp",false,-1) end
  r.SetTrackMIDINoteNameEx(0,L.root,36,-1,"Kick") r.SetTrackMIDINoteNameEx(0,L.root,38,-1,"Snare") end
L.beat() Kit.lock(app,1,true) L.go(30)
-- page B has steps as well, and so have the rings
do local D=deck() Deck.page(D,2) D=deck() D.seq.pattern[1][2]=1 D.seq.pattern[3][5]=1 Deck.save(D) L.go(3) Deck.page(deck(),1) L.go(3)
  local E=Euclid.euclid_load(L.root) E.lanes[1].pulses,E.lanes[3].pulses=7,2 E.lanes[1].pitch_rand_level=2 Euclid.euclid_save(L.root,E) state.euclid_cache_guid=nil L.go(3) end
Deck.solo_map(deck())[3]=true
L.go(40) RIG.point("start") L.go(3)
local one,three,s1,s3=what(1),what(3),steps(1),steps(3) local tr=depths()
local function centre(id) local q=L.rect(id) return q.x+q.w/2,q.y+q.h/2 end
local function drag(a,b,ctrl,hold) local x,y=centre("##pad_"..a) local u,v=centre("##pad_"..b) L.at(x,y) RIG.down[0]=true L.go() if ctrl then RIG.mods=RIG.const("Mod_Ctrl") end
  for i=1,6 do L.at(x+(u-x)*i/6,y+(v-y)*i/6) end if hold then hold() end RIG.down[0]=false L.go(1) RIG.mods=0 L.go(12) end

-- dragging one onto the other
local u=#RIG.undo
drag(1,3,false,function() if arg[5] then RIG.save(arg[5].."drag.jsonl") end end)
ok("one is on three",what(3)==one,what(3)) ok("three is on one",what(1)==three,what(1)) ok("one point",#RIG.undo==u+1,#RIG.undo-u) ok("its name",RIG.undo[#RIG.undo]:find("Swap pads 1 and 3",1,true)~=nil,RIG.undo[#RIG.undo])
ok("steps",steps(3)==s1 and steps(1)==s3) all_placed("swap") ok("folders",depths()==tr,depths())
ok("lock",Kit.locked(app,3) and not Kit.locked(app,1)) ok("chosen",Kit.selected(app)==3,Kit.selected(app)) ok("solo",Deck.solo_map(deck())[1]==true and not Deck.solo_map(deck())[3])
local function page_b() return state.working_patterns_by_guid[L.root.guid][0][2] end
ok("page B",page_b().pattern[3][2]==1 and page_b().pattern[1][5]==1 and page_b().pattern[1][2]==0)
do local E=Euclid.euclid_load(L.root) ok("rings",E.lanes[3].pulses==7 and E.lanes[1].pulses==2) ok("chance goes by the old number",E.lanes[3].rand_lane==1) end
ok("note names",r.GetTrackMIDINoteNameEx(0,L.root,36,0)=="Snare" and r.GetTrackMIDINoteNameEx(0,L.root,38,0)=="Kick")
L.key("F5") L.go(40) ok("no more points",#RIG.undo==u+1,#RIG.undo-u)
L.press("##undo") L.go(40)
ok("undone",what(1)==one and what(3)==three,what(1)) ok("steps undone",steps(1)==s1 and steps(3)==s3) ok("solo undone",Deck.solo_map(deck())[3]==true and not Deck.solo_map(deck())[1]) ok("page B undone",page_b().pattern[1][2]==1 and page_b().pattern[3][5]==1) ok("lock undone",Kit.locked(app,1)) ok("places undone",not place(1) or kind=="tracks",place(1))
L.press("##redo") L.go(40) ok("redone",what(3)==one and steps(3)==s1 and Deck.solo_map(deck())[1]==true)
drag(3,1) ok("and back by hand",what(1)==one and what(3)==three and steps(1)==s1) all_placed("back") do local E=Euclid.euclid_load(L.root) ok("its own chance again",E.lanes[1].rand_lane==nil) end

-- onto the empty pad at the end of the folder, and from there
ok("sixteen is empty",pad(16).empty) u=#RIG.undo drag(1,16) ok("moved to 16",what(16)==one,what(16)) ok("one is empty",pad(1).empty,file(1)) ok("a move",RIG.undo[#RIG.undo]:find("Move pad 1 to 16",1,true)~=nil,RIG.undo[#RIG.undo]) ok("one point for it",#RIG.undo==u+1,#RIG.undo-u) ok("folders at the end",depths()==tr,depths()) all_placed("move")
u=#RIG.undo drag(1,2) ok("nothing to drag on an empty pad",#RIG.undo==u) drag(16,1) ok("back from 16",what(1)==one,what(1)) ok("folders still",depths()==tr,depths()) all_placed("back from 16")

-- a drag that is given up
u=#RIG.undo drag(1,3,false,function() L.key("Escape") end) ok("Esc gives it up",#RIG.undo==u and what(1)==one) ok("and the window stays",not app.want_close)
do local x,y=centre("##pad_1") L.drag(x,y,x+6,y+5,3) L.go(5) ok("a click that slips is a click",#RIG.undo==u) L.drag(x,y,600,5,5) L.go(5) ok("let go elsewhere",#RIG.undo==u and what(1)==one) end

-- copies
local s5,five=steps(5),what(5) u=#RIG.undo
drag(1,5,true) ok("a copy",what(5)==one,what(5)) ok("it stayed too",what(1)==one) ok("its steps stayed",steps(5)==s5 and steps(1)==s1) ok("no lock on a copy",not Kit.locked(app,5)) ok("point for the copy",#RIG.undo==u+1 and RIG.undo[#RIG.undo]:find("Copy pad 1 to 5",1,true)~=nil,RIG.undo[#RIG.undo]) all_placed("copy") ok("folders after a copy",depths()==tr)
L.press("##undo") L.go(40) ok("copy undone",what(5)==five,what(5))

-- the menu and the button
L.press("##pad_3",nil,nil,1) L.over("##pm_Move to") L.go(3) if arg[5] then RIG.save(arg[5].."menu.jsonl") end L.press("##pm_6") L.go(12) ok("menu: move",what(6)==three,what(6)) all_placed("menu")
L.press("##undo") L.go(40)
L.press("##pad_3") L.go(3)
if RIG.rects["##move_one"] and RIG.rects["##move_one"].frame==RIG.frame then L.press("##move_one") if arg[5] then RIG.save(arg[5].."button.jsonl") end L.over("##mo_Copy to") L.go(3) L.press("##mo_6") L.go(12) ok("button: copy",what(6)==three and what(3)==three,what(6)) L.press("##undo") L.go(40) end

-- while it plays, on a preset, and pages of it that were never opened
do state.pattern_library=Patterns.normalize_global_patterns(state.pattern_library) local D=deck() Deck.save_preset(D,true) L.go(3) D=deck() ok("on a preset",D.preset>0,D.preset)
  state.working_patterns_by_guid[L.root.guid][D.preset]=nil local lib=state.pattern_library[D.preset] lib.patterns[2]=Patterns.sanitize_sequence(lib.patterns[2]) lib.patterns[2].pattern[1][9]=1
  L.key("Space") L.go(10) ok("plays",state.playing) drag(1,3) ok("still plays",state.playing) ok("swapped while playing",what(3)==one,what(3))
  Deck.page(deck(),2) ok("page B of the preset too",deck().seq.pattern[3][9]==1 and deck().seq.pattern[1][9]==0) Deck.page(deck(),1) ok("the preset itself stays",lib.patterns[2].pattern[1][9]==1)
  L.key("Space") L.go(30) L.press("##undo") L.go(5) while steps(1)~=s1 and (r.Undo_CanUndo2() or "open")~="open" do L.press("##undo") L.go(5) end L.go(8)
  Deck.page(deck(),2) ok("undone on the preset too",deck().seq.pattern[1][9]==1 and deck().seq.pattern[3][9]==0) Deck.page(deck(),1) L.go(5) end

-- beside the Library
app.set_view("browser") L.go(8) if RIG.rects["##pad_1"].frame==RIG.frame then one,three=what(1),what(3) drag(1,3) ok("beside the Library",what(3)==one and what(1)==three,what(3)) all_placed("library") end
print("moves "..kind.." "..RIG_W..": "..n.." checks, "..bad.." failed, "..tostring(RIG.nerr or 0).." rig errors")
