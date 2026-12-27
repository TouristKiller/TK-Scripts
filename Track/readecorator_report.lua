-- Help and report: a text with everything needed to find out what goes wrong, and the
-- measurements shown over the arrange. It only reads; nothing is changed and nothing is sent.
-- Replaces the scripts TK_Trackname_Debug_Settings and TK_Trackname_Debug_Visibility.

local r = reaper
local M = {}

local function read_file(path)
    local f = io.open(path, "r")
    if not f then return nil end
    local text = f:read("*a")
    f:close()
    return text
end

-- The report is meant for a public forum: the folders of this computer, which often hold
-- somebody's name, become [REAPER] and [HOME].
function M.clean(text)
    local swaps = { { r.GetResourcePath(), "[REAPER]" } }
    for _, name in ipairs({ "USERPROFILE", "HOME" }) do
        local home = os.getenv(name)
        if home and #home > 3 then swaps[#swaps + 1] = { home, "[HOME]" } end
    end
    for _, swap in ipairs(swaps) do
        local find = swap[1]:gsub("\\", "/"):lower()
        if find ~= "" then
            local low = text:gsub("\\", "/"):lower()
            local out, at = {}, 1
            while true do
                local s, e = low:find(find, at, true)
                if not s then break end
                out[#out + 1] = text:sub(at, s - 1)
                out[#out + 1] = swap[2]
                at = e + 1
            end
            out[#out + 1] = text:sub(at)
            text = table.concat(out)
        end
    end
    return text
end

local function rect(hwnd)
    if not r.JS_Window_GetRect then return "(js_ReaScriptAPI missing)" end
    local ok, left, top, right, bottom = r.JS_Window_GetRect(hwnd)
    if not ok then return "no rect" end
    return string.format("left %d top %d right %d bottom %d", left, top, right, bottom)
end

local function screen_of(hwnd)
    if not (r.my_getViewport and r.JS_Window_GetRect) then return "unknown" end
    local ok, a, b, c, d = r.JS_Window_GetRect(hwnd)
    if not ok then return "unknown" end
    local left, top, right, bottom = r.my_getViewport(a, b, c, d, a, b, c, d, false)
    return string.format("left %d top %d right %d bottom %d", left, top, right, bottom)
end

-- opts: section (settings), guard_section (heartbeat), version, measures (list of lines),
-- settings and defaults (tables; only what differs is listed). All but the sections optional.
function M.build(opts)
    local out = {}
    local function add(...) out[#out + 1] = string.format(...) end
    local function ext(section, key)
        local value = r.GetExtState(section, key)
        return value == "" and "(empty)" or value
    end

    add("ReaDecorator report")
    add("ReaDecorator %s", opts.version or "(not running)")
    add("REAPER %s  OS %s", r.GetAppVersion(), r.GetOS())
    add("ReaImGui %s  js_ReaScriptAPI %s  SWS %s",
        r.ImGui_GetVersion and tostring(select(3, r.ImGui_GetVersion())) or "MISSING",
        r.JS_ReaScriptAPI_Version and tostring(r.JS_ReaScriptAPI_Version()) or "MISSING",
        r.CF_GetSWSVersion and tostring(r.CF_GetSWSVersion()) or "MISSING")
    add("tracks %d  items %d", r.CountTracks(0), r.CountMediaItems(0))

    add("")
    add("[state]")
    for _, key in ipairs({ "settings_visible", "overlay_visible", "labels_hidden_v2" }) do
        add("%s = %s", key, ext(opts.section, key))
    end
    add("saved window size = %s x %s", ext("TK_TRACKNAMES_SETTINGS_UI", "win_w"), ext("TK_TRACKNAMES_SETTINGS_UI", "win_h"))
    local id, start, beat, version, path = r.GetExtState(opts.guard_section, "instance"):match("^([^|]*)|([^|]*)|([^|]*)|([^|]*)|(.*)$")
    if id then
        local now = r.time_precise()
        local age = now - (tonumber(beat) or 0)
        add("running copy: version %s, %s, started %.0f s ago", version,
            age >= 0 and age < 1.5 and "alive" or string.format("silent for %.0f s", age), now - (tonumber(start) or now))
        add("  %s", path)
    else
        add("running copy: none")
    end

    if opts.measures then
        add("")
        add("[measurements]")
        for _, line in ipairs(opts.measures) do add("%s", line) end
    end

    add("")
    add("[windows]")
    local main = r.GetMainHwnd()
    add("REAPER: %s", rect(main))
    add("  its screen: %s", screen_of(main))
    if r.JS_Window_ArrayFind then
        for _, title in ipairs({ "Track Names Settings", "Track Names Display" }) do
            local list = r.new_array({}, 64)
            local n = r.JS_Window_ArrayFind(title, true, list)
            add('"%s": %d', title, n)
            if n > 0 then
                for i, address in ipairs(list.table()) do
                    local hwnd = r.JS_Window_HandleFromAddress(address)
                    add("  %d: visible %s  %s", i, tostring(r.JS_Window_IsVisible(hwnd)), rect(hwnd))
                    add("     its screen: %s", screen_of(hwnd))
                end
            end
        end
    end

    -- every registered copy of the script, and what REAPER and SWS start by themselves
    add("")
    add("[scripts]")
    local res = r.GetResourcePath()
    local kb = read_file(res .. "/reaper-kb.ini") or ""
    local function script_path(line) return line:match('"[^"]*"%s+"?([^"]+)"?%s*$') or line end
    local function ours(line)
        line = line:lower()
        return line:find("readecorator", 1, true) or line:find("trackname", 1, true)
    end
    local copies = 0
    for line in kb:gmatch("[^\r\n]+") do
        if line:find("^SCR ") and (line:lower():find("trackname_in_arrange", 1, true) or line:lower():find("tk_readecorator.lua", 1, true)) then
            copies = copies + 1
            add("registered copy %d: %s", copies, script_path(line))
        end
    end
    if copies == 0 then add("registered copies: none") end
    local startup = read_file(res .. "/Scripts/__startup.lua")
    local hits = 0
    for line in (startup or ""):gmatch("[^\r\n]+") do
        if ours(line) then
            hits = hits + 1
            add("__startup.lua: %s", line:match("^%s*(.-)%s*$"))
        end
    end
    if hits == 0 then add("__startup.lua: %s", startup and "does not mention ReaDecorator" or "none") end
    for line in (read_file(res .. "/S&M.ini") or ""):gmatch("[^\r\n]+") do
        if line:find("StartupAction", 1, true) then
            add("S&M.ini: %s", line)
            local action = line:match("=%s*_?(%S+)")
            for known in kb:gmatch("[^\r\n]+") do
                if action and known:find(action, 1, true) and (known:find("^ACT ") or known:find("^SCR ")) then
                    -- only the scripts in it: a custom action can hold anything
                    if known:find("^SCR ") then add("  runs %s", script_path(known)) end
                    for script in known:gmatch("_(RS%x+)") do
                        for other in kb:gmatch("[^\r\n]+") do
                            if other:find("^SCR ") and other:find(script, 1, true) then add("  runs %s", script_path(other)) end
                        end
                    end
                end
            end
        end
    end

    -- what ReaImGui remembers about the Settings window
    add("")
    add("[ReaImGui]")
    local dir, i, found = res .. "/ReaImGui/", 0, 0
    while true do
        local name = r.EnumerateFiles(dir, i)
        if not name then break end
        i = i + 1
        local text = (read_file(dir .. name) or ""):gsub("\r\n", "\n") .. "\n\n"
        local block = text:match("%[Window%]%[Track Names Settings%]\n(.-)\n\n")
        if block then
            found = found + 1
            add("%s:", name)
            for line in block:gmatch("[^\n]+") do add("  %s", line) end
        end
    end
    if found == 0 then add("no stored entry for the Settings window") end

    if opts.settings and opts.defaults then
        add("")
        add("[settings that differ from the defaults]")
        local keys = {}
        for key in pairs(opts.settings) do keys[#keys + 1] = tostring(key) end
        table.sort(keys)
        for _, key in ipairs(keys) do
            local value, default = opts.settings[key], opts.defaults[key]
            local kind = type(value)
            -- typed text (filters, folders) stays out of the report
            if value ~= default and (kind == "number" or kind == "boolean") then
                add("%s = %s", key, tostring(value))
            end
        end
    end
    return M.clean(table.concat(out, "\n") .. "\n")
end

-- m: scale, screen_scale, view_height, overlay_height, tracks, first, last, last_y, last_h
function M.measure_lines(m)
    local bottom = m.view_height / m.screen_scale
    return {
        string.format("display scale %.3f  used %.3f", m.scale, m.screen_scale),
        string.format("arrange height %.1f  after scaling %.1f", m.view_height, bottom),
        string.format("overlay height %.1f  ratio %.3f", m.overlay_height, bottom ~= 0 and m.overlay_height / bottom or 0),
        string.format("tracks %d  in view %d to %d", m.tracks, m.first + 1, m.last + 1),
        string.format("last track: top %.1f  height %.1f", m.last_y, m.last_h),
    }
end

-- Over the arrange: the numbers, a red line where the arrange ends by its measured height and
-- a green one where the overlay ends. They should be at the same height.
function M.draw(draw_list, x, y, width, m)
    local lines = M.measure_lines(m)
    local bottom, overlay = y + m.view_height / m.screen_scale, y + m.overlay_height
    r.ImGui_DrawList_AddRectFilled(draw_list, x + 8, y + 8, x + 368, y + 28 + #lines * 18, 0x000000CC, 6)
    for i, text in ipairs(lines) do
        r.ImGui_DrawList_AddText(draw_list, x + 18, y + 18 + (i - 1) * 18, 0xFFFFFFFF, text)
    end
    r.ImGui_DrawList_AddLine(draw_list, x, bottom - 1, x + width, bottom - 1, 0xFF3030FF, 2)
    r.ImGui_DrawList_AddText(draw_list, x + 12, bottom - 18, 0xFF3030FF, "end of the arrange")
    r.ImGui_DrawList_AddLine(draw_list, x, overlay - 4, x + width, overlay - 4, 0x30FF30FF, 2)
    r.ImGui_DrawList_AddText(draw_list, x + 212, overlay - 21, 0x30FF30FF, "end of the overlay")
end

return M
