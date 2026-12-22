-- TK Theme: the hover texts of the transport buttons that run an action of your choice (Button
-- 1-3, and the ten whose action can be swapped). REAPER takes such a text from the theme's layout
-- (rtconfig.txt), so it is written there: your own text, else the chosen action's name, else the
-- text the theme comes with. Kept beside the chosen actions, in REAPER's ExtState (<button>_tip).
-- Every layout the settings window writes goes through Tips.fix; Tips.ensure puts the texts into
-- the theme where that didn't happen (an update, a text or an action just chosen).
-- Loaded by TK_Theme_Settings.lua (Tips.bind).

local Tips = { edit = {} }
local MAX = 120     -- characters

function Tips.bind(env) Tips.E = env end

-- one line, without what the layout's own language would read as something else
function Tips.clean(text)
    text = (text or ""):gsub("%c+", " "):gsub("{", "("):gsub("}", ")"):gsub("^%s+", ""):gsub("%s+$", "")
    local cut = utf8.len(text) and utf8.offset(text, MAX + 1)
    return cut and text:sub(1, cut - 1) or text
end

-- in the quotes the text itself doesn't use
local function quoted(text)
    for _, q in ipairs({ "'", '"', "`" }) do
        if not text:find(q, 1, true) then return q .. text .. q end
    end
    return "'" .. text:gsub("'", "\u{2019}") .. "'"
end

function Tips.own(key) return Tips.E.r.GetExtState(Tips.E.section, key .. "_tip") end

-- what the button should say, or nil for the theme's own text
function Tips.wanted(key)
    local E = Tips.E
    if E.r.GetExtState(E.section, key) == "" then return nil end
    local text = Tips.clean(Tips.own(key))
    if text == "" then text = Tips.clean(E.r.GetExtState(E.section, key .. "_name")) end
    return text ~= "" and text or nil
end

-- all texts as one, to tell whether the theme still has them; "" with none
local function signature()
    local out = {}
    for _, key in ipairs(Tips.E.keys) do
        local text = Tips.wanted(key)
        if text then out[#out + 1] = key .. "=" .. text end
    end
    return table.concat(out, "\n")
end

function Tips.any() return signature() ~= "" end

-- the layout with the hover texts in it. The theme's own text comes from the button's twin with
-- the standard action; the three free buttons have none
function Tips.fix(layout)
    return (layout:gsub("(custom trans%.custom%.tkBA_(%w+)[ \t]+'' %S+ )([^\r\n]-)( 'transB_%w+')", function(head, key, _, tail)
        local text = Tips.wanted(key)
        local own = text and quoted(text)
            or layout:match("custom trans%.custom%.tkB_" .. key .. "[ \t]+'' %S+ ([^\r\n]-) 'transB_")
            or (key:match("^free%d$") and "'Custom action " .. key:sub(-1) .. "'")
        return own and head .. own .. tail or nil
    end))
end

-- the layout and texts last seen to be right, per theme: looking inside the zip takes a moment
local function note_key(zip) return "tips_in_" .. (zip:match("([^\\/]+)%.ReaperThemeZip$") or "") end
local function note(crc, sig) return crc .. "|" .. Tips.E.Zip.crc32(sig) end

-- whether the theme may not have the texts yet
function Tips.due(zip)
    local E = Tips.E
    local root = E.Zip.root(zip)
    local crc = root and E.Zip.crc_of(zip, root .. "/rtconfig.txt")
    if not crc then return false end
    local sig, had = signature(), E.r.GetExtState(E.script, note_key(zip))
    if sig == "" and had == "" then return false end
    return had ~= note(crc, sig), root .. "/rtconfig.txt", sig, crc
end

-- the texts into the theme where they are not; true when it wrote. No reload here
function Tips.ensure(zip)
    local E = Tips.E
    zip = zip or E.parts.zip_path()
    local due, name, sig, crc = Tips.due(zip)
    if not due then return false end
    local layout = E.Zip.pending_file(zip, name)
    if not layout then
        local data, method = E.Zip.read_entry(zip, name)
        layout = data and E.unzip(data, method)
    end
    if not layout then return false end
    local new = Tips.fix(layout)
    local wrote = new ~= layout
    if wrote then
        if not E.Zip.replace(zip, { [name] = new }) then return false end
        crc = E.Zip.crc32(new)
    end
    -- (with none left it is noted once more, so the next opening has nothing to look for)
    E.r.SetExtState(E.script, note_key(zip), note(crc, sig), true)
    return wrote
end

-- a text or an action just changed: into the theme, which is loaded again
function Tips.apply()
    local E = Tips.E
    if not E.look_loaded() or not Tips.due(E.parts.zip_path()) then return end
    if E.parts.colours_unsaved() then
        E.state.msg = "The hover text shows after the next opening of this window: loading the theme now would lose your unsaved colours."
        return
    end
    E.parts.together(function()
        if Tips.ensure() then E.parts.reload() end
    end)
end

-- the texts of a preset or an undo, before anything of it is written, so one write has them
function Tips.save_lines(lines)
    for _, key in ipairs(Tips.E.keys) do
        local text = Tips.own(key)
        if text ~= "" then lines[#lines + 1] = "hover:" .. key .. "=" .. text end
    end
end

function Tips.from_saved(saved)
    local r, section = Tips.E.r, Tips.E.section
    local tips, buttons = {}, {}
    for line in saved:gmatch("[^\r\n]+") do
        local key, text = line:match("^hover:(%w+)=(.*)$")
        if key then tips[key] = text end
        key, text = line:match("^button:([%w_]+)=(.*)$")
        if key then buttons[key] = text end
    end
    for _, key in ipairs(Tips.E.keys) do
        for name, text in pairs({ [key] = buttons[key] or "", [key .. "_name"] = buttons[key .. "_name"] or "", [key .. "_tip"] = tips[key] or "" }) do
            if text == "" then r.DeleteExtState(section, name, true) else r.SetExtState(section, name, text, true) end
        end
    end
    Tips.edit = {}
end

function Tips.clear(key)
    Tips.E.r.DeleteExtState(Tips.E.section, key .. "_tip", true)
    Tips.edit[key] = nil
end

function Tips.set(key, text)
    text = Tips.clean(text)
    if text == Tips.own(key) then return end
    if text == "" then Tips.clear(key) else Tips.E.r.SetExtState(Tips.E.section, key .. "_tip", text, true) end
    Tips.apply()
end

-- the field under a button that runs your own action. Kept on Enter or a click elsewhere
function Tips.draw(key)
    local r, ctx = Tips.E.r, Tips.E.ctx
    local E = Tips.E
    r.ImGui_AlignTextToFramePadding(ctx)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), E.rgba(E.UI.soft))
    r.ImGui_Text(ctx, "Hover text")
    r.ImGui_PopStyleColor(ctx)
    r.ImGui_SameLine(ctx)
    r.ImGui_SetNextItemWidth(ctx, 270)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_FrameBg(), E.rgba(E.UI.raised))
    local changed, text = r.ImGui_InputTextWithHint(ctx, "##tip", "The action's name", Tips.edit[key] or Tips.own(key))
    r.ImGui_PopStyleColor(ctx)
    if changed then Tips.edit[key] = text end
    if r.ImGui_IsItemDeactivated(ctx) then
        local typed = Tips.edit[key]
        Tips.edit[key] = nil
        if typed then Tips.set(key, typed) end
    end
    if r.ImGui_IsItemHovered(ctx) then
        r.ImGui_SetTooltip(ctx, "What shows when you point at this button on the transport.\nEmpty: the name of the action. Enter puts it in; the theme then loads again.")
    end
end

return Tips
