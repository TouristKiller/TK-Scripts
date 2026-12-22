-- Choosing a size in the settings: the window grows along, as far as the screen
-- (1920x1040 here) has room, and comes back to what it was.
RIG_W,RIG_H=1280,900 ENGINE="one"
local L=dofile("./app.lua") local RIG,app=L.RIG,L.app local json=require("core.json")
local n,bad=0,0 local function ok(w,c,x) n=n+1 if not c then bad=bad+1 print("FAIL "..w.."  got "..tostring(x)) end end
L.go(20) RIG.resizes=true
local function saved() return json.decode(RIG.ext["TK_Kit_Maker/browser_state"]).ui_scale end
local function pick(p) L.press("##settings_btn") L.go(3) L.press("##set_scale") L.go(3) if arg[2] then RIG.save(arg[2].."pick.jsonl") end L.press("##scale_"..p) L.go(6) L.key("Escape") L.go(4) L.away() end
pick(125) ok("bigger",RIG.size=="1600x1125" or RIG.size=="1600x1040",RIG.size) ok("saved",saved()==125,saved())
pick(200) ok("no further than the screen",RIG.size=="1920x1040",RIG.size) ok("on the screen",RIG.pos=="0,0",RIG.pos) ok("saved",saved()==200,saved())
pick(100) ok("back to what it was",RIG.size=="1280x900",RIG.size) ok("not kept at 100",saved()==nil,saved())
pick(75) ok("smaller",RIG.size=="960x675",RIG.size)
pick(100) ok("and back",RIG.size=="1280x900",RIG.size)
print("scale pick: "..n.." checks, "..bad.." failed, "..tostring(RIG.nerr or 0).." rig errors")
