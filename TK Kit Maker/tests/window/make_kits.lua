-- Make kits: every control on both pages, pressed by its name
RIG_W,RIG_H=tonumber(arg[3] or 1148),tonumber(arg[4] or 805) VIEW="explosion"
local L=dofile("./app.lua") local RIG,app=L.RIG,L.app
local fill=dofile("./make_fill.lua")
local ok,bad=0,0
local function check(n,v) if v then ok=ok+1 else bad=bad+1 print("FAIL "..n) end end
local function has(id) local q=RIG.rects[id] return q and q.frame==RIG.frame end
-- in view: scrolled to when it is further down its card
local function show(id) local q=L.rect(id) if not q then return end
  for _=1,60 do q=RIG.rects[id] local c=q.clip local m=q.y+q.h/2
    if m>=c[2]+4 and m<=c[4]-4 then return true end
    local above=m<c[2]+4 if c[4]-c[2]<8 or c[3]<=c[1] then above=q.y<RIG_H*.4 L.at(20+RIG_W*.5,20+RIG_H*.4) else L.at((c[1]+c[3])/2,(c[2]+c[4])/2) end RIG.wheel=above and .7 or -.7 L.go() RIG.wheel=0 L.go() end
  print("out of reach: "..id) return false end
local function press(id,fx) if show(id) then L.press(id,fx) L.go(4) else L.rect(id) end end
local function typed(id,s) press(id) RIG.typed=s L.go(2) RIG.editing=nil end
local function esc() for k in pairs(RIG.popups) do RIG.popups[k]=nil end L.go(2) end
reaper.JS_Dialog_BrowseForFolder=reaper.JS_Dialog_BrowseForFolder
local Dialogs=require("core.dialogs") local answer="C:/Samples/Loops"
Dialogs.browse_folder=function() return answer end Dialogs.browse_file=function() return L.file("Kick",2) end
local ran={} local Engine=require("core.engine")
local new_batch=Engine.new_batch
Engine.new_batch=function(k) ran[#ran+1]=k return {done=true,index=1,total=1,errors={},kitdef=k,kits={{name="Test",dest="D:/Kits",results={1,2},errors={"one"},seed=7,stitched="a/b.wav",stitched_only_removed=2}},step=function() end} end

-- Explosion ------------------------------------------------------------------
local e=app.explosion L.go(3)
L.press("##expl_go") check("nothing runs without folders",#ran==0)
fill(L,"explosion") L.go(3)
check("samples are counted",e.found_files==96)
press("##expl_shape2") check("loops only",e.shape_mode=="loop") press("##expl_shape1") check("all again",e.shape_mode=="all")
press("##expl_recursive") check("subfolders off",e.recursive==false) press("##expl_recursive") check("subfolders on",e.recursive==true)
e.found_files=nil press("##expl_rescan") check("rescan",e.found_files==96)
press("##expl_src_browse") check("browse source",e.source_folder=="C:/Samples/Loops") e.source_folder="C:/Samples/Dusty Basement" press("##expl_rescan")
typed("##expl_src","x") check("type a folder",e.source_folder:sub(-1)=="x") e.source_folder="C:/Samples/Dusty Basement" press("##expl_rescan")
press("##expl_count",.9) check("slots",e.count>100) check("the first note follows",e.start_note<=127-e.count+1) e.count,e.start_note=16,36 L.go()
press("##expl_note",.2) check("first note",e.start_note<36) e.start_note=36
press("##expl_pattern_clean") check("drop the empty one",not e.pattern:find("Vocal") and e.pattern:find("Clap")~=nil)
press("##expl_pattern_add") L.press("##pat_add_tom") check("add a category",e.pattern:find("Tom")~=nil) esc()
press("##expl_pp") check("pattern presets open",has("##expl_pp_name")) L.press("##bi_Classic 4") check("a ready-made pattern",e.pattern=="Kick, Snare, Hihat, Clap") esc()
e.pattern="" typed("##expl_pattern","Kick") check("type a pattern",e.pattern=="Kick")
for _,a in ipairs(require("core.tags").BIAS_AXES) do check("axis "..a.." is there",e.tag_bias[a]~=nil) end
press("##on") check("an axis goes on",(function() for _,a in pairs(e.tag_bias) do if type(a)=="table" and a.enabled then return true end end end)())
press("##center",.2) press("##focus",.9)
press("##expl_bias_enable") check("length bias",e.length_bias.enabled==true) press("##expl_bias_center",.1) check("length centre",e.length_bias.center<.2) press("##expl_bias_focus",.9) check("length focus",e.length_bias.focus>.8)
check("longest",show("##expl_maxlen")) press("##expl_bias_clear_cache") check("no sweep for one kit",not has("##expl_bias_sweep"))
typed("##expl_kit_name","My kit") check("kit name",e.kit_name=="My kit") e.kit_name="" press("##expl_name_generate") check("made-up name",e.kit_name~="") 
typed("##expl_name_seed","dark") check("start word",e.name_seed=="dark") press("##expl_name_mode") L.press("##expl_nm_three") check("three words",e.name_mode=="three") esc()
typed("##expl_alias","Kick") check("name in filename",e.alias=="Kick")
press("##expl_stitched_only") check("cue file waits for stitched",e.stitched_only==false) press("##expl_stitched") check("stitched",e.stitched==true) press("##expl_stitched_only") check("cue file only",e.stitched_only==true)
L.press("##expl_dst_browse") check("browse destination",e.destination=="C:/Samples/Loops") typed("##expl_dst","y") check("type a destination",e.destination:sub(-1)=="y")
L.press("##expl_seed_auto") check("keep the seed",e.seed_auto==false) local s0=e.seed L.press("##expl_seed_roll") check("roll",e.seed~=s0) check("seed field",has("##expl_seed"))
local s1=e.seed L.press("##expl_go") check("detonate runs",#ran==1 and ran[1].seed==s1) L.go(3) check("the result is said",has("##expl_result_close") and has("##expl_result_seed")) L.press("##expl_result_close") check("result closes",e.result==nil)
local o=ran[1] check("what was chosen goes along",#o.slots==16 and o.export.destination==e.destination and o.export.write_stitched==true and o.export.stitched_only==true and o.name_mode=="three" and o.export.length_bias.enabled==true)
-- Builder --------------------------------------------------------------------
L.press("##make2") L.go(2) check("starts empty",has("##builder_fresh")) press("##builder_fresh") check("fresh start",app.kitdef~=nil)
local b=app.builder L.go(2)
L.press("##export_go") check("no export without slots",#ran==1)
press("##builder_add_pool") check("a pool",#b.pool_order==1) L.go(2) check("opens at once",has("##alias"))
local p=app.pools[b.pool_order[1]]
typed("##alias","Z") check("name of the pool",p.alias:find("Z")~=nil) p.alias="Kick"
answer="C:/Samples/Dusty Basement/Kick" press("##add_folder") answer="C:/Samples/Dusty Basement/Tom" press("##add_folder") check("two folders",#p.folders==2)
press("##folder_up_2") check("move up",p.folders[1]:find("Tom")~=nil) press("##folder_down_1") check("move down",p.folders[1]:find("Kick")~=nil) press("##folder_up_1") check("the first stays first",p.folders[1]:find("Kick")~=nil)
press("##recursive") check("subfolders",p.recursive==false) press("##recursive")
press("##mode2") check("use up",p.mode=="use_up") press("##mode1") check("repeat",p.mode=="repeat")
press("##pool_shape3") check("one-shots",p.shape_mode=="oneshot") press("##pool_shape1")
press("##folder_bias_enable") check("favour a folder",p.folder_bias.enabled==true) press("##folder_bias_root") L.press("##folder_bias_root_2") check("around which",p.folder_bias.root==2) esc() press("##folder_bias_amount",.9) check("how much",p.folder_bias.amount>.5)
press("##pool_rescan") check("scan",#p.files==16) press("##folder_2") check("take a folder out",#p.folders==1) press("##pool_rescan")
do local R=require("core.relink") local was=R.dir_exists R.dir_exists=function(d) return not d:find("Kick") end L.go(2) check("a lost folder can be found",has("##folder_relink_1")) answer="C:/Samples/Dusty Basement/Tom" press("##folder_relink_1") check("relink",p.folders[1]:find("Tom")~=nil) R.dir_exists=was p.folders[1]="C:/Samples/Dusty Basement/Kick" L.go() press("##pool_rescan") end
press("##builder_add_pool") check("a second pool",#b.pool_order==2) press("##builder_pools_all") L.go(2) check("collapse all",not has("##alias")) press("##builder_pools_all") L.go(2) check("expand all",has("##alias")) 
press("##delete_pool") check("delete a pool",#b.pool_order==1) check("undo shows itself",has("##builder_undo")) L.press("##builder_undo") check("undo brings it back",#b.pool_order==2)
press("##add_slot") check("a slot",#app.kitdef.slots==1) press("##add_16_slots") check("sixteen more",#app.kitdef.slots==17)
app.kitdef.slots[1].midi_note=99 press("##renote") check("renumber",app.kitdef.slots[1].midi_note==36)
press("##sp_open") check("from pattern opens",has("##slot_pattern")) typed("##slot_pattern","Kick, Snare") L.press("##slot_pattern_add") L.press("##sp_add_clap") check("add a category here",b.slot_pattern=="Kick, Snare, Clap") L.go(2) if not has("##slot_pattern") then L.press("##sp_open") end check("patterns here too",has("##slots_pp") and has("##slot_pattern_count") and has("##slot_pattern_pool")) L.press("##slot_pattern_go") check("slots from a pattern",#app.kitdef.slots==16 and app.kitdef.slots[1].pool_id==b.pool_order[1]) esc()
b.quick_white_a,b.quick_white_b,b.quick_black=b.pool_order[1],b.pool_order[1],b.pool_order[2] press("##qp_open") check("quick layout opens",has("##qp_a") and has("##qp_b") and has("##qp_black")) L.press("##qp_generate") check("128 slots",#app.kitdef.slots==128) esc() L.press("##builder_undo") check("and back",#app.kitdef.slots==16)
for i=16,2,-1 do table.remove(app.kitdef.slots,i) end L.go(3) local s=app.kitdef.slots[1]
check("number, note and pad",has("##slot_number") and has("##slot_note") and has("##slot_pad"))
press("##slot_pool") L.press("##pool_opt_"..b.pool_order[2]) check("pool of a slot",s.pool_id==b.pool_order[2]) esc() s.pool_id=b.pool_order[1]
press("##slot_filter") check("own word",has("##filter_custom")) L.press("##filter_snare") check("filter",s.category=="snare") esc()
-- (below 500 these columns are a scroll to the side away, which the rig cannot do)
if RIG_W>=500 then
press("##slot_char") check("character of a slot",has("##slot_char_clear")) L.press("##on") check("and it goes on",require("core.tags").bias_active(s.tag_bias)) L.press("##slot_char_clear") check("cleared",s.tag_bias==nil) esc()
press("##lock") check("lock",s.lock_file~=nil) L.go(2) press("##unlock") check("unlock",s.lock_file==nil)
end
press("##builder_presets") check("presets",has("##preset_name") and has("##preset_save")) esc()
L.press("##part2") L.go(3) local x,n=app.kitdef.export,app.kitdef.naming
press("##on") press("##export_bias_enable") check("length",x.length_bias.enabled==true) press("##export_bias_sweep") check("sweep",x.length_bias.sweep==true) press("##export_bias_focus",.9) check("focus",x.length_bias.focus>.8) check("longest here",show("##export_maxlen")) press("##export_bias_clear_cache")
typed("##export_name_prefix","Set") check("prefix",app.kitdef.name_prefix=="Set") press("##export_name_generate") check("a name stays",app.kitdef.name_prefix=="Set") app.kitdef.name_prefix=nil press("##export_name_generate") check("a made-up one",app.kitdef.name_prefix~=nil)
typed("##export_name_seed","dark") check("start word here",app.kitdef.name_seed=="dark") press("##export_name_mode") L.press("##export_nm_three") check("three words here",app.kitdef.name_mode=="three") esc()
press("##export_prefix_style") L.press("##prefix_01") check("number style",n.prefix_style=="01") esc() press("##export_note_style") L.press("##note_style_none") check("notation",n.note_style=="none") esc()
typed("##export_separator","-") check("separator",n.separator:find("-",1,true)~=nil) press("##export_include_type") check("pool name",n.include_type==false)
for id,k in pairs{midilog="write_midilog",sourcelog="write_sourcelog",usedlog="write_usedlog",stitched="write_stitched"} do press("##export_"..id) check(k,x[k]==true) end press("##export_stitched_only") check("cue file only here",x.stitched_only==true)
answer="D:/Kits" L.press("##export_dest_browse") check("destination",x.destination=="D:/Kits") L.press("##export_kit_count",.5) check("many kits",x.kit_count>50)
L.press("##export_seed_roll") check("roll here",app.kitdef.seed_auto==false) L.press("##export_seed_auto") check("new seed each time",app.kitdef.seed_auto==true)
L.press("##export_go") check("export runs",#ran==2 and ran[2]==app.kitdef) L.go(3) check("progress is said",has("##export_close_progress")) L.press("##export_close_progress") check("and closes",app.export_batch==nil)
L.press("##part1") L.go(2) if RIG_W>=500 then press("##delete_slot") check("delete a slot",#app.kitdef.slots==0) end
print(string.format("%dx%d: %d ok, %d failed, errors %d",RIG_W,RIG_H,ok,bad,RIG.nerr or 0))
