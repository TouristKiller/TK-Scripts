return function(L,page)
  local app=L.app
  local e=app.explosion e.source_folder="C:/Samples/Dusty Basement" e.destination="D:/Kits" e.pattern="Kick, Snare, Closed hihat, Open hihat, Clap, Vocal" e.found_files=nil
  if page~="builder" then return end
  local B=require("ui.builder_view") local Scanner=require("core.scanner")
  app.kitdef=B.new_kitdef() local names={"Kick","Snare","Hihat"}
  local dirs={{"Kick"},{"Snare","Clap","Rim"},{"Closed Hat"}}
  for i,n in ipairs(names) do local id="pool_"..i local fo={} for k,d in ipairs(dirs[i]) do fo[k]="C:/Samples/Dusty Basement/"..d end
    app.pools[id]={id=id,alias=n,folders=fo,recursive=true,files={},mode="repeat",shape_mode="all",_bag={}} Scanner.scan_pool(app.pools[id]) app.builder.pool_order[i]=id end
  app.builder.next_pool_n=4
  for i=1,16 do app.kitdef.slots[i]={number=i,pool_id=i~=14 and "pool_"..((i-1)%3+1) or nil,midi_note=35+i,pad=i,category=i%3==1 and "kick" or nil,type_label=i%3==1 and "Kick" or nil,lock_file=i==2 and L.file("Snare",1) or nil} end
  app.kitdef.export.destination="D:/Kits"
end
