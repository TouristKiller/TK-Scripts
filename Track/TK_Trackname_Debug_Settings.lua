-- @description TK_Trackname_Debug_Settings
-- @author TouristKiller
-- @version 1.0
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
    local ok, L, T, R, B = r.JS_Window_GetRect(hwnd)
    if not ok then return "no rect" end
    return string.format("left %d top %d right %d bottom %d", L, T, R, B)
end

add("")
local main = r.GetMainHwnd()
add("REAPER main window: %s", rect(main))
if r.my_getViewport then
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
