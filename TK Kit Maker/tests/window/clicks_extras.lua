-- What came with the longer patterns: the bars, fills, playing it in, humanize.
RIG_W,RIG_H=tonumber(arg[3]) or 1280,tonumber(arg[4]) or 900
ENGINE=arg[2] or "tracks"
local L=dofile("./app.lua") local RIG,app=L.RIG,L.app
local Deck,Kit,Record=require("core.seq.deck"),require("ui.machine.kit"),require("core.seq.record")
local n,bad=0,0
local function ok(w,c,x) n=n+1 if not c then bad=bad+1 print("FAIL "..w..(x~=nil and ("  got "..tostring(x)) or "")) end end
local st=app.sequencer
local function D() return Deck.open(st,L.root) end
local function pic(name) if arg[5] then RIG.save(arg[5]..name..".jsonl") end end
local function shown(id) local q=RIG.rects[id] return q~=nil and q.frame==RIG.frame end
-- a click in the grid: lane, column, on the bar that is in view
local function cell(lane,col,mods) local q=L.rect("##steps") RIG.mods=mods or 0 L.at(q.x+(col-.5)*q.w/16,q.y+(lane-.5)*q.h/16) RIG.down[0]=true L.go() RIG.down[0]=false L.go(2) RIG.mods=0 end
L.go(30) L.beat() L.go(5)
-- length
local before=#RIG.undo
L.press("##bar_add") L.go(40) ok("two bars",D().steps==32,D().steps) ok("the second is the first again",D().seq.pattern[1][17]==D().seq.pattern[1][1])
ok("one point to undo",#RIG.undo==before+1,#RIG.undo-before) ok("and it is in view",st.bar==2,st.bar)
cell(16,3) ok("a step in the second bar",D().seq.pattern[16][19]==1 and D().seq.pattern[16][3]==0) L.away() pic("two")
L.press("##bar_1") ok("the first bar",st.bar==1 and st.follow_bars==false) cell(16,4) ok("a step in the first",D().seq.pattern[16][4]==1 and D().seq.pattern[16][20]==0)
L.press("##bar_2",nil,nil,1) L.press("##bar_copy") L.press("##bar_1",nil,nil,1) L.press("##bar_paste") ok("a bar copied",D().seq.pattern[16][3]==1 and D().seq.pattern[16][4]==0)
L.press("##bar_1",nil,nil,1) L.press("##bar_clear") local c=0 for l=1,16 do for s=1,16 do c=c+D().seq.pattern[l][s] end end ok("a bar cleared",c==0,c)
L.go(40) L.press("##undo") L.go(5) ok("and back",D().seq.pattern[16][3]==1)
L.press("##deck_length") L.press("##len_4") L.go(2) ok("four bars",D().steps==64,D().steps) L.away() pic("four")
L.press("##bar_4") L.go(2) ok("the fourth in view",st.bar==4)
L.press("##bar_follow") ok("following",st.follow_bars==true)
-- it plays, and the screen goes along
L.over("##bar_1") L.away() L.key("Space") L.go(5) ok("plays",st.playing==true) ok("shows bar 1",st.bar==1,st.bar) local seen={} for _=1,700 do L.go() seen[st.bar]=true end ok("all four came by",seen[1] and seen[2] and seen[3] and seen[4]) ok("the engine knows",RIG.gm[4]==64,RIG.gm[4])
-- when, and Alt
L.key("Space") L.go(3) L.press("##bar_1") cell(10,9,RIG.const("Mod_Alt")) ok("Alt: only in a fill",D().seq.pattern[10][9]==1 and D().seq.lane_settings[10].step_when[9]==1,D().seq.lane_settings[10].step_when[9])
cell(10,9) ok("off again",D().seq.pattern[10][9]==0) cell(10,9) ok("and plain",D().seq.lane_settings[10].step_when[9]==0)
L.press("##step_param") L.press("##sp_when") L.go(2) local q=L.rect("##step_bars") L.drag(q.x+q.w*8.5/16,q.y+q.h*.5,q.x+q.w*8.5/16,q.y+q.h*.3,4) local w=D().seq.lane_settings[Kit.selected(app)].step_when[9] ok("when by hand",w>3,w) L.away() pic("when")
L.press("##step_param") L.press("##sp_filter") L.go(2) ok("filter per step",D().seq.lane_settings[Kit.selected(app)].param_mode=="filter") q=L.rect("##step_bars") L.drag(q.x+q.w*8.5/16,q.y+q.h*.5,q.x+q.w*8.5/16,q.y+q.h*.9,4) ok("turned down",D().seq.lane_settings[Kit.selected(app)].step_filter[9]<-50)
-- a fill
L.press("##deck_length") L.press("##len_1") L.go(2) ok("a bar again",D().steps==16)
if not shown("##foot_fill") then L.press("##foot_more") L.press("##fm_fill") else L.press("##foot_fill") end L.go(3)
ok("the window to make one",shown("##fill_make2")) pic("fillpop") L.press("##fill_make2") L.go(3) ok("made",Deck.has_fill(D())) L.away() L.press("##fill_every4") L.go(2) ok("every fourth time",D().seq.fill_every==4) pic("fillmade") L.key("Escape") L.go(30) L.away() pic("fill")
ok("in shared memory",RIG.gm[21]==4 or not st.playing)
if shown("##foot_fill") then
L.away() L.key("Space") L.go(20) ok("told the engine",RIG.gm[21]==4,RIG.gm[21]) L.press("##foot_fill") L.go(1) ok("asked for",RIG.gm[20]==1,RIG.gm[20]) pic("filling") L.go(200) ok("and over",RIG.gm[20]==0,RIG.gm[20]) L.key("Space") L.go(3)
L.press("##foot_fill",nil,nil,1) L.go(2) L.press("##fill_clear") L.go(3) ok("taken out",not Deck.has_fill(D())) L.key("Escape") L.go(30) end
-- humanize
if shown("##foot_swing") then L.press("##foot_swing") L.go(2) pic("swing") L.press("##fh_humanize_time",.6) L.press("##fh_humanize_vel",.5) ok("loose",(D().seq.humanize_time or 0)>.2 and D().seq.humanize_vel>.2,D().seq.humanize_time) L.key("Escape") L.go(3) L.away() pic("loose") L.key("Space") L.go(5) ok("the engine gets it",RIG.gm[22]>.2 and RIG.gm[23]>.2,RIG.gm[22]) L.key("Space") L.go(3) end
-- playing it in
L.go(40) D() Deck.clear_page(D()) L.go(40)
local points=#RIG.undo
L.press("##foot_record") L.go(3) ok("recording, and it plays",Record.on(st) and st.playing) ok("the pads listen",Kit.open(app).armed==true) pic("recording")
local function wait_for(step) for _=1,400 do if math.floor((RIG.gm[24] or 0)%16)==step and (RIG.gm[24]%1)<.35 then return end L.go() end ok("came to step "..step,false) end
wait_for(4) L.key("Z") wait_for(12) L.key("2") L.go(20)
ok("Z is pad 1",D().seq.pattern[1][5]==1,table.concat(D().seq.pattern[1])) ok("2 is pad 14",D().seq.pattern[14][13]==1,table.concat(D().seq.pattern[14]))
wait_for(8) L.press("##pad_3") L.go(40) c=0 for s=8,11 do c=c+D().seq.pattern[3][s] end ok("with the mouse",c==1,table.concat(D().seq.pattern[3]))
RIG.midi_in={{77,string.char(0x90,36+4,90),0}} wait_for(0) RIG.midi_in={{78,string.char(0x90,36+5,90),0},{77,string.char(0x90,36+4,90),0}} L.go(20) c=0 for s=1,2 do c=c+D().seq.pattern[6][s] end ok("with a keyboard",c==1,table.concat(D().seq.pattern[6])) ok("as hard as it was struck",D().seq.lane_settings[6].step_velocity[1]==90 or D().seq.lane_settings[6].step_velocity[2]==90)
L.press("##foot_record") L.go(40) ok("the beat goes on",st.playing and not Record.on(st)) ok("no longer listening",not Kit.open(app).armed) ok("one thing to undo",#RIG.undo==points+1,#RIG.undo-points)
L.key("Space") L.go(3) L.press("##undo") L.go(5) ok("the take is gone",D().seq.pattern[1][5]==0 and D().seq.pattern[14][13]==0)
L.press("##foot_record") L.go(5) L.key("Space") L.go(5) ok("stopping ends the take",not Record.on(st) and not Kit.open(app).armed)
-- resampling, as far as it goes without REAPER: what is asked for
L.press("##deck_more") L.over("##deck_resample") L.go(2) ok("a pad to choose",shown("##rs_16")) pic("resample") L.press("##rs_16") ok("asked for",app.resampling~=nil and app.resampling.to==16 and app.resampling.from==nil) app.resampling=nil L.go(3)
L.press("##pad_2",nil,nil,1) L.over("##pm_resample") L.go(2) pic("resample2") L.press("##rs_2") ok("one pad, on itself",app.resampling~=nil and app.resampling.from==2 and app.resampling.to==2) app.resampling=nil L.go(3)
L.press("##kit") L.over("##kit_colours") L.go(2) pic("colours") local u=#RIG.undo L.press("##kit_colour") L.go(2) ok("coloured",#RIG.undo==u+1) L.key("Escape")
print(ENGINE.." "..RIG_W.." extras: "..n.." checks, "..bad.." failed, "..tostring(RIG.nerr or 0).." rig errors")
