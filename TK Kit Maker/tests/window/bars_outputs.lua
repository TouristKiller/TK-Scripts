-- Bars side by side, the steps put away, where a pad comes out, and the space bar.
RIG_W,RIG_H=tonumber(arg[3]) or 1920,tonumber(arg[4]) or 1000
ENGINE=arg[2] or "one" if ENGINE=="rs5k" then ENGINE=nil end
local L=dofile("./app.lua") local RIG,app=L.RIG,L.app local r=reaper
local Kit,Drum,Deck,Out=require("ui.machine.kit"),require("core.drum"),require("core.seq.deck"),require("core.pad_output")
local n,bad=0,0 local function ok(w,c,x) n=n+1 if not c then bad=bad+1 print("FAIL "..w..(x~=nil and ("  got "..tostring(x)) or "")) end end
local function seen(id) local q=RIG.rects[id] return q~=nil and q.frame==RIG.frame end
local function deck() return Deck.open(app.sequencer,L.root) end
local st=app.sequencer
L.go(30) L.beat()
local pitch1=L.rect("##steps").w/16
Deck.set_length(deck(),64) L.go(4)
local function n_steps() return L.rect("##steps").w end
local function shown() L.go(2) local c=0 for b=1,4 do if seen("##bar_"..b) then c=c+1 end end return c end
ok("four bars in the strip",shown()==4)
local function cellat(step,lane,span) local q=L.rect("##steps") return q.x+(step-.5)*q.w/span,q.y+(lane-.5)*q.h/16 end
local function click(x,y) L.at(x,y) RIG.down[0]=true L.go() RIG.down[0]=false L.go(2) end
local function mode(k) L.press("##deck_length") L.press("##bars_"..k) L.away() L.go(3) end
-- which step does a click at the right end reach?
local function reach(span,lane) local x,y=cellat(span,lane,span) local was={} for i=1,64 do was[i]=deck().seq.pattern[lane][i] end click(x,y) for i=1,64 do if deck().seq.pattern[lane][i]~=was[i] then click(x,y) return i end end end
mode("all") if arg[5] then RIG.save(arg[5].."all.jsonl") end
ok("all: the last cell is step 64",reach(64,8)==64,reach(64,8)) ok("no Follow with all in view",not seen("##bar_follow"))
mode("one") ok("one: the last cell is step 16",reach(16,8)==16,reach(16,8)) ok("Follow is there",seen("##bar_follow"))
L.press("##bar_3") ok("bar 3",reach(16,8)==48,reach(16,8))
mode("fit") if arg[5] then RIG.save(arg[5].."fit.jsonl") end
local wide=RIG_W>=1900
if wide then ok("fit: bars 3 and 4 of it",reach(32,8)==64,reach(32,8)) L.press("##bar_1") ok("fit: bars 1 and 2",reach(32,8)==32,reach(32,8))
  Deck.set_length(deck(),48) L.go(3) L.press("##bar_3") ok("three bars: the last page is full",reach(32,8)==48,reach(32,8)) Deck.set_length(deck(),64) L.go(3) L.press("##bar_1") L.go(2)
  -- per step, and the length of a lane
  do L.press("##lane_4") local q=L.rect("##step_bars") click(q.x+31.5*q.w/32,q.y+q.h*.5) local v=deck().seq.lane_settings[4].step_velocity[32] ok("the bars reach step 32",v>50 and v<80,v) end
  do local x,y=cellat(20,5,32) local q=L.rect("##steps") L.drag(q.x+q.w,y,q.x+q.w*20/32,y) end
elseif RIG_W<1500 then ok("fit: one bar here",reach(16,8)==48,reach(16,8)) end
-- follows while it plays
L.press("##bar_1") if seen("##bar_follow") then L.press("##bar_follow") L.away() L.key("Space") L.go(30) local far=0 for _=1,400 do L.go(1) far=math.max(far,st.bar or 1) end ok("it goes along",far>=3,far) L.key("Space") L.go(3) ok("stopped",not st.playing) end
ok("kept",(RIG.ext["TK_Kit_Maker/browser_state"] or ""):find('"bars_shown":"fit"',1,true)~=nil)

-- space everywhere, and the action
for _,v in ipairs{"browser","explosion","builder","machine"} do app.set_view(v) L.go(5) L.away() L.key("Space") ok("space plays on "..v,st.playing==true) L.key("Space") ok("and stops on "..v,not st.playing) end
RIG.ext["TK_Kit_Maker/command"]="toggle" L.go(2) ok("the action plays",st.playing==true) ok("and is done",(RIG.ext["TK_Kit_Maker/command"] or "")=="") RIG.ext["TK_Kit_Maker/command"]="toggle" L.go(2) ok("and stops",not st.playing) ok("alive",tonumber(RIG.ext["TK_Kit_Maker/alive"])~=nil)

-- the steps away
L.press("##steps_away") L.go(4) ok("steps are gone",not seen("##steps")) ok("pads and samples stay",seen("##pad_1") and seen("##strip_col") and (seen("##pad_wave") or RIG_H<800)) if arg[5] then RIG.save(arg[5].."away.jsonl") end
L.key("Space") L.go(20) ok("plays without",st.playing==true) L.key("Space")
if seen("##pads_away") then L.press("##pads_away") L.go(3) ok("only samples",not seen("##pad_1") and seen("##strip_col") and not seen("##strip_hide")) L.press("##pads_back") L.go(3) end
if seen("##strip_hide") then L.press("##strip_hide") L.go(3) ok("only pads",seen("##pad_1") and not seen("##strip_col") and not seen("##pads_away")) L.press("##strip_show") L.go(3) end
L.press("##steps_back") L.go(3) ok("steps are back",seen("##steps"))
L.press("##deck_mode2") L.go(5) if arg[5] then RIG.save(arg[5].."euclid.jsonl") end L.press("##steps_away") L.go(3) ok("rings away",not seen("##deck_mode2")) L.key("Space") L.go(20) ok("rings play on",st.playing==true) L.key("Space") L.press("##steps_back") L.press("##deck_mode1") L.go(3)

-- where a pad comes out
local function pad(p) return Kit.open(app).pads[p] end
if ENGINE=="one" then
  local function out(p) return Out.of(pad(p).row) end
  local function pick(p,id) L.press("##pad_"..p) L.go(3) L.press("##pad_output") L.go(2) if arg[5] and id=="po_1" then RIG.save(arg[5].."out.jsonl") end L.press("##"..id) L.go(6) end
  local before,u=#RIG.tracks,#RIG.undo
  pick(3,"po_new") ok("a track more",#RIG.tracks==before+1,#RIG.tracks-before) ok("pair 1",out(3)==1,out(3)) ok("one undo point",#RIG.undo==u+1,#RIG.undo-u)
  local t=Out.tracks(L.root)[1] ok("right under the kit",RIG.tracks[2]==t) ok("its name",t and Out.name(t)==pad(3).name,t and Out.name(t)) ok("channels",r.GetMediaTrackInfo_Value(L.root,"I_NCHAN")>=4)
  ok("still the same kit",Kit.host(app)==L.root) ok("others stay",out(4)==0)
  pick(4,"po_1") ok("4 goes there too",out(4)==1) pick(6,"po_new") ok("6 gets the next",out(6)==2 and RIG.tracks[3]==Out.tracks(L.root)[2],out(6))
  L.press("##pad_4",nil,nil,1) L.over("##pm_output") L.go(3) L.press("##pmo_0") L.go(5) ok("the menu: back to the kit",out(4)==0)
  ok("label",select(1,require("ui.machine.pads").output_label(pad(3)))==pad(3).name)
  Kit.move(app,3,5) L.go(8) ok("goes along with the pad",out(5)==1 and out(3)==0,out(5))
  for i,x in ipairs(RIG.tracks) do if x==t then table.remove(RIG.tracks,i) end end for i,s in ipairs(L.root.sends or {}) do end
else L.press("##pad_3") L.go(3) ok("nothing to choose",not seen("##pad_output")) end
print("new "..(ENGINE or "rs5k").." "..RIG_W.."x"..RIG_H..": "..n.." checks, "..bad.." failed, "..tostring(RIG.nerr or 0).." rig errors")
