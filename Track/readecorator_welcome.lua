-- The window that opens once after the change from TK Trackname in Arrange to ReaDecorator,
-- with what is new and which action replaces which. Also in Settings, Help and report.

local r = reaper
local M = {}

M.KEY, M.ID = "welcome", "3.0.0"

M.NEW = {
    { "Grid", "only on items or selected items, measures only, and measure and beat numbers" },
    { "Color presets", "for the arrange background and grid, the same list as in TK Workbench" },
    { "Time selection", "own colors for the time selection and loop, without a second script" },
    { "Item buttons", "choose which buttons REAPER draws on media items" },
    { "Actions", "their toolbar button lights up, and an action starts ReaDecorator when it is not running" },
}

-- For somebody who never had TK Trackname in Arrange
M.PARTS = {
    { "Track names", "labels, numbers, icons, envelope names and values over the arrange" },
    { "Colors", "track colors, gradients, borders, and presets for the arrange background and grid" },
    { "Grid", "an overlay grid, everywhere or only on items, with measure numbers" },
    { "Items", "marks and names on media items, and which buttons REAPER draws on them" },
    { "Time selection", "own colors for the time selection and loop" },
    { "Actions", "search for ReaDecorator in the action list; their toolbar button lights up" },
}

-- { old script, where it is now }
M.MERGED = {
    { "TK_Item gridlines", "Grid & BG" },
    { "TK_Arrange_Background_Presets", "Grid & BG, Colors from: Preset" },
    { "TK_time selection loop color", "Time Selection" },
    { "TK_Hide Item Buttons", "Item buttons" },
    { "TK_Trackname_Debug_Settings / _Visibility", "Help and report" },
}

-- { old action, new action }; without a new action: made with a custom action
M.ACTIONS = {
    { "TK_Trackname_in_Arrange", "TK_ReaDecorator" },
    { "TK_Trackname_Settings_Toggle", "TK_ReaDecorator_Settings" },
    { "TK_Trackname_Overlay_Toggle", "TK_ReaDecorator_Overlay" },
    { "TK_Trackname_Labels_Toggle", "TK_ReaDecorator_Labels" },
    { "TK_Trackname_DarkParentToggle", "TK_ReaDecorator_Dark_Parent" },
    { "TK_Trackname_Toggle_Parent", "TK_ReaDecorator_Parent_Names" },
    { "TK_Trackname_Toggle_Child", "TK_ReaDecorator_Child_Names" },
    { "TK_Trackname_Toggle_Normal", "TK_ReaDecorator_Normal_Names" },
    { "TK_Trackname_Toggle_Parent_Child" },
    { "TK_Trackname_Toggle_Child_Normal" },
    { "TK_Trackname_Toggle_Parent_Normal" },
    { "TK_Item gridlines", "TK_ReaDecorator_Grid" },
    { "TK_time selection loop color", "TK_ReaDecorator_Time_Selection" },
    { "TK_Hide Item Buttons", "TK_ReaDecorator_Item_Buttons" },
}

-- upgraded: there were settings of TK Trackname in Arrange
function M.start(section, upgraded)
    M.section, M.upgraded = section, upgraded
    M.visible = r.GetExtState(section, M.KEY) ~= M.ID
end

function M.close()
    M.visible = false
    r.SetExtState(M.section, M.KEY, M.ID, true)
end

function M.text()
    local out = { "Old action -> new action" }
    for _, a in ipairs(M.ACTIONS) do
        out[#out + 1] = a[1] .. " -> " .. (a[2] or "a custom action with two of the Names actions")
    end
    return table.concat(out, "\n") .. "\n"
end

local function list(ctx, S, id, rows, first_w, fallback)
    if not r.ImGui_BeginTable(ctx, id, 2, r.ImGui_TableFlags_RowBg()) then return end
    r.ImGui_TableSetupColumn(ctx, "a", r.ImGui_TableColumnFlags_WidthFixed(), first_w)
    r.ImGui_TableSetupColumn(ctx, "b", r.ImGui_TableColumnFlags_WidthStretch())
    for _, row in ipairs(rows) do
        r.ImGui_TableNextRow(ctx)
        r.ImGui_TableNextColumn(ctx)
        S.text(ctx, "soft", row[1])
        r.ImGui_TableNextColumn(ctx)
        r.ImGui_PushTextWrapPos(ctx, 0)
        r.ImGui_TextWrapped(ctx, row[2] or fallback)
        r.ImGui_PopTextWrapPos(ctx)
    end
    r.ImGui_EndTable(ctx)
end

-- opts: version, x, y (middle of the arrange), flags, font. Returns true for "Open Settings"
function M.show(ctx, S, opts)
    if not M.visible then return false end
    local w, h = 640, M.upgraded and 600 or 300
    r.ImGui_SetNextWindowPos(ctx, opts.x - w / 2, opts.y - h / 2, r.ImGui_Cond_Appearing())
    r.ImGui_SetNextWindowSize(ctx, w, h, r.ImGui_Cond_Appearing())
    r.ImGui_SetNextWindowSizeConstraints(ctx, 480, 260, 2000, 2000)
    S.refresh()
    local n_col, n_var = S.push(ctx)
    r.ImGui_PushFont(ctx, opts.font)
    local settings = false
    if r.ImGui_Begin(ctx, "ReaDecorator Welcome", true, opts.flags) then
        r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowPadding(), 8, 8)
        if S.begin_area(ctx, "##welcome", 0, -S.footer_height(ctx), 14, 10) then
            S.text(ctx, "ink", "ReaDecorator " .. tostring(opts.version))
            if M.upgraded then
                S.note(ctx, "TK Trackname in Arrange is now called ReaDecorator, because it does a lot more than track names. Your settings and presets are still here.")
            else
                S.note(ctx, "ReaDecorator draws over the arrange. Everything is in Settings, and most parts are off until you turn them on.")
            end
            r.ImGui_Dummy(ctx, 0, 2)
            if S.begin_card(ctx, M.upgraded and "New" or "What it does", "wel_new") then
                list(ctx, S, "##wel_new_t", M.upgraded and M.NEW or M.PARTS, 110)
                S.end_card(ctx)
            end
            if M.upgraded then
                if S.begin_card(ctx, "Your buttons and shortcuts", "wel_actions") then
                    S.note(ctx, "The actions have new names. A toolbar button, shortcut or startup action with an old name no longer works: give it the new action. In the action list, search for ReaDecorator.")
                    r.ImGui_Dummy(ctx, 0, 2)
                    list(ctx, S, "##wel_actions_t", M.ACTIONS, 250, "a custom action with two of the Names actions")
                    S.end_card(ctx)
                end
                if S.begin_card(ctx, "These scripts are now part of ReaDecorator", "wel_merged") then
                    list(ctx, S, "##wel_merged_t", M.MERGED, 250)
                    S.note(ctx, "Their colors and presets are taken over. The new parts are off until you turn them on.")
                    S.end_card(ctx)
                end
            end
            r.ImGui_EndChild(ctx)
        end
        S.begin_footer(ctx)
        if r.ImGui_Button(ctx, "Open Settings##wel_settings") then settings = true M.close() end
        r.ImGui_SameLine(ctx)
        if M.upgraded then
            if r.ImGui_Button(ctx, "Copy action list##wel_copy") then r.ImGui_SetClipboardText(ctx, M.text()) end
            r.ImGui_SameLine(ctx)
        end
        if r.ImGui_Button(ctx, "Close##wel_close") then M.close() end
        r.ImGui_SameLine(ctx, 0, 14)
        r.ImGui_AlignTextToFramePadding(ctx)
        S.text(ctx, "soft", "Later: Settings, Help and report")
        S.end_footer(ctx)
        r.ImGui_PopStyleVar(ctx)
        r.ImGui_End(ctx)
    end
    r.ImGui_PopFont(ctx)
    S.pop(ctx, n_col, n_var)
    return settings
end

return M
