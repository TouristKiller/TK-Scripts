-- Shows, hides and starts the windows of TK FX BROWSER and Mini, for the actions in this folder

local r = reaper
local M = {}
local dir = debug.getinfo(1, "S").source:match("^@?(.*[/\\])") or ""

M.MAIN = { section = "TK_FX_BROWSER", file = "TK_FX_BROWSER.lua", name = "TK FX BROWSER" }
M.MINI = { section = "TK_FX_BROWSER_MINI", file = "TK_FX_BROWSER Mini.lua", name = "TK FX BROWSER Mini" }

-- "running" is kept in a file, so after a crash it still says true; the heartbeat is not
function M.running(b)
    if r.GetExtState(b.section, "running") ~= "true" then return false end
    local beat = tonumber(r.GetExtState(b.section, "heartbeat"))
    return beat ~= nil and math.abs(r.time_precise() - beat) < 2
end

function M.visible(b)
    return M.running(b) and r.GetExtState(b.section, "visibility") ~= "hidden"
end

function M.set_visible(b, on)
    r.SetExtState(b.section, "visibility", on and "visible" or "hidden", true)
end

function M.start(b)
    local path = dir .. b.file
    local cmd = r.file_exists(path) and r.AddRemoveReaScript(true, 0, path, true) or 0
    if cmd == 0 then
        r.ShowMessageBox(b.file .. " could not be started.\n\nInstall TK FX BROWSER again with ReaPack.", b.name, 0)
        return false
    end
    r.SetExtState(b.section, "running", "false", true)
    M.set_visible(b, true)
    r.Main_OnCommand(cmd, 0)
    return true
end

function M.show(b)
    if M.running(b) then M.set_visible(b, true) else M.start(b) end
end

function M.toggle(b)
    if M.running(b) then M.set_visible(b, not M.visible(b)) else M.start(b) end
end

-- One of them on the screen: both away. Otherwise both come back, or both start
function M.toggle_both()
    local all = { M.MAIN, M.MINI }
    local alive, seen = {}, false
    for _, b in ipairs(all) do
        if M.running(b) then alive[#alive + 1] = b end
        if M.visible(b) then seen = true end
    end
    if #alive == 0 then
        for _, b in ipairs(all) do if not M.start(b) then return end end
    end
    for _, b in ipairs(alive) do M.set_visible(b, not seen) end
end

-- The Screenshots window of TK FX BROWSER
function M.toggle_screenshots()
    if M.visible(M.MAIN) then
        r.SetExtState(M.MAIN.section, "toggle_screenshot_window", "1", false)
        return
    end
    r.SetExtState(M.MAIN.section, "toggle_screenshot_window", "show", false)
    M.show(M.MAIN)
end

return M
