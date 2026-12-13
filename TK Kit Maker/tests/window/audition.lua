-- Trying samples on a pad, keeping and putting back, sounds like, and the level.
-- audition.lua [rs5k|tracks|one] [width] [height] [picture prefix]
RIG_W,RIG_H=tonumber(arg[3]) or 1280,tonumber(arg[4]) or 900
ENGINE=arg[2]~="rs5k" and (arg[2] or "tracks") or nil
local L=dofile("./app.lua") local RIG,app=L.RIG,L.app
RIG.first=RIG.snap()
local Drum,Deck,Kit,RS5K=require("core.drum"),require("core.seq.deck"),require("ui.machine.kit"),require("core.rs5k")
local Params,Loud=require("core.seq.rs5k_params"),require("core.loudness")
-- the rig has no sound to measure: every file gets numbers of its own
local function seed(p) local h=7 for i=1,#p do h=(h*33+p:byte(i))%100003 end return h end
require("core.analyzer").analyze=function(p) local h=seed(p) local function u(k) return ((h*k)%997)/997 end
  return {dur=.5,nch=2,attack_ms=.5+30*u(3),decay_ms=20+1500*u(7),decay10_ms=10,crest_db=12,centroid=60+6000*u(11),flat=u(13),pitch=40+500*u(17),tail_ratio=0,hf_ratio=.2,width=.1,bands={u(2),u(5),u(19),u(23),u(29),u(31),1},shape={onsets=1,spread=false,regular=false,sustain=0}} end
local n,bad=0,0
local function ok(w,c,x) n=n+1 if not c then bad=bad+1 print("FAIL "..w..(x~=nil and ("  got "..tostring(x)) or "")) end end
local function row(p) return Kit.open(app).pads[p].row end
local function fx(q) return q.container and q.fx or RS5K.find(q.track) end
local function file(p) local q=row(p) return ((RS5K.file(q.track,fx(q)) or "-"):match("[^/]+$")) end
local function vol(p) local q=row(p) return Params.pad_value(q.track,fx(q),"volume",false) end
local function range(p) local q=row(p) return RS5K.get_range(q.track,fx(q)) end
local function heard(p) local q=row(p) local m=Loud.of(RS5K.file(q.track,fx(q)),range(p)) return m.loud+vol(p),m.peak+vol(p) end
local function pic(name) if arg[5] then RIG.save(arg[5]..name..".jsonl") end end
local st=app.strip
local wide=RIG_W>=1100
L.go(30)
if not wide then if RIG_W>=760 then L.press("##machine_tab2") else L.press("##machine_tab3") end end
L.go(3) st=app.strip
local moved,set_=0,reaper.TrackFX_SetParam reaper.TrackFX_SetParam=function(...) moved=moved+1 return set_(...) end
local undo=function() return #RIG.undo end
-- one at a time: click, walk, keep
L.press("##strip_try") ok("trying is on",app.browser.try_on_pad==true) ok("and kept",(RIG.ext["TK_Kit_Maker/browser_state"] or ""):find('"try_on_pad":true',1,true)~=nil)
L.press("##kind_2") L.go(30) local b,u,v0=file(1),undo(),vol(1) local was=heard(1) moved=0
L.press("##file_4") L.go(8) local first=file(1) ok("on the pad at once",first~=b,first) ok("nothing to undo yet",undo()==u,undo()-u) ok("it is a trial",Kit.trial(app)~=nil) pic("trying")
ok("heard without a beat",(RIG.struck==1) or (RIG.previews or 0)>0)
L.key("DownArrow") L.go(8) ok("the next one",file(1)~=first,file(1)) L.key("DownArrow") L.go(8) L.key("UpArrow") L.go(8) ok("still nothing to undo",undo()==u) if ENGINE then ok("no parameter moved from outside: REAPER would note it",moved==0,moved) end
local now_,top=heard(1) ok("as loud as it was",math.abs(now_-was)<.2 or top>-.2 or vol(1)>=6,string.format("%.1f was %.1f, peak %.1f, vol %.1f",now_,was,top,vol(1)))
L.key("Escape") L.go(8) ok("Esc: the old one",file(1)==b,file(1)) ok("and its volume",math.abs(vol(1)-v0)<.06,vol(1)) ok("no trace",undo()==u,undo()-u) ok("window is open",not app.request_close) ok("no trial",Kit.trial(app)==nil)
L.key("Escape") ok("Esc twice does not close it",not app.request_close) L.go(90)
L.press("##file_6") L.go(8) local c=file(1) ok("another one",c~=b) L.key("Enter") L.go(8) ok("Enter keeps it",file(1)==c and Kit.trial(app)==nil) ok("one point",undo()==u+1,undo()-u) ok("with a name",RIG.undo[undo()]=="TK Kit Maker: Load sample on pad 1",RIG.undo[undo()])
L.press("##undo") L.go(8) ok("undone",file(1)==b,file(1)) ok("volume too",math.abs(vol(1)-v0)<.06,vol(1)) L.go(30)
-- the button, the undo button, another pad, a double click
L.press("##file_6") L.go(8) L.press("##strip_back") L.go(8) ok("put back",file(1)==b) L.press("##file_6") L.go(8) c=file(1) L.press("##strip_keep") L.go(8) ok("keep",file(1)==c and Kit.trial(app)==nil)
L.go(60) u=undo() L.press("##file_3") L.go(8) L.press("##undo") L.go(8) ok("undo means the trial",file(1)==c and undo()==u,file(1)) ok("trial over",Kit.trial(app)==nil)
if RIG_W>=760 then L.press("##file_3") L.go(8) local d=file(1) L.press("##pad_2") L.go(8) ok("another pad keeps it",file(1)==d and undo()==u+1 and Kit.trial(app)==nil,undo()-u) end
Kit.select(app,16) L.go(30) u=undo() L.press("##file_3") L.go(8) ok("an empty pad",file(16)~="-",file(16)) L.key("Escape") L.go(8) ok("is empty again",file(16)=="-",file(16)) ok("no point",undo()==u,undo()-u) L.go(90)
-- in the beat
if RIG_W>=760 then
  Kit.select(app,1) L.go(5) if not wide then L.press("##machine_tab1") end L.beat() L.go(40) if not wide then L.press("##machine_tab2") end
  L.over("##file_2") L.key("Space") L.go(10) ok("the beat plays",app.sequencer.playing) RIG.struck=nil local p=RIG.previews or 0
  L.press("##file_2") L.go(8) ok("waits for the beat",RIG.struck==nil and (RIG.previews or 0)==p) ok("goes on",app.sequencer.playing) pic("beat") L.key("Escape") L.go(8)
  L.go(60) L.key("Space") L.go(5) ok("stopped",not app.sequencer.playing)
end
-- rolling keeps the level
Kit.select(app,1) L.go(30) local lev={} for i=1,15 do lev[i]=heard(i) end
for _=1,4 do Kit.roll(app) L.go(8) end local off=0 for i=1,15 do local a,t=heard(i) if math.abs(a-lev[i])>.25 and t<-.2 and vol(i)<6 then off=off+1 end end ok("rolled four times, as loud",off==0,off)
app.match_level=false local v=vol(1) Kit.roll(app,1) L.go(8) ok("switched off: hands off",vol(1)==v) app.match_level=nil
-- sounds like
local kicks=#st.files Kit.load(app,1,L.file("Kick",3)) L.go(8) L.press("##kind_1") L.go(30) L.press("##strip_like") L.go(40) ok("like the pad",st.like~=nil and st.like.path==Kit.open(app).pads[1].path) ok("among its own kind",st.kind==2,st.kind) ok("all the others",#st.like.list==kicks-1,#st.like.list.." of "..kicks) pic("like")
local Similar,Tags=require("core.similar"),require("core.tags") local far,up={},true for i,f in ipairs(st.like.list) do far[i]=Similar.distance(Tags.get(st.like.path),Tags.get(f)) if i>1 and far[i]<far[i-1] then up=false end end ok("nearest first",up)
local q=L.rect("##strip_alike") if q then L.drag(q.x+9,q.y+10,q.x+q.w,q.y+10,10) end L.go(3) ok("least alike",st.like.at==1 and Similar.distance(Tags.get(st.like.path),Tags.get(st.like.list[1]))==far[#far],st.like.at) L.away() pic("unlike")
local path=st.like.path Kit.select(app,4) L.go(40) ok("follows the pad",st.like.path~=path and st.like.path==Kit.open(app).pads[4].path)
L.press("##file_2") L.go(8) path=st.like.path ok("stays while trying",Kit.trial(app)~=nil and st.like.path==path) L.key("Escape") L.go(8)
L.press("##strip_like") L.go(3) ok("off",st.like==nil)
L.press("##file_2",nil,nil,1) L.press("##fm_like") L.go(30) ok("like a file",st.like~=nil and st.like.slot==nil and st.like.path==app.browser.selected_file) Kit.select(app,2) L.go(3) ok("not tied to a pad",st.like.path==app.browser.selected_file)
if RIG_W>=760 then L.press("##pad_3",nil,nil,1) L.press("##pm_like") L.go(30) ok("from the pad",st.like.path==Kit.open(app).pads[3].path) end
-- off again
L.press("##strip_try") ok("trying is off",app.browser.try_on_pad==false) u=undo() c=file(3) L.press("##file_2") L.go(5) ok("only a preview",file(3)==c and Kit.trial(app)==nil)
L.press("##settings_btn") L.press("##set_level") ok("level off",app.match_level==false) L.press("##set_level") ok("and on",app.match_level==true) pic("set") L.key("Escape")
print((ENGINE or "rs5k").." "..RIG_W.." audition: "..n.." checks, "..bad.." failed, "..tostring(RIG.nerr or 0).." rig errors")
