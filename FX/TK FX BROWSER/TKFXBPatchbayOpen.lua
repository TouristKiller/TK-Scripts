-- Opens a track's FX chain in the Patchbay, from another script (TK Grid):
--   local P = dofile(<this file>)   P.open(track, fx_guid)
-- The Patchbay that is on screen takes it: on its own, in TK FX BROWSER or in Mini. With none on
-- screen the one on its own is started, or TK FX BROWSER. This file being here means the Patchbay
-- beside it can do this. It is in two ReaPack packages, so it has two names with the same contents.
local r = reaper
local dir = (debug.getinfo(1, "S").source:match("^@?(.*[/\\])") or "")
-- without "..", so that the script started is the action that is already in the list
do
    local n
    repeat dir, n = dir:gsub("[^/\\]+[/\\]%.%.[/\\]", "", 1) until n == 0
end
local M = { api = 1 }

local HOSTS = {
    { id = "alone", file = "TK_Patchbay_Standalone.lua" },
    { id = "browser", file = "TK_FX_BROWSER.lua", section = "TK_FX_BROWSER" },
    { id = "mini", file = "TK_FX_BROWSER Mini.lua", section = "TK_FX_BROWSER_MINI" },
}

local function fresh(section, key)
    local t = tonumber(r.GetExtState(section, key))
    return t ~= nil and math.abs(r.time_precise() - t) < 1.5
end

-- an older version of that script beside this file does not know the question
local knows = {}
local function can(h)
    if knows[h.id] == nil then
        local f = io.open(dir .. (h.id == "mini" and "TK_FX_BROWSER.lua" or h.file), "rb")
        local s = f and f:read("a") or ""
        if f then f:close() end
        knows[h.id] = s:find("PatchbayTakeJump(", 1, true) ~= nil and r.file_exists(dir .. h.file)
    end
    return knows[h.id]
end

-- true when a Patchbay was asked. tracks: without a track it shows the tracks
function M.open(track, fx_guid, tracks)
    if not track and not tracks or track and not r.ValidatePtr(track, "MediaTrack*") then return false end
    local to, start
    for _, h in ipairs(HOSTS) do if not to and fresh("TK Patchbay", "open_" .. h.id) then to = h end end
    if not to and can(HOSTS[1]) then to, start = HOSTS[1], true end
    for i = 2, 3 do if not to and fresh(HOSTS[i].section, "heartbeat") and can(HOSTS[i]) then to = HOSTS[i] end end
    if not to and can(HOSTS[2]) then to, start = HOSTS[2], true end
    if not to then return false end
    r.SetExtState("TK Patchbay", "goto", ("%s|%s|%s|%.3f"):format(to.id, track and r.GetTrackGUID(track) or "", fx_guid or "", r.time_precise()), false)
    if start then
        local path = dir .. to.file
        if r.GetOS():find("Win") then path = path:gsub("/", "\\") end
        local cmd = r.AddRemoveReaScript(true, 0, path, true)
        if not cmd or cmd == 0 then return false end
        r.Main_OnCommand(cmd, 0)
    end
    return true
end

-- ---------------------------------------------------------------------------
-- The Patchbay as tabs in the window of TK Grid: Project | Chain | Grid.
--   local T = M.tabs { ctx = , K = Grid's colours, over = function: no title bar, close = function, leave = function: Grid's
--                      tab is left for another one }
--   T.bar(track, fx)   the tabs, in Grid's own bar        T.away()   true: another tab than Grid is up
--   T.draw()           draws that tab                     T.show("project" | "chain" | "grid", track, fx_guid)
-- nil without a Patchbay beside this file that knows it. It is loaded at the first click on a tab.
-- ---------------------------------------------------------------------------
local function read(p)
    local f = io.open(p, "rb")
    local s = f and f:read("a")
    if f then f:close() end
    return s
end

-- settings: one flat object of strings, numbers and booleans
local function encode(t)
    local keys, out = {}, {}
    for k, v in pairs(t) do
        if type(v) == "string" or type(v) == "number" or type(v) == "boolean" then keys[#keys + 1] = k end
    end
    table.sort(keys)
    for i, k in ipairs(keys) do
        local v = t[k]
        out[i] = '"' .. k .. '":' .. (type(v) == "string" and '"' .. v:gsub('[\\"]', "\\%0") .. '"' or tostring(v))
    end
    return "{" .. table.concat(out, ",") .. "}"
end
local function decode(s)
    local t, pos = {}, 1
    while true do
        local _, e, k = s:find('"([^"]+)"%s*:%s*', pos)
        if not e then return t end
        if s:sub(e + 1, e + 1) == '"' then
            local out, i = {}, e + 2
            while i <= #s do
                local c = s:sub(i, i)
                if c == '"' then break end
                if c == "\\" and s:find('^[\\"]', i + 1) then i = i + 1 c = s:sub(i, i) end
                out[#out + 1] = c
                i = i + 1
            end
            t[k], pos = table.concat(out), i + 1
        else
            local _, last, v = s:find("^([^,}]*)", e + 1)
            v = v:match("^%s*(.-)%s*$")
            if v == "true" then t[k] = true elseif v == "false" then t[k] = false else t[k] = tonumber(v) end
            pos = last + 1
        end
    end
end
local function own_setting(k) return k:find("^patchbay_") ~= nil or k:find("^routing_") ~= nil end

function M.tabs(host)
    local path, text
    for _, n in ipairs({ "TKFXBPatchbay.lua", "TKFXBPatchbay_Standalone.lua" }) do
        local s = not text and read(dir .. n)
        if s and s:find("PatchbayTabs", 1, true) then path, text = dir .. n, s end
    end
    if not text then return nil end

    local T, on, env, failed = {}, "grid", nil, nil
    local ctx, saved_at, saved = host.ctx, 0, nil
    local store = dir .. "patchbay_grid_config.json"

    -- The settings of its own. The first time: those of the Patchbay on its own
    local function settings()
        local c = { patchbay_node_width = 180, patchbay_snap_to_grid = false, patchbay_prevent_overlap = true, patchbay_show_master = true,
            routing_filter_text = "", routing_only_selected = false }
        for k, v in pairs(decode(read(store) or read(dir .. "patchbay_standalone_config.json") or "")) do
            -- older versions wrote negative numbers as text
            if own_setting(k) then c[k] = type(v) == "string" and v:find("^%-%d+$") and tonumber(v) or v end
        end
        c.routing_filter_text = ""
        return c
    end
    local function save()
        local s = encode(env.config)
        if s == saved then return end
        local f = io.open(store, "wb")
        if f then f:write(s) f:close() saved = s end
    end

    -- TK Grid works with ReaImGui 0.9: its functions have taken the place of the newer ones in `reaper`, which are
    -- kept there as __ImGui_. The Patchbay gets those, and globals of its own
    local function start()
        if env or failed then return not failed end
        local own = {}
        for k, v in pairs(reaper) do own[k] = v end
        for k, v in pairs(reaper) do
            local name = type(k) == "string" and k:match("^__(ImGui_.+)$")
            if name then own[name] = v end
        end
        local e = setmetatable({ reaper = own, ctx = ctx }, { __index = _G })
        e._G, e.config, e.SaveConfig = e, settings(), function() if env then save() end end
        e.patchbay_hide_top_filter_divider = true
        e.dofile = function(p) return assert(loadfile(p, "t", e))() end
        e.PatchbayTabs = {
            grid = function(track, guid) T.show("grid", track, guid) end,
            -- the greys as far apart as Grid has them in the colours of this theme
            tone = function(c) for _, k in ipairs({ "LINE", "BOX", "BOX2", "RING" }) do c[k] = host.K[k] or c[k] end end,
        }
        e.patchbay_bar_end_w = 28
        e.PatchbayBarEnd = function()
            local K = e.PatchbayLook()
            local dl, h = own.ImGui_GetWindowDrawList(ctx), own.ImGui_GetFrameHeight(ctx)
            local function key(id, tip)
                own.ImGui_SameLine(ctx, 0, 4)
                local hit = own.ImGui_InvisibleButton(ctx, id, 24, h)
                local x, y = own.ImGui_GetItemRectMin(ctx)
                local over = own.ImGui_IsItemHovered(ctx)
                if over then
                    own.ImGui_DrawList_AddRectFilled(dl, x, y, x + 24, y + h, K.HOV, 4)
                    own.ImGui_SetTooltip(ctx, tip)
                end
                return hit, x + 12, y + h * 0.5, over and K.TXT or K.DIM
            end
            -- a window with an arrow out of it
            local hit, x, y, col = key("##own_window", "Patchbay in a window of its own, beside this one")
            local function line(a, b, c, d) own.ImGui_DrawList_AddLine(dl, x + a, y + b, x + c, y + d, col, 1.4) end
            line(-1, -4.5, -5, -4.5) line(-5, -4.5, -5, 5) line(-5, 5, 4.5, 5) line(4.5, 5, 4.5, 1)
            line(-1, 1, 5, -5) line(1.5, -5, 5, -5) line(5, -5, 5, -1.5)
            if hit then T.window = true end
            if host.over and host.over() then
                hit, x, y, col = key("##close_dot", "Close")
                line(-4.5, -4.5, 4.5, 4.5) line(-4.5, 4.5, 4.5, -4.5)
                if hit then host.close() end
            end
        end
        local ok, err = pcall(function() assert(load(text, "@" .. path, "t", e))() end)
        if not ok then failed = tostring(err) return false end
        env, saved = e, encode(e.config)
        return true
    end

    function T.away()
        -- someone asks TK Grid for a Grid
        if on ~= "grid" and r.GetExtState("TK Grid", "goto") ~= "" then on = "grid" end
        -- the pictures of the chain stay in use, also behind the Grid (see PB.shots_alive)
        if on == "grid" and env and env.PatchbayTabs.alive then env.PatchbayTabs.alive(ctx) end
        return on ~= "grid"
    end

    function T.show(tab, track, guid)
        if track and not r.ValidatePtr2(0, track, "MediaTrack*") then track, guid = nil, nil end
        if tab == "grid" then
            on = "grid"
            if track and guid and guid ~= "" then
                r.SetExtState("TK Grid", "goto", ("%s|%s||%.3f"):format(r.GetTrackGUID(track), guid, r.time_precise()), false)
            end
            return
        end
        if on == "grid" and host.leave then host.leave() end
        on = "patchbay"
        if not start() then return end
        if tab == "chain" and track then
            r.SetExtState("TK Patchbay", "goto", ("grid|%s|%s|%.3f"):format(r.GetTrackGUID(track), guid or "", r.time_precise()), false)
            env.PatchbayTakeJump("grid")
        else
            env.PatchbayFxNodeExit()
        end
    end

    T.to = T.show -- (TK Grid calls it by this name)

    function T.bar(track, fx)
        local I = reaper
        local const = function(n) local v = I[n] return type(v) == "function" and v() or v end
        local h, dl = 24, I.ImGui_GetWindowDrawList(ctx)
        local x, y = I.ImGui_GetCursorScreenPos(ctx)
        local list, wide = { { "Project", "project", "The tracks and what goes between them" }, { "Chain", "chain", track and "The FX of this track" or "Select a track first" }, { "Grid", "grid", "The modules of this Grid" } }, 4
        for _, t in ipairs(list) do t.w = I.ImGui_CalcTextSize(ctx, t[1]) + 24 wide = wide + t.w end
        I.ImGui_DrawList_AddRectFilled(dl, x, y, x + wide, y + h, 0x0E0E0EFF, 6)
        I.ImGui_DrawList_AddRect(dl, x, y, x + wide, y + h, 0x2C2C2CFF, 6)
        local tx, go = x + 2, nil
        for _, t in ipairs(list) do
            I.ImGui_SetCursorScreenPos(ctx, tx, y)
            local hit, over, lit = I.ImGui_InvisibleButton(ctx, "tab " .. t[1], t.w, h), I.ImGui_IsItemHovered(ctx), t[2] == "grid"
            local off = t[2] == "chain" and not track
            if lit then I.ImGui_DrawList_AddRectFilled(dl, tx, y + 2, tx + t.w, y + h - 2, 0xFF8126FF, 4) end
            I.ImGui_DrawList_AddText(dl, tx + 12, y + (h - I.ImGui_GetTextLineHeight(ctx)) / 2, lit and 0x0B0B0BFF or off and 0x5A5A5AFF or over and 0xE6E6E6FF or 0x8E8E8EFF, t[1])
            if over then I.ImGui_SetTooltip(ctx, t[3]) end
            if hit and not lit and not off then go = t[2] end
            tx = tx + t.w
            I.ImGui_SameLine(ctx, 0, 0)
        end
        I.ImGui_SameLine(ctx, 0, 14)
        if go then T.show(go, track, track and fx and r.TrackFX_GetFXGUID(track, fx)) end
    end

    function T.draw()
        if not start() then
            reaper.ImGui_TextWrapped(ctx, "The Patchbay does not start here:\n" .. failed)
            if reaper.ImGui_Button(ctx, "Back to Grid") then on = "grid" end
            return
        end
        env.TRACK = r.GetSelectedTrack(0, 0)
        env.ShowRoutingPatchbay()
        local now = r.time_precise()
        if now - saved_at > 1 then saved_at = now save() end
        if T.window then
            T.window = nil
            save()
            -- the chain that is up here, or the tracks. After this frame: it can start another script
            local track, guid = env.PatchbayFxNodeResolveTrack(), nil
            if track then guid = env.PatchbayTabs.selected and env.PatchbayTabs.selected() end
            r.defer(function() if M.open(track, guid, true) then on = "grid" end end)
        end
    end
    return T
end

return M
