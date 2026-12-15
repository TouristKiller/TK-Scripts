-- A folder with a great many samples: it comes in while the window goes on, the
-- lists are the ones you would have had in one go, and only what is in sight is
-- drawn. The clock here moves on a little every time it is read, so the work is
-- cut up the same way on every computer.
arg[0]=arg[0] or "./big_folder.lua" RIG_W,RIG_H=1280,900 ENGINE=arg[2] or "tracks"
local L=dofile("./app.lua") local RIG,app=L.RIG,L.app
local n,bad=0,0 local function ok(w,c,x) n=n+1 if not c then bad=bad+1 print("FAIL "..w..(x~=nil and ("  got "..tostring(x)) or "")) end end
local Sort,Scanner,Tags=require("core.sortlist"),require("core.scanner"),require("core.tags")
local Browser=require("ui.browser_view") local model,B=Browser.model,app.browser
local ticks=reaper.time_precise() reaper.time_precise=function() ticks=ticks+0.001 return ticks end

local kinds={"Kick","Snare","clap","Closed Hat","Perc","Synth Loop","Vox","bass","FX Riser","Tom"}
local ROOT,count="D:/All Samples",0
for f=1,120 do for i=1,50 do local d=string.format("%s/%s %d/Pack %d",ROOT,f%2==0 and "vendor" or "Vendor",f%7,f) local p=string.format("%s/%s %d.wav",d,kinds[(i+f)%#kinds+1],(i*37)%101) count=count+1 if not RIG.files[d] then RIG.add_file(p) else table.insert(RIG.files[d],p:match("[^/]+$")) RIG.isfile[p]=true end end end
local function same(a,b) if #a~=#b then return false,#a.." and "..#b end for i=1,#a do if a[i]~=b[i] then return false,i..": "..a[i].." and "..b[i] end end return true end
local function go(till,most) local k=0 while not till() and k<(most or 4000) do L.go(1) k=k+1 end return k end
local function ready() return not B.work end

-- sorting in pieces is sorting
do local list={} math.randomseed(7) for i=1,5000 do list[i]=i%9==0 and string.format("dir %d/%d.wav",i,math.random(40)) or string.format("x%d/Snare %d.wav",i,math.random(300)) end
  for _,m in ipairs({{"name",false},{"name",true},{"length",false},{"length",true}}) do local v=function(p) local k=tonumber(p:match("(%d+)%.wav")) return k%5>0 and k%50 or nil end
    local yields=0 local a,b=Sort.apply(list,m[1],m[2],v),Sort.apply(list,m[1],m[2],v,function() yields=yields+1 end) ok("sorted the same: "..m[1].." "..tostring(m[2]),same(a,b)) ok("in pieces",yields>5000) end end

app.set_view("browser") L.go(3)
local small=#B.files ok("a small folder is there at once",ready() and small>0)
local function pick(id) B.selected_id=id for _,c in ipairs(B.collections) do if c.id==id then model.select_collection(app,c,true) end end end
B.collections[#B.collections+1]={id="big",name="All Samples",path=ROOT,recursive=true}
pick("big") ok("choosing it does not wait for it",not ready() and #B.files==0) ok("and says so",model.is_loading(app) and model.loading_text(app):find("Reading")~=nil,model.loading_text(app))
local k=go(ready) ok("it takes some frames",k>5,k) ok("all of it",#B.files==count and B.last_scan_label==count.." / "..count,B.last_scan_label)
local whole=Scanner.scan_pool({folders={ROOT},recursive=true,files={}}) ok("in the order it is read in one go",same(B.files,whole)) ok("sorted by name",same(B.display_files,Sort.apply(whole,"name",false))) ok("analysed counted",B.analysis_count==0)

-- by folder
local groups,total=B.display_groups,0 for _,g in ipairs(groups) do total=total+#g.files end ok("120 folders",#groups==120 and total==count,#groups)
local key_ok=true for i=2,#groups do if not (Sort.natural_key(groups[i-1].dir)<Sort.natural_key(groups[i].dir)) then key_ok=false end end ok("folders in order",key_ok)
local function rows() local heads,samples=0,0 for id,q in pairs(RIG.rects) do if q.frame==RIG.frame then if id:find("##folder_group_",1,true) then heads=heads+1 elseif id:find("##file_",1,true) or id:find("%.wav") then samples=samples+1 end end end return heads,samples end
L.go(2) local heads=rows() ok("only the headings in sight",heads>3 and heads<60,heads)
local first="##folder_group_"..groups[1].key L.press(first,.5) L.go(2) ok("a folder opens",B.folders_open and next(B.folders_open[B.shown_key])==groups[1].key)
B.selected_file=groups[1].files[1] B.auto_audition=false model.step(app,1) ok("the arrows walk what is open",B.selected_file==groups[1].files[2],B.selected_file) model.step(app,500) ok("and stop at its end",B.selected_file==groups[1].files[50],B.selected_file)
B.selected_file,B.scroll_to_selected=groups[1].files[1],true L.go(4) L.press(first,.5) L.go(2) ok("and shuts",next(B.folders_open[B.shown_key])==nil)
B.folder_header_action="expand" L.go(3) local h,s=rows() ok("all open, few drawn",h+s<120,h+s) model.step(app,1) B.selected_file=groups[90].files[25] B.scroll_to_selected=true L.go(4) ok("found by the arrows, far down",B.scroll_to_selected~=true) model.step(app,1) ok("goes on from there",B.selected_file==groups[90].files[26],B.selected_file)
B.folder_header_action="collapse" L.go(3) ok("all shut",next(B.folders_open[B.shown_key])==nil)
B.folders_open[B.shown_key][groups[40].key]=true B.folders_rev=(B.folders_rev or 0)+1

-- looking for something while it is still at it
local dir40=groups[40].key local function search(t) B.search=t model.refresh_collection(app,false) end
search("ki") search("kick") go(ready) local want={} for _,f in ipairs(whole) do if f:match("[^/]+$"):lower():find("kick",1,true) then want[#want+1]=f end end
ok("the last word counts",same(B.filtered_files,want)) ok("and in order",same(B.display_files,Sort.apply(want,"name",false))) ok("the folder you opened stays open",B.folders_open[B.shown_key][dir40]==true)
search("") go(ready) ok("all back",#B.display_files==count)
B.sort_desc=true L.go(1) go(ready) ok("Z to A",same(B.display_files,Sort.apply(whole,"name",true))) ok("folders too",B.display_groups[1].key==groups[120].key) B.sort_desc=false L.go(1) go(ready)
B.list_flat=true L.go(1) go(ready) L.go(1) ok("flat",B.display_groups==nil) B.list_flat=false L.go(1) go(ready) ok("by folder again",B.display_groups~=nil and #B.display_groups==120)

-- by length: only what is in an open folder is read, and what is in view first
do local Duration=require("core.duration") local real,read=reaper.PCM_Source_CreateFromFile,{} reaper.PCM_Source_CreateFromFile=function(p) read[#read+1]=p return real(p) end
  local function at_rest() return ready() and not B.lengths_busy and not B.lengths_fresh and B.sort_progress==math.floor(Duration.cache_size()/128)..":"..(B.lengths_done or 0) end
  local function in_order(list) for i=2,#list do if (Duration.seconds(list[i-1]) or 0)>(Duration.seconds(list[i]) or 0) then return false end end return true end
  B.folder_header_action="collapse" L.go(2) Duration.clear_cache() read={} B.sort_mode="length" L.go(60) ok("all shut: nothing read",#read==0,#read)
  local g=B.display_groups[1] local key=g.key B.folders_open[B.shown_key][key]=true B.folders_rev=B.folders_rev+1 L.go(2) go(function() return #read>=50 and at_rest() end) L.go(30) go(at_rest)
  local inside=true for _,p in ipairs(read) do if not p:lower():gsub("\\","/"):find(key,1,true) then inside=false end end ok("one open: that one",#read==50 and inside,#read) ok("and in order",in_order(B.display_groups[1].files) and B.display_groups[1].key==key)
  local last=B.display_groups[120] read={} B.folder_header_action="expand" L.go(1) B.selected_file=last.files[25] B.scroll_to_selected=true L.go(6) local seen=#read L.go(40) local near=0 for i=seen+1,#read do if read[i]:lower():gsub("\\","/"):find(last.key,1,true) then near=near+1 end end ok("what is in view goes first",near>5,near.." of "..(#read-seen))
  local most=0 for _=1,50 do local a=#read L.go(1) most=math.max(most,#read-a) end ok("a few a frame",most<=5,most)
  RIG.down[0]=true L.go(1) local held=#read L.go(5) ok("not with a button down",#read==held,#read-held) RIG.down[0]=nil
  B.list_flat=true B.search="tom 1" model.refresh_collection(app,false) go(ready) local few=#B.filtered_files local function known() local k=0 for _,f in ipairs(B.filtered_files) do if Duration.is_cached(f) then k=k+1 end end return k end
  for _=1,40 do L.go(25) if known()==few and at_rest() then break end end L.go(30) go(at_rest) ok("flat: all of them",few>20 and known()==few,known().." of "..few) ok("in order too",in_order(B.display_files) and #B.display_files==few) B.search="" model.refresh_collection(app,false) go(ready)
  B.list_flat=false B.folder_header_action="collapse" B.sort_mode="name" L.go(1) go(ready) L.go(2) reaper.PCM_Source_CreateFromFile=real end

-- tags are counted when asked for
ok("not counted yet",B.tag_facets==nil) L.press("##tag_filter_btn") go(function() return B.tag_facets~=nil and not B.facets_job end) L.go(2)
do local a,ua=Tags.filter_facets(whole,B.tag_filter) local fine=B.tag_unmeasured==ua for id,list in pairs(a) do local b=B.tag_facets[id] or {} if #b~=#list then fine=false end for i,v in ipairs(list) do if not b[i] or b[i].n~=v.n or b[i].label~=v.label then fine=false end end end ok("counted right",fine) end
L.key("Escape") L.go(2)

-- another folder halfway, and back
model.refresh_collection(app,true) L.go(2) ok("a rescan leaves the list",not ready() and #B.files==count) pick("a") ok("another folder at once",ready() and #B.files==small,#B.files) L.go(5) ok("and it stays that one",#B.files==small)
pick("big") go(ready) ok("back",#B.files==count)
model.refresh_collection(app,true) model.finish(app) ok("or all of it now",ready() and same(B.files,whole))

-- the Machine page
app.set_view("machine") L.go(3) L.press("##kind_2") go(function() return not app.strip.finding end) local Kit=require("ui.machine.kit") want={} for _,f in ipairs(B.files) do if Kit.is(f,"kick") or Kit.is(f,"808") then want[#want+1]=f end end ok("Kick",#want>0 and same(app.strip.files,want),#app.strip.files)
app.strip.search="pack 3 kick" L.go(1) go(function() return not app.strip.finding end) local all=true for _,f in ipairs(app.strip.files) do for _,w in ipairs({"pack","3","kick"}) do if not f:lower():find(w,1,true) then all=false end end end ok("and words",all and #app.strip.files>0 and #app.strip.files<#want,#app.strip.files)
app.strip.search="" L.press("##kind_1") ok("All",#app.strip.files==count,#app.strip.files)
ok("roll",Kit.roll(app)>0)
pick("big") model.refresh_collection(app,true) L.go(1) B.collections[#B.collections]=nil pick("b") go(ready) ok("gone while it was being read",#B.files==30,#B.files)
print("big folder "..ENGINE..": "..n.." checks, "..bad.." failed, "..tostring(RIG.nerr or 0).." rig errors")
