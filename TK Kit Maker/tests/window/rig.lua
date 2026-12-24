-- A stand-in for REAPER and ReaImGui that lays out, hit-tests and records.
local HERE=arg[0]:match("^(.*)[/\\]") or "."
KIT=KIT or arg[1]
package.path=KIT.."/?.lua;"..package.path
local SIG=dofile(HERE.."/sig.lua")
local MET=dofile(HERE.."/metrics.lua")
local RIG={errors={},now=100,calls=0}
-- TK_SCALE=150: the same test with everything at that size. A test goes on
-- counting in pixels of 100%; RIG.to and RIG.from translate.
local Z=(tonumber(os.getenv("TK_SCALE")) or 100)/100
RIG.scale=Z*100
function RIG.to(v) return 20+(v-20)*Z end
function RIG.from(v) return 20+(v-20)/Z end
local W,H=math.floor((RIG_W or 1280)*Z+.5),math.floor((RIG_H or 900)*Z+.5)
local function err(s)
  local k=s:gsub("%d+","#"):sub(1,160)
  RIG.nerr=(RIG.nerr or 0)+1
  if not RIG.errors[k] then RIG.errors[k]=true io.stderr:write("!! "..s:sub(1,700).."\n   "..debug.traceback("",3):gsub("\n%s*"," | "):gsub("C:/Users[^|]-TK Kit Maker/",""):sub(1,600).."\n") end end
RIG.err=err
-- ------------------------------------------------------------------ project
local tracks,ext={}, {}
RIG.tracks=tracks RIG.ext=ext
local psc=1
local PN={[0]="Volume","Pan","Gain for minimum velocity","Note range start","Note range end","Pitch for start note","Pitch for end note","MIDI channel","Max voices","Attack","Release","Obey note-offs","Loop","Sample start offset","Sample end offset","Pitch adjust","Pitch bend range","Minimum velocity","Maximum velocity","Round-robin","Loop start offset","Decay","Sustain","Bypass"}
local DEF={[0]=0.5,0.5,0,0,1,0.5,0.5,0,0.4,0,0.0,0,0,0,1,0.5,0,0,1,0,0,1,0.5,0}
local function db(v) return v<=0 and -150 or 20*math.log(v,10) end
local function fmt(p,v)
  if p==0 or p==2 or p==22 then return string.format("%.2f",db(v*2)) end
  if p==1 then return string.format("%.2f",v) end
  if p==9 or p==10 then return string.format("%.1f",v*2000) end
  if p==21 then return string.format("%.1f",v*15000) end
  if p==15 then return string.format("%.2f",v*160-80) end
  if p==3 or p==4 then return string.format("%d",math.floor(v*127+.5)) end
  return string.format("%.3f",v) end
local function rs5k(file,note,guid)
  local p={} for i=0,23 do p[i]=DEF[i] end p[3]=note/127 p[4]=note/127
  return {name="VSTi: ReaSamplOmatic5000 (Cockos)",ident="reasamplomatic.dll<1920167789",guid=guid,file=file,p=p} end
local gn=0
local function newtrack(name) gn=gn+1 return {name=name,ext={},val={I_FOLDERDEPTH=0,D_VOL=1,I_SELECTED=0,B_SHOWINTCP=1,B_SHOWINMIXER=1},fx={},guid="{T"..gn.."}"} end
function RIG.add_kit(name,files)
  local root=newtrack(name) root.val.I_FOLDERDEPTH=1 tracks[#tracks+1]=root
  for i=1,16 do
    local f=files[i]
    local t=newtrack(f and f:match("([^/]+)%.%w+$") or string.format("Pad %02d",i))
    t.val.I_FOLDERDEPTH=i==16 and -1 or 0
    t.fx[1]=rs5k(f or "",35+i,"{F"..gn.."}") tracks[#tracks+1]=t end
  return root end
local function index(t) for i,x in ipairs(tracks) do if x==t then return i end end end
local function depth(t) local d=0 for _,x in ipairs(tracks) do if x==t then return d end d=d+(x.val.I_FOLDERDEPTH or 0) end return 0 end
local function parent(t) local st={} for _,x in ipairs(tracks) do if x==t then return st[#st] end local d=x.val.I_FOLDERDEPTH or 0 if d>0 then st[#st+1]=x elseif d<0 then for _=1,-d do st[#st]=nil end end end end
local R={}
local gm={} RIG.gm=gm RIG.playstate=0 RIG.midi={} RIG.undo={}
local function clone(v) if type(v)~="table" then return v end local o={} for k,x in pairs(v) do o[k]=clone(x) end return o end
local function snap() local s={} for i,t in ipairs(tracks) do s[i]={t=t,c=clone({name=t.name,ext=t.ext,val=t.val,fx=t.fx})} end return s end
local hist,hpos={},0
function RIG.point(what)
  if hpos==0 then hist[1]={s=RIG.first or snap(),w="open"} hpos=1 end
  for i=#hist,hpos+1,-1 do hist[i]=nil end
  hist[#hist+1]={s=snap(),w=what} hpos=#hist RIG.undo[#RIG.undo+1]=what end
RIG.snap=snap
-- what Duplicate tracks does: the same, with GUIDs of their own
function RIG.duplicate(from,to) local at=to for i=from,to do local c=clone({name=tracks[i].name,ext=tracks[i].ext,val=tracks[i].val,fx=tracks[i].fx}) gn=gn+1 c.guid="{T"..gn.."}"
  for _,f in ipairs(c.fx) do gn=gn+1 f.guid="{X"..gn.."}" end at=at+1 table.insert(tracks,at,c) end psc=psc+1 return tracks[to+1] end
local function restore(s) for i=#tracks,1,-1 do tracks[i]=nil end for i,e in ipairs(s) do local c=clone(e.c) e.t.name,e.t.ext,e.t.val,e.t.fx=c.name,c.ext,c.val,c.fx tracks[i]=e.t end psc=psc+1 end
function R.Undo_CanUndo2() return hpos>1 and hist[hpos].w or nil end
function R.Undo_CanRedo2() return hist[hpos+1] and hist[hpos+1].w or nil end
function R.Undo_DoUndo2() if hpos>1 then hpos=hpos-1 restore(hist[hpos].s) return 1 end return 0 end
function R.Undo_DoRedo2() if hist[hpos+1] then hpos=hpos+1 restore(hist[hpos].s) return 1 end return 0 end
local ub=0
function R.Undo_BeginBlock() ub=ub+1 end
function R.Undo_EndBlock(w,f) ub=ub-1 if ub<0 then err("undo block unbalanced") end if f~=0 then RIG.point(w) end end
function R.Undo_OnStateChangeEx2(_,w,f,i) if math.type(f)~="integer" or math.type(i)~="integer" then err("Undo_OnStateChangeEx2 wants integers") end RIG.point(w) end
function R.time_precise() return RIG.now end
os.clock=function() return RIG.now end
function R.GetPlayState() return RIG.playstate end
function R.OnPlayButton() RIG.playstate=1 end
function R.OnStopButton() RIG.playstate=0 end
function R.Master_GetTempo() return 92 end
function R.CountTracks() return #tracks end
function R.GetTrack(_,i) return tracks[i+1] end
local master=newtrack("MASTER")
function R.GetMasterTrack() return master end
function R.GetSelectedTrack(_,n) local k=0 for _,t in ipairs(tracks) do if t.val.I_SELECTED==1 then if k==n then return t end k=k+1 end end end
function R.SetOnlyTrackSelected(t) if t and not index(t) then err("select dead track") end for _,x in ipairs(tracks) do x.val.I_SELECTED=x==t and 1 or 0 end end
function R.GetParentTrack(t) return parent(t) end
function R.GetTrackDepth(t) return depth(t) end
function R.GetTrackGUID(t) return t.guid end
function R.GetProjectStateChangeCount() return psc end
function R.ValidatePtr2(_,t) return index(t)~=nil end
function R.GetMediaTrackInfo_Value(t,k) if k=="IP_TRACKNUMBER" then return (index(t) or 0)+0.0 end return (t.val[k] or 0)+0.0 end
function R.SetMediaTrackInfo_Value(t,k,v) if type(v)~="number" then err("SetMediaTrackInfo "..k) end t.val[k]=v psc=psc+1 return true end
function R.GetSetMediaTrackInfo_String(t,k,v,set)
  if not t then err("no track for "..k) return false,"" end
  if set then psc=psc+1 if k=="P_NAME" then t.name=v else t.ext[k]=v~="" and v or nil end return true,v end
  if k=="P_NAME" then return true,t.name end
  return t.ext[k]~=nil,t.ext[k] or "" end
function R.InsertTrackAtIndex(i) table.insert(tracks,math.floor(i)+1,newtrack("")) psc=psc+1 end
local function fx(t,i) return t and t.fx[i+1] end
function R.TrackFX_GetCount(t) return #t.fx end
function R.TrackFX_GetRecCount() return 0 end
function R.TrackFX_GetInstrument(t) return t.fx[1] and 0 or -1 end
function R.TrackFX_GetFXName(t,i) local f=fx(t,i) return f~=nil,f and f.name or "" end
function R.TrackFX_GetFXGUID(t,i) local f=fx(t,i) return f and f.guid end
function R.TrackFX_AddByName(t,n,_,inst)
  if inst==0 then for i,f in ipairs(t.fx) do if f.name==n then return i-1 end end return -1 end
  psc=psc+1 gn=gn+1
  if n:lower():find("samplomatic") then t.fx[#t.fx+1]=rs5k("",60,"{X"..gn.."}") else t.fx[#t.fx+1]={name=n,guid="{X"..gn.."}",p={}} end
  return #t.fx-1 end
function R.TrackFX_Delete(t,i) table.remove(t.fx,i+1) psc=psc+1 return true end
function R.TrackFX_GetNumParams(t,i) local f=fx(t,i) return f and f.file and 24 or 0 end
function R.TrackFX_GetParamName(_,_,p) return PN[p]~=nil,PN[p] or "" end
function R.TrackFX_GetParamNormalized(t,i,p) local f=fx(t,i) return f and f.p[p] or 0 end
function R.TrackFX_SetParamNormalized(t,i,p,v) if v~=v or v<0 or v>1 then err("param "..p.." = "..tostring(v)) end local f=fx(t,i) if f then f.p[p]=v end return true end
function R.TrackFX_GetParamEx(t,i,p) return R.TrackFX_GetParamNormalized(t,i,p),0.0,1.0,0.5 end
function R.TrackFX_GetFormattedParamValue(t,i,p) return true,fmt(p,R.TrackFX_GetParamNormalized(t,i,p)) end
function R.TrackFX_FormatParamValueNormalized(_,_,p,v) return true,fmt(p,v) end
function R.TrackFX_GetNamedConfigParm(t,i,k) local f=fx(t,i) if not f then return false,"" end if k=="FILE0" and f.file then return f.file~="",f.file end if k=="fx_ident" then return true,f.ident or f.name end return false,"" end
function R.TrackFX_SetNamedConfigParm(t,i,k,v) local f=fx(t,i) if f and (k=="FILE0" or k=="+FILE0") then f.file=v elseif f and k=="-FILE*" then f.file="" end psc=psc+1 return true end
function R.TrackFX_Show(t,i,how) RIG.shown=(RIG.shown or 0)+1 RIG.shown_track,RIG.shown_how=t,how end
local project={}
function R.GetProjExtState(_,s,k) local v=project[s.."/"..k] or "" return v~="" and 1 or 0,v end
function R.SetProjExtState(_,s,k,v) project[s.."/"..k]=v return 1 end
function R.TrackFX_GetOpen() return false end
function R.TrackFX_SetOpen() RIG.shown=(RIG.shown or 0)+1 end
function R.gmem_attach() end
function R.gmem_write(i,v) gm[math.floor(i)]=v end
function R.gmem_read(i) return gm[math.floor(i)] or 0 end
function R.GetExtState(s,k) return ext[s.."/"..k] or "" end
function R.SetExtState(s,k,v) ext[s.."/"..k]=v end
function R.HasExtState(s,k) return ext[s.."/"..k]~=nil end
function R.DeleteExtState(s,k) ext[s.."/"..k]=nil end
function R.StuffMIDIMessage(...) RIG.midi[#RIG.midi+1]={...} end
function R.GetResourcePath() return "Z:/nowhere" end
function R.GetOS() return "Win64" end
RIG.files={} RIG.dirs={} RIG.isfile={}
function R.file_exists(p) local f=io.open(p,"rb") if f then f:close() return true end return RIG.isfile[p]==true end
function RIG.add_file(p)
  local d,f=p:match("^(.*)/([^/]+)$")
  if not RIG.files[d] then
    RIG.files[d]={} local c=d
    while true do
      local a,b=c:match("^(.*)/([^/]+)$") if not a then break end
      RIG.dirs[a]=RIG.dirs[a] or {} local has=false
      for _,x in ipairs(RIG.dirs[a]) do has=has or x==b end
      if not has then table.insert(RIG.dirs[a],b) end c=a end end
  table.insert(RIG.files[d],f) RIG.isfile[p]=true end
function R.EnumerateFiles(d,i) return RIG.files[d] and RIG.files[d][i+1] end
function R.EnumerateSubdirectories(d,i) return RIG.dirs[d] and RIG.dirs[d][i+1] end
function R.RecursiveCreateDirectory() return 0 end
function R.TimeMap2_timeToQN(_,t) return t*92/60 end
function R.TimeMap2_QNToTime(_,q) return q*60/92 end
function R.TimeMap_timeToQN(t) return t*92/60 end
function R.TimeMap_QNToTime(q) return q*60/92 end
function R.GetCursorPosition() return 0 end
function R.GetCursorPositionEx() return 0 end
function R.GetPlayPosition() return RIG.now end
function R.GetProjectTimeSignature2() return 92,4 end
function R.CountTrackMediaItems() return 0 end
-- (moves what is selected to just before track `at`; which track closes a folder stays with the track, as it may in REAPER)
function R.ReorderSelectedTracks(at) local sel,rest,put={}, {}, nil at=math.floor(at)
  for i,t in ipairs(tracks) do if i-1==at then put=#rest end if t.val.I_SELECTED==1 then sel[#sel+1]=t else rest[#rest+1]=t end end put=put or #rest
  for i,t in ipairs(sel) do table.insert(rest,put+i,t) end for i=1,#tracks do tracks[i]=rest[i] end psc=psc+1 return true end
function R.TrackFX_CopyToTrack(a,i,b,j,move) local f=clone(fx(a,i)) gn=gn+1 f.guid="{C"..gn.."}" table.insert(b.fx,math.min(j,#b.fx)+1,f) if move then table.remove(a.fx,i+1) end psc=psc+1 end
function R.SetTrackMIDINoteNameEx(_,t,n,_,v) t.ext["note"..math.floor(n)]=v~="" and v or nil return true end
function R.TrackFX_GetPinMappings(t,i,out,pin) local f=fx(t,i) f.pins=f.pins or {} return f.pins[out..":"..pin] or (pin<2 and 1<<pin or 0),0 end
function R.TrackFX_SetPinMappings(t,i,out,pin,lo) local f=fx(t,i) f.pins=f.pins or {} f.pins[out..":"..pin]=lo return true end
function R.GetTrackMIDINoteNameEx(_,t,n) return t.ext["note"..n] end
function R.GetTouchedOrFocusedFX() return false end
local sends={}
function R.GetTrackNumSends(t,c) return c==0 and sends[t] and #sends[t] or 0 end
function R.CreateTrackSend(a,b) sends[a]=sends[a] or {} table.insert(sends[a],{P_DESTTRACK=b,P_SRCTRACK=a}) return #sends[a]-1 end
function R.SetTrackSendInfo_Value(t,_,i,k,v) if sends[t] and sends[t][i+1] then sends[t][i+1][k]=v end return true end
function R.GetTrackSendInfo_Value(t,_,i,k) return sends[t] and sends[t][i+1] and sends[t][i+1][k] or 0 end
function R.RemoveTrackSend(t,_,i) if sends[t] then table.remove(sends[t],i+1) end return true end
function R.ShowConsoleMsg(s) err("console: "..s) end
function R.CreateNewMIDIItemInProj(t) RIG.items=(RIG.items or 0)+1 return {t=t} end
function R.GetActiveTake(i) return i end
function R.TakeIsMIDI() return true end
function R.MIDI_InsertNote() RIG.nnotes=(RIG.nnotes or 0)+1 return true end
function R.MIDI_InsertCC() RIG.nccs=(RIG.nccs or 0)+1 return true end
function R.MIDI_GetPPQPosFromProjQN(_,q) return q*960 end
function R.MIDI_GetPPQPosFromProjTime(_,q) return q*92/60*960 end
function R.MIDI_GetRecentInputEvent(i) local e=(RIG.midi_in or {})[i+1] if not e then return 0 end return e[1],e[2],e[3] end
function R.GetNumMIDIInputs() return 1 end
function R.GetMIDIInputName() return true,"Pads USB" end
function R.ColorToNative(a,b,c) return math.floor(a+b*256+c*65536) end
function R.GetMousePosition() return math.floor(RIG.mx),math.floor(RIG.my) end
function R.GetTrackFromPoint() return nil end
for _,k in ipairs{"MIDI_Sort","DeleteTrackMediaItem","PreventUIRefresh","UpdateArrange","TrackList_AdjustWindows","defer","ShowMessageBox","UpdateItemInProject","MarkProjectDirty","CF_ShellExecute","TrackFX_SetEnabled","Undo_OnStateChange2","Main_OnCommand"} do R[k]=function() return 0 end end
-- nothing the window does here may touch the real disk
local real_open=io.open RIG.writes={}
local function mine(p) return tostring(p):find("%.jsonl$") end
io.open=function(p,m) if m and m:find("[wa+]") and not mine(p) then RIG.writes[#RIG.writes+1]=p return nil,"read only here" end return real_open(p,m) end
os.remove=function(p) RIG.writes[#RIG.writes+1]="rm "..tostring(p) return nil,"no" end
os.rename=function(p) RIG.writes[#RIG.writes+1]="mv "..tostring(p) return nil,"no" end
os.execute=function(p) RIG.writes[#RIG.writes+1]="run "..tostring(p) return nil end
io.popen=function(p) RIG.writes[#RIG.writes+1]="popen "..tostring(p) return nil end
function R.ExecProcess(p) RIG.writes[#RIG.writes+1]="exec "..tostring(p) return nil end
function R.GetUserInputs() return false,"" end
function R.GetUserFileNameForRead() return false,"" end
function R.DeleteTrack(t) for i,x in ipairs(tracks) do if x==t then table.remove(tracks,i) end end psc=psc+1 end
function R.GetFXEnvelope() return nil end
-- audio
local function seed(s) local h=7 for c in s:gmatch(".") do h=(h*33+c:byte())%1000003 end return h end
local function len(p)
  local s=(p:match("([^/]+)$") or p):lower() local h=seed(p)%100/100
  if s:find("hat") or s:find("rim") then return .08+.3*h elseif s:find("crash") or s:find("ride") then return 1.5+h elseif s:find("loop") then return 5.2 end
  return .3+.8*h end
function R.PCM_Source_CreateFromFile(p) if not RIG.isfile[p] then return nil end return {p=p} end
function R.PCM_Source_Destroy() end
function R.GetMediaSourceLength(s) return len(s.p),false end
function R.GetMediaSourceSampleRate() return 44100 end
function R.GetMediaSourceNumChannels() return 2 end
function R.new_array(n) local a={} a.clear=function() for i=1,n do a[i]=0 end end a.table=function() return a end return a end
function R.PCM_Source_GetPeaks(s,_,_,_,n,_,buf)
  local k=3+seed(s.p)%5 local x=seed(s.p)
  for i=1,n do x=(x*16807+11)%2147483647 local v=math.exp(-k*(i/n))*(.35+.65*x/2147483647) if i<3 then v=v*.6 end buf[i]=v buf[n+i]=-v*.9 end
  return n end
function R.CF_CreatePreview(s) return {s=s,v={}} end
function R.CF_Preview_SetValue(p,k,v) p.v[k]=v return true end
function R.CF_Preview_GetValue(p,k) if k=="D_POSITION" then return true,(p.v[k] or 0)+(RIG.now-(p.at or RIG.now)) end return true,p.v[k] or 0 end
function R.CF_Preview_Play(p) p.at=RIG.now RIG.previews=(RIG.previews or 0)+1 RIG.last_preview=p.s.p return true end
function R.CF_Preview_Stop() return true end

-- REAPER stops a script that asks something of a track that is gone
for _,k in ipairs({"GetSetMediaTrackInfo_String","GetMediaTrackInfo_Value","SetMediaTrackInfo_Value","TrackFX_GetCount","TrackFX_GetNamedConfigParm","TrackFX_GetParamNormalized","TrackFX_SetParamNormalized","GetTrackGUID","GetTrackDepth","GetParentTrack"}) do
  local f=R[k] if f then R[k]=function(t,...) if type(t)=="table" and t.ext and not index(t) then error("bad argument #1 to '"..k.."' (MediaTrack expected)",2) end return f(t,...) end end end

-- ------------------------------------------------------------------ imgui
local ctx={ctx=true}
RIG.ctx=ctx RIG.mx,RIG.my=-500,-500 RIG.down={} RIG.prev={} RIG.keys={} RIG.mods=0 RIG.wheel=0
local fstack,colstack,varstack,wins,stack,order={}, {}, {}, {}, {}, {}
local cur,last,next_,drag,next_win,next_open,next_force
local dstack={}
local active,hot,focus,popups=nil,nil,nil,{}
RIG.rects={} RIG.popups=popups RIG.tree={}
local CONST,cn={},0
local function const(n) if not CONST[n] then cn=cn+1 CONST[n]=(n:find("Flags") or n:find("^Mod_")) and (1<<(cn%30)) or cn end return CONST[n] end
RIG.const=const
local SC={}
local function font() return fstack[#fstack] or {file="BarlowSemiCondensed-Medium.ttf",size=13} end
local function tsize(s,f,size)
  f=f or font() size=size or f.size
  local m=MET[f.file] local w,mw,n=0,0,1
  for i=1,#s do local b=s:byte(i) if b==10 then mw=math.max(mw,w) w=0 n=n+1 else w=w+(m.adv[b] or .5)*size end end
  return math.max(w,mw),m.lh*size*n end
local function col(n,d) local s=SC[const("Col_"..n)] return s and s[#s] or d or 0xFFFFFFFF end
local VD={WindowPadding={8,8},FramePadding={4,3},ItemSpacing={8,4},ItemInnerSpacing={4,4},IndentSpacing={21,0},ScrollbarSize={14,0},CellPadding={4,2}}
local function var(n) local s=SC[const("StyleVar_"..n)] local v=s and s[#s] or VD[n] or {0,0} return v[1],v[2] end
local function rec(t) local c=cur.clip t.k={c[1],c[2],c[3],c[4]} local l=cur.root.log l[#l+1]=t end
local function clip(a,b) return {math.max(a[1],b[1]),math.max(a[2],b[2]),math.min(a[3],b[3]),math.min(a[4],b[4])} end
local function vis(l) return (l:gsub("##.*","")) end
local function inwin(win) local h=RIG.hoverwin return h~=nil and h==win.root end
local function inrect(x,y,w,h) local c=cur.clip return RIG.mx>=math.max(x,c[1]) and RIG.mx<math.min(x+w,c[3]) and RIG.my>=math.max(y,c[2]) and RIG.my<math.min(y+h,c[4]) end
local function place() if cur.same then local x,y=cur.same[1],cur.same[2] cur.same=nil return x,y end return cur.x,cur.y end
local function advance(x,y,w,h)
  local _,sy=var("ItemSpacing")
  if cur.line_y~=y then cur.line_h=0 end
  cur.line_y=y cur.line_h=math.max(cur.line_h or 0,h)
  cur.endx=x+w
  cur.x=cur.ox+(cur.indent or 0) cur.y=y+cur.line_h+sy
  cur.maxx=math.max(cur.maxx,x+w) cur.maxy=math.max(cur.maxy,y+cur.line_h)
  cur.setpos=nil end
local dis=0
local function item(label,w,h,noint)
  local x,y=place()
  if w~=w or h~=h then err("nan size "..tostring(label)) end
  last={x=x,y=y,w=w,h=h}
  advance(x,y,w,h)
  if noint then last.hov=inwin(cur) and inrect(x,y,w,h) and active==nil return x,y end
  if label=="" then err("empty label") end
  local id=cur.id.."/"..table.concat(cur.ids,"/").."/"..(label:match("###(.*)") or label)
  local short=label:match("(###?.*)$") or label
  if RIG.seen[id] then err("duplicate id "..id) end
  RIG.seen[id]=true
  last.id=id
  RIG.rects[short]={x=RIG.from(x),y=RIG.from(y),w=w/Z,h=h/Z,clip=Z==1 and cur.clip or {RIG.from(cur.clip[1]),RIG.from(cur.clip[2]),RIG.from(cur.clip[3]),RIG.from(cur.clip[4])},win=cur.root.id,frame=RIG.frame}
  local over=inwin(cur) and inrect(x,y,w,h) and (hot==nil or hot==id) and (active==nil or active==id) and not drag
  if over then hot=id end
  last.over=over
  last.hov=over and dis==0
  if over and dis==0 and RIG.down[0] and not RIG.prev[0] then active=id last.act_now=true RIG.act_at={RIG.mx,RIG.my} focus=cur.root end
  last.active=active==id
  if active==id and not RIG.down[0] then active=nil last.released=true last.active=false last.clicked=inwin(cur) and inrect(x,y,w,h) and not drag end
  return x,y end
local function frame_h() local _,fy=var("FramePadding") local _,h=tsize("A") return h+2*fy end
local function text(x,y,c,s,f,size)
  f=f or font() c=math.floor(c)
  if dis>0 then c=(c&0xFFFFFF00)|((c&0xFF)//2) end
  for ln in (s.."\n"):gmatch("(.-)\n") do if ln~="" then rec({t="text",x=x,y=y,c=c,s=ln,font=f.file,size=size or f.size}) end y=y+MET[f.file].lh*(size or f.size) end end
local function box(x,y,w,h,c,rnd)
  rec({t="rectf",x1=x,y1=y,x2=x+w,y2=y+h,c=c,r=rnd or (var("FrameRounding"))})
  if var("FrameBorderSize")>0 then rec({t="rect",x1=x,y1=y,x2=x+w,y2=y+h,c=col("Border"),r=rnd or (var("FrameRounding")),th=1}) end end
local function availw() return (cur.cellr or cur.x0+cur.w-cur.px-(cur.sbar or 0))-(cur.same and cur.same[1] or cur.x) end
local function size(w,auto) if not w or w==0 then return auto end if w<0 then return math.max(4,availw()+w) end return w end
local function nextw() local w=next_ next_=nil if not w then w=math.max(40,cur.w*.65) end if w<0 then w=math.max(4,availw()+w) end return w end
local I={}
local function begin(id,x,y,w,h,opt)
  local win=wins[id] or {id=id,sy=0}
  wins[id]=win
  local px,py=var("WindowPadding")
  if opt.nopad then px,py=0,0 end
  win.root=opt.root or win win.up=cur win.x0,win.y0,win.w,win.h=x,y,w,h win.px,win.py=px,py
  if not opt.root then win.log={} order[#order+1]=win end
  win.clip=opt.root and clip(cur.clip,{x,y,x+w,y+h}) or {x,y,x+w,y+h}
  win.maxsy=math.max(0,(win.ch or 0)-h) win.sy=math.max(0,math.min(win.sy,win.maxsy)) if opt.noscroll then win.sy=0 end
  win.sbar=(opt.root and not opt.noscroll and win.maxsy>1) and (var("ScrollbarSize")) or 0
  win.ox,win.oy=x+px,y+py-win.sy win.x,win.y=win.ox,win.oy win.maxx,win.maxy=win.ox,win.oy win.ids={} win.indent=0 win.line_h,win.line_y=0,nil win.same=nil win.endx=nil win.setpos=nil win.cs=nil win.grp=nil
  win.sc,win.sv,win.sf,win.sd=#colstack,#varstack,#fstack,#dstack
  win.noscroll=opt.noscroll
  stack[#stack+1]=win cur=win
  if opt.bg and opt.bg&0xFF>0 then rec({t="rectf",x1=x,y1=y,x2=x+w,y2=y+h,c=opt.bg,r=opt.rnd or 8}) end
  if opt.bd then rec({t="rect",x1=x,y1=y,x2=x+w,y2=y+h,c=opt.bd,r=opt.rnd or 8,th=1}) end
  return win end
local function finish(kind)
  if kind~=cur.kind then err("End"..kind.." closes "..tostring(cur.kind).." "..cur.id) end
  if #colstack>cur.sc then err(cur.id..": style colours left over "..(#colstack-cur.sc)) end
  if #varstack>cur.sv then err(cur.id..": style vars left over "..(#varstack-cur.sv)) end
  if #fstack>cur.sf then err(cur.id..": fonts left over") end
  if #dstack~=cur.sd then err(cur.id..": BeginDisabled left over") end
  if cur.setpos then err(cur.id..": cursor moved without an item after it") end
  if #cur.ids>0 then err(cur.id..": PushID left over") end
  if cur.cs and #cur.cs>0 then err(cur.id..": clip rect left over") end
  local win=cur win.ch=win.maxy-win.oy+2*win.py win.cw=win.maxx-win.ox+2*win.px
  if win.root~=win and not win.noscroll and win.ch>win.h+1 then local k=win.h/win.ch local x=win.x0+win.w-9 rec({t="rectf",x1=x,y1=win.y0+win.sy*k,x2=x+7,y2=win.y0+win.sy*k+win.h*k,c=col("ScrollbarGrab"),r=4}) end
  stack[#stack]=nil cur=stack[#stack] return win end
function I.CreateContext() return ctx end
function I.CreateFont() return {file="BarlowSemiCondensed-Medium.ttf"} end
function I.CreateFontFromFile(p) local f=p:match("([^/\\]+%.ttf)$") if not MET[f] then err("font "..p) end return {file=f} end
function I.Attach() end
function I.PushFont(_,f,s) fstack[#fstack+1]={file=f.file,size=s} end
function I.PopFont() if #fstack==0 then err("PopFont") end fstack[#fstack]=nil end
function I.PushStyleColor(_,i,c) SC[i]=SC[i] or {} table.insert(SC[i],c) colstack[#colstack+1]=i end
function I.PopStyleColor(_,n) for _=1,n or 1 do local i=table.remove(colstack) if not i then err("PopStyleColor") return end table.remove(SC[i]) end end
function I.PushStyleVar(_,i,a,b) SC[i]=SC[i] or {} table.insert(SC[i],{a,b or a}) varstack[#varstack+1]=i end
function I.PopStyleVar(_,n) for _=1,n or 1 do local i=table.remove(varstack) if not i then err("PopStyleVar") return end table.remove(SC[i]) end end
function I.GetStyleVar(_,i) local s=SC[i] if s and #s>0 then return s[#s][1],s[#s][2] end for k,v in pairs(VD) do if const("StyleVar_"..k)==i then return v[1],v[2] end end return 0,0 end
function I.CalcTextSize(_,s) return tsize(tostring(s)) end
function I.SetNextWindowSize(_,w,h,cond) next_win=next_win or {} next_win.w,next_win.h=w,h next_win.first=cond~=nil end
function I.SetNextWindowPos(_,x,y,_,px,py) next_win=next_win or {} next_win.x,next_win.y,next_win.px,next_win.py=x,y,px or 0,py or 0 end
function I.SetNextWindowSizeConstraints(_,a,b,c,d) next_win=next_win or {} next_win.c={a,b,c,d} end
function I.Begin(_,id)
  if next_win and next_win.c then RIG.min_w=next_win.c[1] end
  if RIG.resizes and next_win and next_win.w and not next_win.first then W,H=next_win.w,next_win.h RIG.size=string.format("%.0fx%.0f",W,H) RIG.pos=next_win.x and next_win.x..","..next_win.y end next_win=nil
  local main=id=="TK Kit Maker"
  begin(id,main and 20 or 60,main and 20 or 60,main and W or 560,main and H or 760,{bg=col("WindowBg"),bd=col("Border"),noscroll=true}) cur.kind="" return true,true end
function I.End() finish("") end
function I.BeginChild(_,id,w,h,cf,wf)
  local x,y=place() w=w or 0 h=h or 0
  if w==0 then w=cur.x0+cur.w-cur.px-(cur.sbar or 0)-x elseif w<0 then w=cur.x0+cur.w-cur.px-x+w end
  local ah=cur.y0+cur.h-cur.py-y if h==0 then h=ah elseif h<0 then h=ah+h end
  w,h=math.max(4,w),math.max(4,h)
  local bd=(cf or 0)~=0
  local cid=cur.id.."/"..id if RIG.seen[cid] then err("child twice "..cid) end RIG.seen[cid]=true
  begin(cid,x,y,w,h,{root=cur.root,bg=col("ChildBg",0),bd=bd and col("Border") or nil,nopad=not bd,rnd=(var("ChildRounding")),noscroll=(wf or 0)&const("WindowFlags_NoScrollbar")~=0})
  cur.kind="Child" return true end
function I.EndChild()
  local win=finish("Child")
  if inwin(win) and RIG.wheel~=0 and not win.noscroll and win.maxsy>0 and not RIG.wheeled then local c=win.clip if RIG.mx>=c[1] and RIG.mx<c[3] and RIG.my>=c[2] and RIG.my<c[4] then win.sy=win.sy-RIG.wheel*50 RIG.wheeled=true end end
  last={x=win.x0,y=win.y0,w=win.w,h=win.h} advance(win.x0,win.y0,win.w,win.h) end
-- popups
local function pid(id) return (cur and cur.id.."/"..table.concat(cur.ids,"/") or "").."|"..id end
function I.OpenPopup(_,id) local k=pid(id) popups[k]=popups[k] or {x=RIG.mx+4,y=RIG.my+4,n=RIG.frame} end
function I.IsPopupOpen(_,id,fl) if fl and fl~=0 then return next(popups)~=nil end return popups[pid(id)]~=nil end
local function popup(id,kind,modal,fixed)
  local k=pid(id) local p=popups[k] local n=next_win next_win=nil
  if not p then return false end
  local win=wins[k] local w,h=(win and win.cw or 240),(win and win.ch or 100)
  if n and n.c then w=math.max(n.c[1],math.min(w,n.c[3])) h=math.max(n.c[2],math.min(h,n.c[4])) end
  local x,y=p.x,p.y local own=n and n.x if own then x,y=n.x-w*n.px,n.y-h*n.py end if fixed then x,y=fixed[1],fixed[2] end if modal then x,y=20+W/2-w/2,20+H/2-h/2 end
  -- As ImGui does it: a place the script asks for is taken as it is.
  if not own then x=math.max(0,math.min(x,W+40-w)) y=math.max(0,math.min(y,H+40-h)) end
  RIG.placed=RIG.placed or {} RIG.placed[id]={x=RIG.from(x),y=RIG.from(y),w=w/Z,h=h/Z,frame=RIG.frame}
  I.PushStyleVar(nil,const("StyleVar_WindowPadding"),12,10)
  begin(k,x,y,w,h,{bg=col("PopupBg"),bd=col("Border"),rnd=6}) cur.kind=kind cur.popup=k cur.modal=modal
  return true end
local function endpopup(kind) finish(kind) I.PopStyleVar(nil,1) end
function I.BeginPopup(_,id) return popup(id,"Popup") end
function I.BeginPopupModal(_,id) return popup(id,"Popup",true),true end
function I.EndPopup() endpopup("Popup") end
function I.BeginPopupContextItem(_,id) if last.hov and RIG.down[1] and not RIG.prev[1] then I.OpenPopup(nil,id or "ctx") end return popup(id or "ctx","Popup") end
function I.CloseCurrentPopup() local w=cur while w and not w.popup do w=w.up end if w then popups[w.popup]=nil end end
function I.SetTooltip(_,s) if type(s)~="string" then err("tooltip not text") end RIG.tip=s end
function I.BeginMenu(_,l)
  local w,h=tsize(vis(l)) local k=pid(l) local x,y=item(l,math.max(w+40,cur.w-2*cur.px),h+2) local lw=last.w
  if last.hov or popups[k] then rec({t="rectf",x1=x-4,y1=y-1,x2=x+lw+4,y2=y+h+1,c=col("HeaderHovered"),r=4}) end
  text(x,y,col("Text"),vis(l)) text(x+lw-8,y,col("Text"),">")
  if last.hov and not popups[k] then popups[k]={x=x+lw+6,y=y-8,menu=true,n=RIG.frame} end
  if popups[k] then popups[k].r={x-6,y-3,lw+14,h+8} end
  return popup(l,"Menu",false,{x+lw+6,y-8}) end
function I.EndMenu() endpopup("Menu") end
local function closeall() local w=cur while w do if w.popup then popups[w.popup]=nil end w=w.up end end
function I.MenuItem(_,l,sc,sel,en)
  local w,h=tsize(vis(l)) local sw=sc and tsize(sc)+20 or 0
  if en==false then dis=dis+1 end
  local x,y=item(l,math.max(w+sw+40,cur.w-2*cur.px),h+2) local fw=last.w
  if last.hov then rec({t="rectf",x1=x-4,y1=y-1,x2=x+fw+4,y2=y+h+1,c=col("HeaderHovered"),r=4}) end
  text(x,y,col("Text"),vis(l)) if sc then text(x+fw-sw-14,y,col("TextDisabled"),sc) end
  if sel then rec({t="line",x1=x+fw-10,y1=y+8,x2=x+fw-7,y2=y+12,c=col("CheckMark"),th=2}) rec({t="line",x1=x+fw-7,y1=y+12,x2=x+fw,y2=y+4,c=col("CheckMark"),th=2}) end
  if en==false then dis=dis-1 end
  if last.clicked then closeall() return true,not sel end return false,sel end
function I.Selectable(_,l,sel,_,w0,h0)
  local w,h=tsize(vis(l)) local x,y=item(l,(w0 and w0>0) and w0 or math.max(w,availw()),(h0 and h0>0) and h0 or h)
  if sel or last.hov then rec({t="rectf",x1=x,y1=y-2,x2=x+last.w,y2=y+last.h+2,c=last.hov and col("HeaderHovered") or col("Header"),r=4}) end
  text(x,y,col("Text"),vis(l))
  if last.clicked then local u=cur while u do if u.popup then popups[u.popup]=nil break end u=u.up end end
  return last.clicked or false,sel end
-- basic
local wraps={}
function I.PushTextWrapPos(_,w) wraps[#wraps+1]=w end
function I.PopTextWrapPos() if #wraps==0 then err("PopTextWrapPos") end wraps[#wraps]=nil end
local function wrapped(s) local mw=wraps[#wraps] if not mw then return s end local ind=s:match("^ *") local out,row={},"" for wd in s:gmatch("%S+") do local t=row=="" and ind..wd or row.." "..wd if tsize(t)>mw and row~="" then out[#out+1]=row row=wd else row=t end end out[#out+1]=row return table.concat(out,"\n") end
function I.Text(_,s) if type(s)~="string" and type(s)~="number" then err("Text of "..type(s)) end s=wrapped(tostring(s)) local w,h=tsize(s) local x,y=item("t",w,h,true) text(x,y,col("Text"),s) end
function I.TextColored(_,c,s) s=wrapped(tostring(s)) local w,h=tsize(s) local x,y=item("t",w,h,true) text(x,y,c,s) end
function I.TextDisabled(_,s) I.TextColored(nil,col("TextDisabled"),s) end
function I.TextWrapped(_,s) local mw=math.max(40,availw()) local out,row={}, "" for wd in s:gmatch("%S+") do local t=row=="" and wd or row.." "..wd if tsize(t)>mw and row~="" then out[#out+1]=row row=wd else row=t end end out[#out+1]=row I.Text(nil,table.concat(out,"\n")) end
function I.Bullet() item("b",10,frame_h()*.7,true) end
function I.AlignTextToFramePadding() local _,fy=var("FramePadding") if cur.same then cur.same={cur.same[1],cur.same[2]+fy} else cur.y=cur.y+fy end end
function I.Button(_,l,w,h) local tw,th=tsize(vis(l)) local fx_,fy=var("FramePadding") local x,y=item(l,size(w,tw+2*fx_),(h and h>0) and h or th+2*fy) box(x,y,last.w,last.h,last.hov and col("ButtonHovered") or col("Button")) text(x+(last.w-tw)/2,y+(last.h-th)/2,col("Text"),vis(l)) return last.clicked or false end
function I.SmallButton(_,l) local tw,th=tsize(vis(l)) local fx_=var("FramePadding") local x,y=item(l,tw+2*fx_,th) box(x,y,last.w,last.h,col("Button")) text(x+fx_,y,col("Text"),vis(l)) return last.clicked or false end
function I.InvisibleButton(_,l,w,h) if w<=0 or h<=0 then err("InvisibleButton size "..l) end item(l,w,h) return last.clicked or false end
function I.RadioButton(_,l,v) if type(v)~="boolean" then err("RadioButton value "..type(v)) end local s=frame_h() local tw,th=tsize(vis(l)) local x,y=item(l,s+tw+7,s) box(x,y,s,s,col("FrameBg")) if v then rec({t="rectf",x1=x+7,y1=y+7,x2=x+s-7,y2=y+s-7,c=col("CheckMark"),r=6}) end text(x+s+7,y+(s-th)/2,col("Text"),vis(l)) return last.clicked==true end
function I.Checkbox(_,l,v) if type(v)~="boolean" then err("Checkbox value "..type(v)) end local s=frame_h() local tw,th=tsize(vis(l)) local x,y=item(l,s+(tw>0 and tw+(var("ItemInnerSpacing")) or 0),s) box(x,y,s,s,col("FrameBg")) if v then rec({t="rectf",x1=x+5,y1=y+5,x2=x+s-5,y2=y+s-5,c=col("CheckMark"),r=2}) end text(x+s+7,y+(s-th)/2,col("Text"),vis(l)) if last.clicked then return true,not v end return false,v end
local function slider(l,v,lo,hi,fm,int)
  if type(v)~="number" then err("slider "..l) v=0 end
  local w=nextw() local lw=tsize(vis(l)) local fh=frame_h() local x,y=item(l,w+(lw>0 and lw+7 or 0),fh) box(x,y,w,fh,col("FrameBg"))
  local k=math.max(0,math.min(1,(v-lo)/(hi-lo))) rec({t="rectf",x1=x+2+(w-14)*k,y1=y+2,x2=x+12+(w-14)*k,y2=y+fh-2,c=col("SliderGrab"),r=4})
  local ok,s=pcall(string.format,fm or (int and "%d" or "%.3f"),int and math.floor(v) or v) if not ok then err("slider format "..tostring(fm)) s="" end
  local tw,th=tsize(s) text(x+(w-tw)/2,y+(fh-th)/2,col("Text"),s) text(x+w+7,y+(fh-th)/2,col("Text"),vis(l))
  if last.active then local n=lo+math.max(0,math.min(1,(RIG.mx-x)/w))*(hi-lo) if int then n=math.floor(n+.5) end if n~=v then return true,n end end
  return false,v end
function I.SliderInt(_,l,v,a,b,f) return slider(l,v,a,b,f,true) end
function I.SliderDouble(_,l,v,a,b,f) return slider(l,v,a,b,f) end
function I.VSliderInt(_,l,w,h,v) item(l,w,h) return false,v end
local function input(l,hint,v)
  if type(v)~="string" then err("input value "..l) v="" end
  local w=nextw() local lw=tsize(vis(l)) local fx_,fy=var("FramePadding") local fh=frame_h() local x,y=item(l,w+(lw>0 and lw+7 or 0),fh) box(x,y,w,fh,col("FrameBg"))
  if v~="" then text(x+fx_,y+fy,col("Text"),v) else text(x+fx_,y+fy,col("TextDisabled"),hint or "") end text(x+w+7,y+fy,col("Text"),vis(l))
  if last.clicked then RIG.editing=last.id end last.active=RIG.editing==last.id
  if last.active and RIG.typed then local s=v..RIG.typed RIG.typed=nil return true,s end return false,v end
function I.InputText(_,l,v) return input(l,nil,v) end
function I.InputTextWithHint(_,l,h,v) return input(l,h,v) end
function I.InputInt(_,l,v) input(l,nil,tostring(v)) return false,v end
function I.InputDouble(_,l,v) input(l,nil,tostring(v)) return false,v end
function I.BeginCombo(_,l,pv)
  if type(pv)~="string" then err("combo preview "..l) pv="" end
  local w=nextw() local lw=tsize(vis(l)) local fx_,fy=var("FramePadding") local fh=frame_h() local x,y=item(l,w+(lw>0 and lw+7 or 0),fh) box(x,y,w,fh,col("FrameBg")) text(x+fx_,y+fy,col("Text"),pv)
  rec({t="tri",x1=x+w-16,y1=y+fh/2-3,x2=x+w-6,y2=y+fh/2-3,x3=x+w-11,y3=y+fh/2+4,c=col("Text")}) text(x+w+7,y+fy,col("Text"),vis(l))
  local lk=last if last.clicked then I.OpenPopup(nil,"cb"..l) end
  local ok=popup("cb"..l,"Combo",false,{x,y+fh+2}) if ok then cur.keep=lk else last=lk end return ok end
function I.EndCombo() local lk=cur.keep endpopup("Combo") last=lk end
function I.CollapsingHeader(_,l)
  local fh=frame_h() local tk=table.concat(cur.ids,"/")..(l:match("###.*") or l) local st=RIG.tree[tk] if next_open~=nil and (st==nil or next_force) then st=next_open end next_force=nil next_open=nil
  local x,y=item(l,math.max(20,availw()),fh) if last.clicked then st=not st end RIG.tree[tk]=st or false
  box(x,y,last.w,fh,col("Header")) text(x+20,y+6,col("Text"),vis(l)) return st or false end
function I.SetNextItemOpen(_,v,c) next_open=v next_force=c==const("Cond_Always") end
function I.ColorEdit4(_,l,v) item(l,60,frame_h()) return false,v end
function I.ProgressBar(_,f,w,h) local x,y=item("pb",size(w,availw()),(h and h>0) and h or frame_h(),true) box(x,y,last.w,last.h,col("FrameBg")) rec({t="rectf",x1=x,y1=y,x2=x+last.w*math.max(0,math.min(1,f)),y2=y+last.h,c=col("PlotHistogram"),r=6}) end
function I.Separator() local x,y=place() rec({t="line",x1=x,y1=y,x2=cur.x0+cur.w-cur.px,y2=y,c=col("Separator"),th=1}) advance(x,y,0,1) last={x=x,y=y,w=1,h=1} end
function I.Dummy(_,w,h) item("d",w,h,true) end
function I.Spacing() item("s",0,0,true) end
function I.NewLine() item("n",0,select(2,tsize("A")),true) end
function I.Indent(_,w) cur.indent=cur.indent+((w and w~=0) and w or 21) cur.x=cur.ox+cur.indent end
function I.Unindent(_,w) cur.indent=cur.indent-((w and w~=0) and w or 21) cur.x=cur.ox+cur.indent end
function I.SameLine(_,off,sp) local sx=var("ItemSpacing") if sp and sp>=0 then sx=sp end cur.same={(off and off~=0) and cur.x0+off or (cur.endx or cur.x)+sx,cur.line_y or cur.y} end
function I.SetNextItemWidth(_,w) next_=w end
function I.CreateImage() return nil end
function I.Image(_,_,w,h) item("img",w,h,true) end
function I.Image_GetSize() return 250,86 end
function I.BeginGroup() cur.grp=cur.grp or {} local x,y=place() table.insert(cur.grp,{x,y,cur.ox,cur.maxx,cur.maxy,cur.indent}) cur.ox,cur.x,cur.y=x,x,y cur.indent=0 cur.maxx,cur.maxy=x,y cur.line_y=nil end
function I.EndGroup() local g=table.remove(cur.grp) local w,h=cur.maxx-g[1],cur.maxy-g[2] cur.ox=g[3] cur.indent=g[6] cur.maxx,cur.maxy=math.max(g[4],cur.maxx),math.max(g[5],cur.maxy) last={x=g[1],y=g[2],w=w,h=h} cur.line_y=g[2] cur.line_h=0 advance(g[1],g[2],w,h) end
function I.PushID(_,s) table.insert(cur.ids,tostring(s)) end
function I.PopID() if #cur.ids==0 then err("PopID") end table.remove(cur.ids) end
function I.BeginDisabled(_,b) local on=b~=false dstack[#dstack+1]=on if on then dis=dis+1 end end
function I.EndDisabled() local on=table.remove(dstack) if on==nil then err("EndDisabled") end if on then dis=dis-1 end end
-- tables: fixed and stretched columns, a header, and a child of its own when it scrolls
function I.BeginTable(_,id,n,fl,ow,oh)
  local sc=(fl or 0)&const("TableFlags_ScrollY")~=0
  if sc then I.BeginChild(nil,id,ow,oh,0,0) cur.kind="Table" end
  cur.tbl={n=n,c=0,x=cur.x,w=availw(),cols={},sc=sc,sx=(fl or 0)&const("TableFlags_ScrollX")~=0} return true end
local function columns(t)
  if t.cx then return end t.cx,t.cw={},{} local pad=var("CellPadding") local left,sum=t.w,0
  for i=1,t.n do local c=t.cols[i] if c and c.fixed then left=left-c.w-2*pad else sum=sum+(c and c.w or 1) end end
  local x=t.x for i=1,t.n do local c=t.cols[i] local w=c and c.fixed and c.w or math.max(8,left*(c and c.w or 1)/math.max(sum,.001)-2*pad) t.cx[i]=x+pad t.cw[i]=w x=x+w+2*pad end end
function I.EndTable() local t=cur.tbl cur.tbl=nil cur.cellr=nil if t.sc then cur.kind="Child" I.EndChild() else cur.x=cur.ox+cur.indent cur.y=math.max(cur.maxy,cur.y) end end
function I.TableSetupScrollFreeze() end
function I.TableSetupColumn(_,l,fl,w) local t=cur.tbl t.cols[#t.cols+1]={l=l,fixed=(fl or 0)&const("TableColumnFlags_WidthFixed")~=0,w=w and w>0 and w or 1} end
function I.TableHeadersRow() local t=cur.tbl columns(t) local _,h=tsize("A") local y=cur.y rec({t="rectf",x1=t.x,y1=y,x2=t.x+t.w,y2=y+h+10,c=col("TableHeaderBg"),r=0}) for i=1,t.n do if t.cols[i] then text(t.cx[i],y+5,col("Text"),vis(t.cols[i].l)) end end cur.y=y+h+10 cur.maxy=math.max(cur.maxy,cur.y) end
function I.TableNextRow() end
function I.TableNextColumn() local t=cur.tbl columns(t) local _,pad=var("CellPadding") local i=t.c%t.n
  if i==0 then t.y=math.max(cur.maxy,cur.y==cur.oy and cur.y or 0)+pad if t.c>0 then t.y=t.y+pad rec({t="line",x1=t.x,y1=t.y-pad,x2=t.x+t.w,y2=t.y-pad,c=col("TableBorderLight"),th=1}) end end
  cur.x=t.cx[i+1] cur.cellr=t.cx[i+1]+t.cw[i+1] cur.y=t.y cur.same=nil cur.line_y=nil t.c=t.c+1 return true end
-- clipper
function I.CreateListClipper() return {clip=true} end
function I.ListClipper_Begin(c,n,h) c.n=n c.h=h or select(2,tsize("A"))+select(2,var("ItemSpacing")) c.st=0 c.y=cur.y end
function I.ListClipper_Step(c)
  if c.st~=0 then cur.y=c.y+c.n*c.h cur.maxy=math.max(cur.maxy,cur.y) return false end
  c.st=1 local a=math.max(0,math.floor((cur.clip[2]-c.y)/c.h)) c.a=math.min(a,c.n) c.b=math.min(c.n,math.max(c.a,math.ceil((cur.clip[4]-c.y)/c.h))) cur.y=c.y+c.a*c.h return c.n>0 end
function I.ListClipper_GetDisplayRange(c) return c.a,c.b end
function I.ListClipper_End() end
-- queries
function I.ValidatePtr(p) return p~=nil and p~=false end
local function cp() if cur.same then return cur.same[1],cur.same[2] end return cur.x,cur.y end
local function setp(x,y) cur.same=nil cur.x,cur.y=x,y cur.setpos=true cur.line_y=nil end
function I.GetContentRegionAvail() local _,y=cp() return math.max(0,availw()),math.max(0,cur.y0+cur.h-cur.py-y) end
function I.GetCursorScreenPos() return cp() end
function I.SetCursorScreenPos(_,x,y) setp(x,y) end
function I.GetCursorPos() local x,y=cp() return x-cur.x0,y-cur.y0+cur.sy end
function I.SetCursorPos(_,x,y) setp(cur.x0+x,cur.y0+y-cur.sy) end
function I.GetCursorPosX() return (cp())-cur.x0 end
function I.GetCursorPosY() return select(2,cp())-cur.y0+cur.sy end
function I.SetCursorPosX(_,v) local _,y=cp() setp(cur.x0+v,y) end
function I.SetCursorPosY(_,v) local x=cp() setp(x,cur.y0+v-cur.sy) end
function I.GetWindowPos() return cur.x0,cur.y0 end
function I.GetWindowSize() return cur.w,cur.h end
function I.IsWindowDocked() return false end
function I.GetWindowWidth() return cur.w end
function I.GetWindowHeight() return cur.h end
function I.GetItemRectMin() return last.x,last.y end
function I.GetItemRectMax() return last.x+last.w,last.y+last.h end
function I.GetItemRectSize() return last.w,last.h end
function I.IsItemHovered(_,f) return (last.hov or (f and last.over)) and true or false end
function I.IsItemActive() return last.active==true end
function I.IsItemActivated() return last.act_now==true end
function I.IsItemDeactivated() return last.released==true end
function I.IsItemClicked(_,b) return last.hov==true and RIG.down[b or 0]==true and not RIG.prev[b or 0] end
function I.IsAnyItemActive() return active~=nil or RIG.editing~=nil end
function I.IsMouseDown(_,b) return RIG.down[b]==true end
function I.IsMouseClicked(_,b) return RIG.down[b]==true and not RIG.prev[b] end
function I.IsMouseReleased(_,b) return not RIG.down[b] and RIG.prev[b]==true end
function I.IsMouseDoubleClicked(_,b) return b==0 and RIG.dbl==true end
function I.IsMouseDragging(_,b,t) return RIG.down[b]==true and RIG.act_at~=nil and (math.abs(RIG.mx-RIG.act_at[1])+math.abs(RIG.my-RIG.act_at[2]))>(t or 6) end
function I.GetMousePos() return RIG.mx,RIG.my end
function I.GetMouseDelta() return RIG.mx-RIG.pmx,RIG.my-RIG.pmy end
function I.GetMouseWheel() return RIG.wheel,0 end
function I.GetKeyMods() return RIG.mods end
function I.IsKeyPressed(_,k) return RIG.keys[k]==true end
function I.IsKeyReleased(_,k) return RIG.pkeys~=nil and RIG.pkeys[k]==true and not RIG.keys[k] end
function I.IsKeyDown() return false end
function I.IsWindowFocused() return (focus or cur.root)==cur.root end
function I.IsWindowHovered() return inwin(cur) and inrect(cur.x0,cur.y0,cur.w,cur.h) end
function I.GetFrameHeight() return frame_h() end
function I.GetFrameHeightWithSpacing() return frame_h()+select(2,var("ItemSpacing")) end
function I.GetTextLineHeight() return select(2,tsize("A")) end
function I.GetTextLineHeightWithSpacing() return select(2,tsize("A"))+select(2,var("ItemSpacing")) end
function I.GetScrollY() return cur.sy end
function I.GetScrollMaxY() return cur.maxsy or 0 end
function I.SetScrollY(_,v) cur.sy=math.max(0,math.min(v,cur.maxsy)) end
for _,k in ipairs{"SetScrollHereY","SetMouseCursor","SetItemDefaultFocus","SetKeyboardFocusHere","SetClipboardText"} do I[k]=function() end end
function I.GetWindowDrawList() return cur end
function I.PointConvertNative(_,x,y) return x,y end
function I.GetMainViewport() return {} end
function I.Viewport_GetWorkSize() return 1920,1040 end
function I.Viewport_GetWorkPos() return 0,0 end
-- drag and drop
function I.BeginDragDropSource()
  if last.active and RIG.act_at and (math.abs(RIG.mx-RIG.act_at[1])+math.abs(RIG.my-RIG.act_at[2]))>6 then
    drag=drag or {} begin("##drag",RIG.mx+12,RIG.my+12,200,30,{bg=col("PopupBg"),bd=col("Border")}) cur.kind="Drag" return true end
  return false end
function I.SetDragDropPayload(_,t,p) drag.t,drag.p=t,p return true end
function I.EndDragDropSource() finish("Drag") end
function I.BeginDragDropTarget() return drag~=nil and inwin(cur) and inrect(last.x,last.y,last.w,last.h) end
function I.AcceptDragDropPayload(_,t) if drag and drag.t==t and not RIG.down[0] then return true,drag.p end return false end
function I.AcceptDragDropPayloadFiles() return false,0 end
function I.GetDragDropPayload() return false end
function I.GetDragDropPayloadFile() return false,"" end
function I.EndDragDropTarget() end
-- drawing
local function D(f) return function(dl,...) if dl~=cur then err("draw list of another window") end f(...) end end
I.DrawList_AddRectFilled=D(function(a,b,c,d,k,r_,fl) rec({t="rectf",x1=a,y1=b,x2=c,y2=d,c=k,r=r_ or 0,fl=fl==const("DrawFlags_RoundCornersTop") and 1 or fl==const("DrawFlags_RoundCornersBottom") and 2 or 0}) end)
I.DrawList_AddRect=D(function(a,b,c,d,k,r_,_,th) rec({t="rect",x1=a,y1=b,x2=c,y2=d,c=k,r=r_ or 0,th=th or 1}) end)
I.DrawList_AddLine=D(function(a,b,c,d,k,th) rec({t="line",x1=a,y1=b,x2=c,y2=d,c=k,th=th or 1}) end)
I.DrawList_AddCircleFilled=D(function(x,y,r_,c) rec({t="circlef",x=x,y=y,r=r_,c=c}) end)
I.DrawList_AddCircle=D(function(x,y,r_,c,_,th) rec({t="circle",x=x,y=y,r=r_,c=c,th=th or 1}) end)
I.DrawList_AddTriangleFilled=D(function(a,b,c,d,e,f,k) rec({t="tri",x1=a,y1=b,x2=c,y2=d,x3=e,y3=f,c=k}) end)
I.DrawList_AddText=D(function(x,y,c,s) text(x,y,c,tostring(s)) end)
I.DrawList_AddTextEx=D(function(f,s,x,y,c,t) text(x,y,c,t,f,s) end)
I.DrawList_PathArcTo=D(function(x,y,r_,a,b) cur.arc={x,y,r_,a,b} end)
I.DrawList_PathStroke=D(function(c,_,th) local a=cur.arc rec({t="arc",x=a[1],y=a[2],r=a[3],a1=a[4],a2=a[5],c=c,th=th or 1}) end)
I.DrawList_PushClipRect=function(dl,a,b,c,d) dl.cs=dl.cs or {} table.insert(dl.cs,dl.clip) dl.clip=clip(dl.clip,{a,b,c,d}) end
I.DrawList_PopClipRect=function(dl) dl.clip=table.remove(dl.cs) end
local made={}
setmetatable(R,{__index=function(_,k)
  local n=k:match("^ImGui_(.*)") if not n then return nil end
  local s=SIG[n] if not s then return nil end
  if made[n] then return made[n] end
  local f=I[n]
  if s.max==0 then local v=const(n) f=function() return v end
  elseif not f then f=function() err("rig lacks "..n) end end
  if n=="CreateContext" or n=="CreateListClipper" then made[n]=f return f end
  local fn=function(...)
    RIG.calls=RIG.calls+1
    local a=select("#",...)
    if a<s.req then err(n..": "..a.." of "..s.req.." arguments") elseif a>s.max and s.max>0 then err(n..": too many arguments ("..a..")") end
    for i=1,a do
      local v,kind=select(i,...),s.k:sub(i,i)
      if v==nil and i<=s.req then err(n..": argument "..i.." is nil") end
      if v~=nil then
        if kind=="i" and (type(v)~="number" or math.tointeger(v)==nil) then err(n..": argument "..i.." not an integer: "..tostring(v)) end
        if kind=="d" and (type(v)~="number" or v~=v) then err(n..": argument "..i.." not a number: "..tostring(v)) end
        if kind=="s" and type(v)~="string" and type(v)~="number" then err(n..": argument "..i.." not text: "..type(v)) end
      end end
    return f(...) end
  made[n]=fn return fn end})
reaper=R
RIG.frame=0
local function drew(k) for _,w in ipairs(order) do if w.popup==k then return true end end return false end
function RIG.step(f)
  RIG.frame=RIG.frame+1 RIG.now=RIG.now+(RIG.dt or 1/30)
  order={} hot=nil RIG.seen={} RIG.tip=nil RIG.wheeled=nil RIG.pmx,RIG.pmy=RIG.lmx or RIG.mx,RIG.lmy or RIG.my
  RIG.hoverwin=nil
  local o=RIG.order or {}
  for pass=1,2 do for i=#o,1,-1 do local w=o[i]
    if not RIG.hoverwin and w.id~="##drag" and (pass==1)==(w.popup~=nil) and (not w.popup or popups[w.popup]) and RIG.mx>=w.x0 and RIG.mx<w.x0+w.w and RIG.my>=w.y0 and RIG.my<w.y0+w.h then RIG.hoverwin=w end end end
  local modal for k in pairs(popups) do local w=wins[k] if w and w.modal then modal=w end end
  if modal and RIG.hoverwin and not RIG.hoverwin.popup then RIG.hoverwin=nil end
  if RIG.down[0] and not RIG.prev[0] then RIG.editing=nil end
  if (RIG.down[0] and not RIG.prev[0]) or (RIG.down[1] and not RIG.prev[1]) then
    local keep={} local w=RIG.hoverwin while w do if w.popup then keep[w.popup]=true end w=w.up and w.up.root end
    local shut=false
    for k in pairs(popups) do if not keep[k] and not (wins[k] and wins[k].modal) then popups[k]=nil shut=true end end
    if shut and not (RIG.hoverwin and RIG.hoverwin.popup) then RIG.hoverwin=nil end end
  if RIG.keys[const("Key_Escape")] then for k in pairs(popups) do popups[k]=nil focus=nil end end
  local ok,e=xpcall(f,debug.traceback)
  if not ok then err("CRASH "..e) stack={} cur=nil fstack={} colstack={} varstack={} dstack={} SC={} dis=0 RIG.dead=true return false end
  if #stack~=0 then err("windows left open: "..cur.id) stack={} cur=nil end
  if #colstack+#varstack+#fstack+#dstack~=0 then err("stacks left over at the end") end
  if not RIG.down[0] then drag=nil active=nil end
  for k,p in pairs(popups) do if p.n<RIG.frame and not drew(k) then popups[k]=nil end end
  for k,p in pairs(popups) do if p.menu then local w=wins[k] local up=w and w.up and w.up.root local h=RIG.hoverwin
    local q=p.r if w and h and h==up and q and not (RIG.mx>=q[1] and RIG.mx<q[1]+q[3] and RIG.my>=q[2] and RIG.my<q[2]+q[4]) then popups[k]=nil end end end
  RIG.order=order RIG.prev={[0]=RIG.down[0],[1]=RIG.down[1]} RIG.lmx,RIG.lmy=RIG.mx,RIG.my RIG.pkeys=RIG.keys RIG.keys={} RIG.wheel=0 RIG.dbl=false RIG.typed=nil
  return e end
function RIG.save(path)
  local f=io.open(path,"w")
  local function q(v)
    if type(v)=="string" then return '"'..v:gsub('[\\"]',"\\%0"):gsub("[^\32-\126]",function(c) return string.format("\\u%04x",c:byte()) end)..'"'
    elseif type(v)=="table" then return string.format("[%.2f,%.2f,%.2f,%.2f]",v[1],v[2],v[3],v[4])
    elseif math.type(v)=="float" then return string.format("%.3f",v) end return tostring(v) end
  local function dump(w) for _,c in ipairs(w.log) do local o={} for k,v in pairs(c) do o[#o+1]='"'..k..'":'..q(v) end f:write("{"..table.concat(o,",").."}\n") end end
  for _,w in ipairs(RIG.order) do if not w.popup then dump(w) end end
  for _,w in ipairs(RIG.order) do if w.popup then dump(w) end end f:close() end
return RIG
