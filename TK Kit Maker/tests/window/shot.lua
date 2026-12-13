RIG_W,RIG_H=tonumber(arg[3]),tonumber(arg[4])
VIEW=os.getenv("TK_VIEW") if VIEW=="" then VIEW=nil end
local L=dofile((arg[0]:match("^(.*)[/\\]") or ".").."/app.lua")
L.go(30) L.beat() L.away() L.go(60) L.RIG.save(arg[2])
io.stderr:write(L.RIG.calls.." calls, errors "..tostring(L.RIG.nerr or 0).."\n")
