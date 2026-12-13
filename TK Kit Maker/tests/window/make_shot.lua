-- pictures of the Make kits pages with something filled in:
-- log, width, height, page, part (builder: 2 = names and picking)
RIG_W,RIG_H=tonumber(arg[3]),tonumber(arg[4]) VIEW=arg[5]
local L=dofile((arg[0]:match("^(.*)[/\\]") or ".").."/app.lua")
L.make=dofile((arg[0]:match("^(.*)[/\\]") or ".").."/make_fill.lua")
L.go(3) if os.getenv("TK_EMPTY")~="1" then L.make(L,arg[5]) end L.go(3)
if arg[5]=="builder" and os.getenv("TK_EMPTY")~="1" then L.press("###header") L.app.builder.pools_collapsed=true L.press("##builder_pools_all") L.go(2) end
if arg[6]=="2" then L.press("##part2") end
L.away() L.go(10) L.RIG.save(arg[2])
io.stderr:write("errors "..tostring(L.RIG.nerr or 0).."\n")
