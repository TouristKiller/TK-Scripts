-- @noindex
-- Back to normal REAPER (Reset page): what TK Theme has on in REAPER outside the theme goes off
-- again, for who goes back to another theme. A theme that is no longer loaded leaves nothing
-- behind; these do: the background script and its line in __startup.lua, day and night, the dark
-- mode colours, the menu bar, where the master is and REAPER's options for the inserts and sends
-- in the track panel. What was changed in REAPER itself is left alone. Bound by TK_Theme_Settings.lua.
local Back = {}
local SECTION, LISTS = "TK Theme Settings", "TK_Theme_TCP_Lists"

function Back.bind(env) Back.E = env end

-- the options TK_Theme_Toggle_TCP_Lists.lua switched on (it notes them) and that still are
local function list_options()
    local r, out = Back.E.r, {}
    for id in r.GetExtState(LISTS, "switched_on"):gmatch("%d+") do
        id = tonumber(id)
        if r.GetToggleCommandState(id) == 1 then out[#out + 1] = id end
    end
    return out
end

-- noted by ini_set before the first dark mode colours of this window go in: the ones there were
-- ("-": none) and whether dark mode was on
function Back.note_dark(colours, on)
    local r, E = Back.E.r, Back.E
    local written, before = r.GetExtState(SECTION, "dark_written"), r.GetExtState(SECTION, "dark_before")
    if colours and E.norm(colours) == E.norm(written) then return end      -- ours already
    if before == (colours or "-") then return end                          -- the second key of the same save
    r.SetExtState(SECTION, "dark_before", colours or "-", true)
    r.SetExtState(SECTION, "dark_before_on", on or "-", true)
end

local function dark_ours()
    local r, E = Back.E.r, Back.E
    local now = E.norm(E.dark.saved)
    if not E.windows or now == "" or now == E.norm(r.GetExtState(SECTION, "dark_before")) then return false end
    return now == E.norm(r.GetExtState(SECTION, "dark_written")) or now == E.norm(E.theme_dark())
end

local function dark_back()
    local r, E = Back.E.r, Back.E
    local before, on = r.GetExtState(SECTION, "dark_before"), r.GetExtState(SECTION, "dark_before_on")
    if before ~= "" and before ~= "-" and E.is_bit(before) then      -- Bit's: what was there before those
        before, on = r.GetExtState("TK Theme Bit", "prev_darkmode"), r.GetExtState("TK Theme Bit", "prev_darkmode_on")
    end
    if not E.parse_dark(before) then before = nil end
    local ok = E.ini_set("win32_darkmode_colors", before)
    if ok and on:match("^%d+$") then ok = E.ini_set("win32_darkmode", on) end
    if ok then
        r.SetExtState(SECTION, "dark_written", "-", true)     -- what is in now isn't this window's
        r.DeleteExtState(SECTION, "dark_before", true)
        r.DeleteExtState(SECTION, "dark_before_on", true)
        E.needs_restart()
    end
    E.load_dark()
end

local PARTS = {
    { "The line in Scripts/__startup.lua that starts TK Theme's background script with REAPER",
        function() return Back.E.startup.on end, function() Back.E.set_startup(false) end },
    { "Day and night: Light and Dark by the time of day",
        function() return Back.E.Auto.on() end, function() Back.E.Auto.enable(false) end },
    { "The background script for the metronome button and the grid box",
        function() return Back.E.watching() end, function()
            -- (one from before an update doesn't know this word: the new one takes its place and stops)
            Back.E.r.SetExtState("TK_Theme_Watch", "quit", "1", false)
            if not Back.E.Auto.watcher_current() then Back.E.start_watcher() end
        end },
    { "REAPER's menu bar is hidden: shown again",
        function() return Back.E.windows and Back.E.r.TK_SetMainMenuVisible ~= nil and not Back.E.r.TK_IsMainMenuVisible() end,
        function() Back.E.r.TK_SetMainMenuVisible(true) end },
    { "Where the mixer shows the master (in the project that is open now)",
        function() return Back.E.master.changed() end, function() Back.E.master.back() end },
    { "REAPER's options for inserts and sends in the track panel",
        function() return #list_options() > 0 end, function()
            for _, id in ipairs(list_options()) do Back.E.r.Main_OnCommand(id, 0) end
            Back.E.r.DeleteExtState(LISTS, "switched_on", true)
        end },
    { "The dark mode colours of REAPER's lists and menus (after a restart)", dark_ours, dark_back },
}

-- what is on now, looked up twice a second: the page asks every frame
function Back.list(fresh)
    local now = Back.E.r.time_precise()
    if fresh or not Back.found or now - Back.at > 0.5 then
        Back.found, Back.at = {}, now
        for _, p in ipairs(PARTS) do
            if p[2]() then Back.found[#Back.found + 1] = p[1] end
        end
    end
    return Back.found
end

function Back.run()
    for _, p in ipairs(PARTS) do
        if p[2]() then p[3]() end
    end
    Back.ran = Back.E.r.time_precise()
end

function Back.draw()
    local E = Back.E
    if E.begin_card("Back to normal REAPER", "back") then
        E.hint_text("Going back to another theme? This switches off what TK Theme has on in REAPER outside the theme. Your look, colours and presets are kept for when you come back, and what you set in REAPER yourself stays.")
        local list = Back.list()
        -- (the background script needs a moment to stop)
        local busy = Back.ran and E.r.time_precise() - Back.ran < 3.5
        if busy and #list > 0 then
            E.hint_text("Switching off...")
        elseif #list == 0 then
            E.hint_text((Back.ran and "Done. " or "Nothing is on outside the theme. ") .. "Choose your theme in Options > Themes.")
        else
            for _, label in ipairs(list) do E.hint_text("-  " .. label) end
            if E.confirm_button("back_normal", "Switch off", "Click again to switch these off") then Back.run() end
        end
        E.r.ImGui_EndChild(E.ctx)
    end
    E.r.ImGui_Dummy(E.ctx, 0, 2)
end

return Back
