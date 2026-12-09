-- @description TK_Trackname_Debug_Settings
-- @author TouristKiller
-- @version 1.1
-- @changelog
--   v1.1: Shows whether TK Trackname in Arrange is running, which version and from which file, every registered copy of the script, and what REAPER and SWS start at launch
-- @about
--   Diagnostic for "the Settings window does not open" (macOS). Run it while
--   TK Trackname in Arrange is running and the Settings window should be open
--   but cannot be seen. It changes nothing: it only writes what it finds to the
--   ReaScript console. Copy the console text and post it in the forum thread.

local r = reaper
local out = {}
local function add(fmt, ...) out[#out + 1] = string.format(fmt, ...) end
local function ext(section, key)
    local v = r.GetExtState(section, key)
    return v == "" and "(empty)" or v
end

add("TK Trackname settings diagnostic")
add("REAPER %s  OS %s", r.GetAppVersion(), r.GetOS())
add("ReaImGui %s  js_ReaScriptAPI %s",
    r.ImGui_GetVersion and tostring(select(3, r.ImGui_GetVersion())) or "MISSING",
    r.JS_ReaScriptAPI_Version and tostring(r.JS_ReaScriptAPI_Version()) or "MISSING")
add("")
add("settings_visible = %s", ext("TK_TRACKNAMES", "settings_visible"))
add("overlay_visible  = %s", ext("TK_TRACKNAMES", "overlay_visible"))
add("labels_hidden    = %s", ext("TK_TRACKNAMES", "labels_hidden_v2"))
add("saved size       = %s x %s", ext("TK_TRACKNAMES_SETTINGS_UI", "win_w"), ext("TK_TRACKNAMES_SETTINGS_UI", "win_h"))

local function rect(hwnd)
    if not r.JS_Window_GetRect then return "(js_ReaScriptAPI missing)" end
    local ok, L, T, R, B = r.JS_Window_GetRect(hwnd)
    if not ok then return "no rect" end
    return string.format("left %d top %d right %d bottom %d", L, T, R, B)
end

add("")
local main = r.GetMainHwnd()
add("REAPER main window: %s", rect(main))
if r.my_getViewport and r.JS_Window_GetRect then
    local _, L, T, R, B = r.JS_Window_GetRect(main)
    local l, t, rr, b = r.my_getViewport(L, T, R, B, L, T, R, B, false)
    add("its screen:         left %d top %d right %d bottom %d", l, t, rr, b)
end
if r.JS_Window_GetForeground then
    local fg = r.JS_Window_GetForeground()
    add("foreground window:  %s", fg and ('"' .. r.JS_Window_GetTitle(fg) .. '"') or "none")
end

if r.JS_Window_ArrayFind then
    for _, title in ipairs({ "Track Names Settings", "Track Names Display", "Actions" }) do
        local arr = r.new_array({}, 64)
        local n = r.JS_Window_ArrayFind(title, true, arr)
        add("")
        add('windows titled "%s": %d', title, n)
        if n > 0 then
            for i, addr in ipairs(arr.table()) do
                local hwnd = r.JS_Window_HandleFromAddress(addr)
                add("  %d: visible %s  %s", i, tostring(r.JS_Window_IsVisible(hwnd)), rect(hwnd))
                if r.my_getViewport and title == "Track Names Settings" then
                    local _, L, T, R, B = r.JS_Window_GetRect(hwnd)
                    local l, t, rr, b = r.my_getViewport(L, T, R, B, L, T, R, B, false)
                    add("     its screen: left %d top %d right %d bottom %d", l, t, rr, b)
                end
            end
        end
    end
end

-- the running copy, from its heartbeat (TK Trackname in Arrange 2.4.3 and newer)
add("")
do
    local v = r.GetExtState("TK_TRACKNAMES", "instance")
    local id, start, beat, version, path = v:match("^([^|]*)|([^|]*)|([^|]*)|([^|]*)|(.*)$")
    if not id then
        add("running copy: no heartbeat (not running, or a version older than 2.4.3)")
    else
        local now = r.time_precise()
        local age = now - (tonumber(beat) or 0)
        add("running copy: version %s, %s", version, (age >= 0 and age < 1.5) and "alive" or string.format("silent for %.0f s", age))
        add("  %s", path)
        add("  started %.0f s ago", now - (tonumber(start) or now))
    end
end

-- every registered copy of the script (an old or second copy shows up here)
local function read_file(path)
    local f = io.open(path, "r")
    if not f then return nil end
    local t = f:read("*a")
    f:close()
    return t
end
add("")
do
    local res = r.GetResourcePath()
    local kb = read_file(res .. "/reaper-kb.ini") or ""
    local n = 0
    for line in kb:gmatch("[^\r\n]+") do
        if line:find("^SCR ") and line:lower():find("trackname_in_arrange", 1, true) then
            n = n + 1
            local path = line:match('"[^"]*"%s+"?([^"]+)"?%s*$') or line
            add("registered copy %d: %s", n, path)
        end
    end
    if n == 0 then add("registered copies: none found in reaper-kb.ini") end

    -- started with REAPER?
    local startup = read_file(res .. "/Scripts/__startup.lua")
    if startup then
        local hits = 0
        for line in startup:gmatch("[^\r\n]+") do
            if line:lower():find("trackname", 1, true) then
                hits = hits + 1
                add("__startup.lua: %s", line:match("^%s*(.-)%s*$"))
            end
        end
        if hits == 0 then add("__startup.lua: does not mention Trackname") end
    else
        add("__startup.lua: none")
    end
    local sws = read_file(res .. "/S&M.ini")
    if sws then
        for line in sws:gmatch("[^\r\n]+") do
            if line:find("StartupAction", 1, true) then
                add("S&M.ini: %s", line)
                -- what that action is: a script, or a custom action and the scripts in it
                local id = line:match("=%s*_?(%S+)")
                for kl in kb:gmatch("[^\r\n]+") do
                    if id and kl:find(id, 1, true) and (kl:find("^ACT ") or kl:find("^SCR ")) then
                        add("  = %s", kl)
                        for rs in kl:gmatch("_(RS%x+)") do
                            for sl in kb:gmatch("[^\r\n]+") do
                                if sl:find("^SCR ") and sl:find(rs, 1, true) then add("    runs %s", sl:match('"[^"]*"%s+"?([^"]+)"?%s*$') or sl) end
                            end
                        end
                    end
                end
            end
        end
    end
end

-- what ReaImGui remembers about the window (position, size, collapsed)
add("")
local dir = r.GetResourcePath() .. "/ReaImGui/"
local i, found = 0, 0
while true do
    local name = r.EnumerateFiles(dir, i)
    if not name then break end
    i = i + 1
    local f = io.open(dir .. name, "r")
    if f then
        local text = f:read("*a")
        f:close()
        local block = text:match("%[Window%]%[Track Names Settings%]\r?\n(.-)\r?\n\r?\n")
            or text:match("%[Window%]%[Track Names Settings%]\r?\n(.*)$")
        if block then
            found = found + 1
            add("ReaImGui/%s:", name)
            for line in block:gmatch("[^\r\n]+") do add("  %s", line) end
        end
    end
end
if found == 0 then add("ReaImGui: no stored entry for the Settings window") end

r.ClearConsole()
r.ShowConsoleMsg(table.concat(out, "\n") .. "\n")
