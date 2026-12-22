RIG_W,RIG_H=1280,900
local L=dofile("./app.lua") local RIG,app=L.RIG,L.app
RIG.first=RIG.snap()
local Deck=require("core.seq.deck") local st=app.sequencer
local n,bad=0,0
local function ok(w,c,x) n=n+1 if not c then bad=bad+1 print("FAIL "..w..(x~=nil and ("  got "..tostring(x)) or "")) end end
local function D() return Deck.open(st,L.root) end
local function on(a,b) return D().seq.pattern[a][b]==1 end
local function shot(name) RIG.save("s_"..name..".jsonl") end
local function T(i) local n=0 for _,t in ipairs(RIG.tracks) do if t.fx[1] and t.fx[1].file then n=n+1 if n==i then return t end end end end
L.go(20)
-- steps
L.step(1,1) ok("step on",on(1,1)) 
L.go(30) ok("undo point for the step",RIG.undo[#RIG.undo]=="Kit Maker: edit pattern",RIG.undo[#RIG.undo])
L.press("##undo") L.go(5) ok("undone",not on(1,1))
L.press("##redo") L.go(5) ok("redone",on(1,1))
local x1,y1=L.cell(5,1) local x2=L.cell(5,16) L.drag(x1,y1,x2,y1,20) local c=0 for i=1,16 do c=c+(on(5,i) and 1 or 0) end ok("paint 16",c==16,c)
L.drag(x1,y1,x2,y1,3) c=0 for i=1,16 do c=c+(on(5,i) and 1 or 0) end ok("wipe with a fast drag",c==0,c)
L.beat() shot("beat")
-- pages
L.press("##deck_pages2") ok("page B",D().slot==2,D().slot) c=0 for i=1,16 do c=c+(on(1,i) and 1 or 0) end ok("B is empty",c==0,c) L.step(2,3)
L.press("##deck_pages1") ok("A still has its beat",on(6,1)) ok("B's step not in A",not on(2,3))
-- copy page A to C
L.press("##deck_more") L.away() shot("pagemenu") L.press("##deck_pcopy") L.press("##deck_pages3") L.press("##deck_more") L.press("##deck_ppaste") ok("pasted",on(6,1) and D().slot==3)
L.press("##deck_more") L.press("##deck_pclear") ok("cleared",not on(6,1)) L.press("##deck_pages1")
-- mute solo
L.press("##mute_3") ok("muted",Deck.lane_cfg(D(),3).muted==true) L.press("##mute_3") ok("unmuted",not Deck.lane_cfg(D(),3).muted)
L.press("##solo_1") ok("solo",Deck.any_solo(D())==true) shot("solo") L.press("##solo_1") ok("no solo",not Deck.any_solo(D()))
-- cycle length
local q=L.rect("##cycle_6") local gx=L.cell(6,12) L.drag(q.x+4,q.y+12,gx+8,q.y+12,10) local cfg=Deck.lane_cfg(D(),6) ok("cycle 12",cfg.cycle_steps==12,require("core.json").encode(cfg):match('"cyc[^,]+')) shot("cycle")
-- bars
L.press("##lane_6") local b=L.rect("##step_bars") L.drag(b.x+5,b.y+10,b.x+b.w-40,b.y+b.h-10,16) shot("bars")
L.press("##step_param") L.away() shot("param") local ids={} for k,v in pairs(RIG.rects) do if v.frame==RIG.frame and k:match("^##sp_") then ids[#ids+1]=k end end table.sort(ids) print("params "..table.concat(ids," "))
RIG.keys[RIG.const("Key_Escape")]=true L.go(2)
for _,id in ipairs(ids) do L.press("##step_param") L.press(id) RIG.keys[RIG.const("Key_Escape")]=true L.go(2) b=L.rect("##step_bars") L.drag(b.x+5,b.y+20,b.x+60,b.y+b.h-20,4) end L.press("##step_param") L.press(ids[#ids])
-- lane settings
L.press("##lane_set") L.go(2) L.away() shot("lanesettings") local ls={} for k,v in pairs(RIG.rects) do if v.frame==RIG.frame and v.win:find("lane_settings") then ls[#ls+1]=k end end table.sort(ls)
for _,id in ipairs(ls) do if RIG.rects[id].frame~=RIG.frame then RIG.keys[RIG.const("Key_Escape")]=true L.go(2) L.press("##lane_set") end L.press(id,.7) end
RIG.keys[RIG.const("Key_Escape")]=true L.go(3)
-- lane menu
L.press("##lane_2",nil,nil,1) L.away() shot("lanemenu") L.over("##ln_fill") L.go(2) L.away_=nil RIG.save("s_fill.jsonl") L.press("##ln_fill_4") ok("every 4th",on(2,1) and on(2,5) and not on(2,2))
L.press("##lane_2",nil,nil,1) L.press("##ln_copy") L.press("##lane_10",nil,nil,1) L.press("##ln_paste") ok("lane pasted",on(10,5)) L.press("##lane_10",nil,nil,1) L.press("##ln_clear") ok("lane cleared",not on(10,5))
-- presets
L.press("##deck_preset") L.away() shot("presetmenu0") L.press("##deck_save") L.go(3) local p=D() ok("preset saved",p.preset==1,p.preset)
L.press("##deck_preset") L.press("##deck_save_new") L.go(3) ok("second preset",D().preset==2,D().preset)
shot("rename") L.press("##deck_name") RIG.typed=" Funk" L.go(2) L.press("##deck_ok") L.go(3) ok("named",Deck.preset_name(D(),2):find("Funk")~=nil,Deck.preset_name(D(),2))
L.press("##deck_preset") L.away() shot("presetmenu") L.press("##deck_preset_1") ok("preset 1 loaded",D().preset==1)
L.press("##deck_preset") L.press("##deck_new") L.go(3) ok("new empty",not on(6,1)) L.press("##deck_preset") L.press("##deck_preset_1") ok("and back",on(6,1))
-- transport
L.away() L.press("##foot_play") ok("plays",st.playing==true) L.go(40) shot("playing")
L.press("##page2") L.go(10) ok("plays on in Make kits",st.playing==true) L.press("##page3") L.go(10) ok("plays on in the library",st.playing==true) L.press("##page1") L.go(5)
L.press("##foot_play") ok("stops",st.playing==false)
L.go(1) RIG.mx,RIG.my=5,5 L.key("Space") ok("space plays",st.playing==true) L.key("Space") ok("space stops",st.playing==false)
L.press("##foot_swing") L.away() shot("swingmenu") local g for k,v in pairs(RIG.rects) do if v.frame==RIG.frame and k:find("Swing 54") then g=k break end end print("groove "..tostring(g)) if g then L.press(g) ok("groove set",D().seq.groove~=nil) ok("lanes follow",Deck.groove_lanes(D())>0) end
q=L.rect("##foot_amount") local a0=D().seq.groove_amount L.drag(q.x+30,q.y+15,q.x+60,q.y+15,10) ok("amount moved",D().seq.groove_amount~=a0,D().seq.groove_amount) 
q=L.rect("##foot_volume") L.drag(q.x+40,q.y+15,q.x+20,q.y+15,10) print("volume "..require("core.json").encode({v=L.root.val.D_VOL}))
L.press("##foot_export") ok("midi item",(RIG.items or 0)>=1 and (RIG.nnotes or 0)>10,RIG.nnotes) L.go(5)
L.press("##foot_song2") L.go(4) shot("song") ok("song row",app.song_open==true) L.press("##song_2") L.go(2) L.away() shot("songpop") L.press("##song_p2_2") L.key("Escape")
L.press("##foot_play") L.go(300) ok("song plays",st.playing==true) L.press("##foot_play") L.press("##foot_song1")
L.press("##foot_follow1") ok("follow",D().follow==true) L.press("##foot_play") ok("REAPER plays",RIG.playstate==1) L.go(20) ok("we play along",st.playing==true) L.press("##foot_play") L.go(5) ok("REAPER stopped",RIG.playstate==0 and not st.playing) L.press("##foot_follow2") ok("free",not D().follow)
L.press("##foot_more_btn") L.away() shot("footmore") L.press("##fm_stop")
-- pads
L.press("##pad_3") L.go(3) ok("pad 3 heard",(RIG.previews or 0)>0) shot("pad3")
L.press("##pad_3",nil,nil,1) L.away() shot("padmenu") L.key("Escape")
local before=L.root and T(1).fx[1].file L.press("##roll") L.go(5) ok("roll changed pad 1",T(1).fx[1].file~=before,T(1).fx[1].file) L.press("##undo") L.go(5) ok("roll undone",T(1).fx[1].file==before,T(1).fx[1].file)
L.press("##pad_3") L.press("##lock_one") L.go(3) shot("locked") before=T(3).fx[1].file L.press("##roll") L.go(5) ok("locked pad kept",T(3).fx[1].file==before)
L.press("##pad_4") before=T(4).fx[1].file local other=T(2).fx[1].file for _=1,4 do L.press("##roll_one") end ok("one rolled",T(2).fx[1].file==other)
-- browser
L.press("##strip_search") RIG.typed="cowbell" L.go(3) L.away() shot("search") L.press("##file_2") L.go(2) ok("auditioned",RIG.last_preview and RIG.last_preview:find("Cowbell")~=nil,RIG.last_preview) L.press("##strip_load") L.go(3) ok("loaded",T(4).fx[1].file:find("Cowbell")~=nil,T(4).fx[1].file)
local f=L.rect("##file_3") local p9=RIG.rects["##pad_16"] L.drag(f.x+60,f.y+15,p9.x+30,p9.y+30,14) L.go(4) ok("dropped on pad 16",T(16).fx[1].file:find("Cowbell")~=nil,T(16).fx[1].file)
before=T(1).fx[1].file f=L.rect("##file_4") L.drag(f.x+60,f.y+15,700,700,14) L.go(4) ok("dropped nowhere",T(1).fx[1].file==before)
f=L.rect("##file_4") local ln=RIG.rects["##lane_1"] L.drag(f.x+60,f.y+15,ln.x+40,ln.y+12,14) L.go(4) print("dropped on lane 1 -> "..T(1).fx[1].file)
L.press("##strip_clear") for i=1,8 do L.press("##kind_"..i) end L.press("##kind_1")
-- drag pad to pad
local a=T(1).fx[1].file local pa,pb=L.rect("##pad_1"),L.rect("##pad_2") L.drag(pa.x+30,pa.y+30,pb.x+30,pb.y+30,10) L.go(4) print("pad1 onto pad2: "..T(1).fx[1].file.." | "..T(2).fx[1].file)
-- pad editor
L.press("##pad_1") L.go(3) local P=T(1).fx[1].p local names={pitch=15,pan=1,volume=0,attack=9,decay=21,sustain=22,release=10}
for k,i in pairs(names) do local o=P[i] q=L.rect("##pk_"..k) P=T(1).fx[1].p L.drag(q.x+29,q.y+20,q.x+29,q.y+((o>.5) and 60 or -20),8) P=T(1).fx[1].p ok("knob "..k,P[i]~=o,o) end
L.go(30) local u=#RIG.undo q=L.rect("##edge_start") L.drag(q.x+5,q.y+30,q.x+105,q.y+30,10) L.go(30) ok("start moved",T(1).fx[1].p[13]>0.1,T(1).fx[1].p[13]) ok("one undo point",#RIG.undo==u+1,#RIG.undo-u) shot("edited")
q=L.rect("##edge_end") L.drag(q.x+5,q.y+60,q.x-200,q.y+60,10) ok("end moved",T(1).fx[1].p[14]<0.9) RIG.dbl=true L.over("##pk_pitch") RIG.down[0]=true RIG.dbl=true L.go() RIG.down[0]=false L.go(2) ok("double click: pitch to zero",math.abs(T(1).fx[1].p[15]-.5)<.001,T(1).fx[1].p[15])
-- big pads, hidden browser, euclid
L.press("##big") L.away() L.go(20) shot("big") L.press("##pad_7") L.press("##big") L.press("##strip_hide") L.away() L.go(3) shot("hidden") L.press("##strip_show")
L.press("##deck_mode2") L.away() L.go(10) shot("euclid") L.press("##foot_play") L.go(40) ok("euclid plays",st.playing==true) shot("euclidplay") L.press("##foot_play")
do local D=Deck.open(st,L.root) L.press("##pad_6") L.go(3) L.press("##tk_euclid_lane_solo") ok("euclid solo",Deck.solo_map(D)[6]==true) L.press("##pad_12",.5,.5,1) L.go(2) L.press("##pm_solo") L.go(2) ok("solo from the pad menu",Deck.solo_map(D)[12]==true) Deck.solo(D,6) Deck.solo(D,12) end
L.press("##deck_mode1") L.go(3) ok("steps again",Deck.mode(st)=="step")
L.press("##kit") L.away() shot("kitmenu") L.press("##kit_2") L.go(20) shot("kit2") ok("second kit",not (Deck.open(st,L.kit2).seq.pattern[6][1]==1))
L.press("##settings_btn") L.away() shot("settings") L.key("Escape")
L.press("##page2") L.away() L.go(3) shot("make") L.press("##make2") L.away() L.go(3) shot("builder") L.press("##page3") L.away() L.go(5) shot("library") L.press("##close") ok("closes",L.go(1)==false or app.request_close)
print(n.." checks, "..bad.." failed, "..tostring(RIG.nerr or 0).." rig errors")
