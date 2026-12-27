-- The list of color presets for the arrange, shared by TK Workbench (Arrange BG) and
-- ReaDecorator. Only the data is shared: Data/TK_Arrange_Presets.json. Each tool has its own
-- copy of this file, so each works without the other. Keep the two copies the same:
--   TK Workbench/core/arrange_presets.lua  and  readecorator_arrange_presets.lua
--
-- The file: { version, toggle_a, toggle_b, seen = { ... }, presets = { { id, name,
-- apply_tracks, apply_grid, colors = { [theme color] = "#RRGGBB" } } } }
-- Things may be added to it; nothing in it may be renamed or removed.

local r = reaper
local M = {}

local SECTION = "TK_ARRANGE_COLORS" -- ExtState, not saved: "rev" and "last"
local WAIT = 0.4                    -- seconds without changes before an edit is written

M.BACKGROUND = { "col_arrangebg" }
M.TRACKS = { "col_tr1_bg", "col_tr2_bg", "selcol_tr1_bg", "selcol_tr2_bg", "col_tr1_divline", "col_tr2_divline" }
M.GRID = { "col_gridlines", "col_gridlines2", "col_gridlines3" }
M.KEYS = {}
for _, list in ipairs({ M.BACKGROUND, M.TRACKS, M.GRID }) do
    for _, key in ipairs(list) do M.KEYS[#M.KEYS + 1] = key end
end

local function factory(name, tracks, grid, c)
    local colors = {}
    for i, key in ipairs(M.KEYS) do colors[key] = "#" .. c[i] end
    return { name = name, apply_tracks = tracks, apply_grid = grid, colors = colors }
end

function M.factory_presets()
    return {
        factory("Light", true, true, { "DCDCDC", "D2D2D2", "C8C8C8", "BEBEBE", "B4B4B4", "B4B4B4", "B4B4B4", "AAAAAA", "888888", "666666" }),
        factory("Dark", true, true, { "2E2E2E", "353535", "2A2A2A", "3E3E3E", "454545", "3D3D3D", "3D3D3D", "4A4A4A", "6E6E6E", "909090" }),
        factory("Arrange only", false, false, { "3A3A3A", "353535", "2A2A2A", "3E3E3E", "454545", "3D3D3D", "3D3D3D", "4A4A4A", "6E6E6E", "909090" }),
    }
end

-- ---------------------------------------------------------------- colors

function M.native(hex)
    local a, b, c = tostring(hex or ""):match("^%s*#?(%x%x)(%x%x)(%x%x)%s*$")
    return a and r.ColorToNative(tonumber(a, 16), tonumber(b, 16), tonumber(c, 16)) or nil
end

local function hex(native)
    if not native or native < 0 then return "#000000" end
    local a, b, c = r.ColorFromNative(native & 0xFFFFFF)
    return string.format("#%02X%02X%02X", a, b, c)
end

-- What REAPER shows now
function M.current_colors()
    local colors = {}
    for _, key in ipairs(M.KEYS) do colors[key] = hex(r.GetThemeColor(key, 0)) end
    return colors
end

-- The theme colors a preset sets: { [key] = native }
function M.natives(preset)
    local out = {}
    local function take(keys)
        for _, key in ipairs(keys) do out[key] = M.native(preset.colors[key]) end
    end
    take(M.BACKGROUND)
    if preset.apply_tracks then take(M.TRACKS) end
    if preset.apply_grid then take(M.GRID) end
    return out
end

-- ---------------------------------------------------------------- the file

local json
local data, rev            -- the list as it was read, and the number it had then
local pending = {}         -- [id] = preset: edited here, not written yet
local touched = 0

function M.path() return r.GetResourcePath() .. "/Data/TK_Arrange_Presets.json" end

local function read(path)
    local file = io.open(path, "rb")
    if not file then return nil end
    local text = file:read("*a")
    file:close()
    local ok, got = pcall(json.decode, text or "")
    if ok and type(got) == "table" and type(got.presets) == "table" then return got, text end
end

local function write(content)
    local path = M.path()
    local ok, text = pcall(json.encode, content)
    if not ok then return false end
    r.RecursiveCreateDirectory(r.GetResourcePath() .. "/Data", 0)
    -- first a new file next to it, read back: a full disk never costs you the list
    local file = io.open(path .. ".tmp", "wb")
    if not file then return false end
    file:write(text)
    file:close()
    local _, back = read(path .. ".tmp")
    if back ~= text then os.remove(path .. ".tmp") return false end
    if read(path) then
        os.remove(path .. ".bak")
        os.rename(path, path .. ".bak")
    else
        os.remove(path)
    end
    if os.rename(path .. ".tmp", path) then return true end
    -- renaming does not work here: write the file itself, the tested copy stays next to it
    file = io.open(path, "wb")
    if not file then return false end
    file:write(text)
    file:close()
    return select(2, read(path)) == text
end

local function new_id(content)
    local used = {}
    for _, id in ipairs(content.seen) do used[id] = true end
    local n = math.floor(r.time_precise() * 1000) & 0xFFFFF
    while true do
        local id = string.format("p%x-%05x", os.time(), n)
        if not used[id] then return id end
        n = (n + 1) & 0xFFFFF
    end
end

local function index_of(content, id)
    for i, preset in ipairs(content.presets) do
        if preset.id == id then return i end
    end
end

local function tidy(content)
    if type(content.seen) ~= "table" then content.seen = {} end
    local list = {}
    for _, preset in ipairs(content.presets) do
        if type(preset) == "table" then
            if type(preset.colors) ~= "table" then preset.colors = {} end
            for _, key in ipairs(M.KEYS) do
                if not M.native(preset.colors[key]) then preset.colors[key] = "#000000" end
            end
            preset.apply_tracks = preset.apply_tracks ~= false
            preset.apply_grid = preset.apply_grid ~= false
            if type(preset.name) ~= "string" then preset.name = "Preset " .. (#list + 1) end
            if not preset.id then
                preset.id = new_id(content)
                content.seen[#content.seen + 1] = preset.id
            end
            list[#list + 1] = preset
        end
    end
    content.presets = list
    return content
end

local function load()
    local content = read(M.path()) or read(M.path() .. ".bak") or { version = 1, presets = {}, seen = {} }
    data = tidy(content)
    for id, preset in pairs(pending) do
        local i = index_of(data, id)
        if i then data.presets[i] = preset else pending[id] = nil end
    end
    rev = r.GetExtState(SECTION, "rev")
end

function M.init(json_library) json = json_library end

-- The list as it is now. Read again only when one of the tools changed it.
function M.get()
    if not data or rev ~= r.GetExtState(SECTION, "rev") then load() end
    return data
end

function M.revision() return r.GetExtState(SECTION, "rev") end

-- Changes the list: reads the file again, lets change(content) do its work and writes it.
-- False when it could not be written; the change then only counts in this tool.
function M.edit(change)
    load()
    change(data)
    pending = {}
    local ok = write(data)
    if ok then
        rev = tostring((tonumber(rev) or 0) + 1)
        r.SetExtState(SECTION, "rev", rev, false)
    end
    M.failed = not ok
    return ok
end

function M.find(id)
    local content = M.get()
    local i = id and index_of(content, id)
    if i then return content.presets[i], i end
end

-- A preset from the list was edited in place: written a moment later, so dragging a color
-- does not write the file on every frame
function M.touch(preset)
    pending[preset.id] = preset
    touched = r.time_precise()
end

function M.flush(now)
    if not next(pending) or not (now or r.time_precise() - touched > WAIT) then return end
    M.edit(function() end)
end

-- ---------------------------------------------------------------- the list

local function free_name(content, name, extra)
    local used = {}
    for _, preset in ipairs(content.presets) do used[preset.name] = true end
    if not used[name] then return name end
    if extra then
        name = name .. " (" .. extra .. ")"
        if not used[name] then return name end
    end
    local n = 2
    while used[name .. " " .. n] do n = n + 1 end
    return name .. " " .. n
end

local function insert(content, preset, extra)
    preset.name = free_name(content, preset.name, extra)
    preset.id = preset.id or new_id(content)
    content.presets[#content.presets + 1] = preset
    content.seen[#content.seen + 1] = preset.id
    return preset.id
end

-- A new preset with the colors REAPER shows now. Returns its id.
function M.add()
    local id
    local colors = M.current_colors()
    M.edit(function(content)
        id = insert(content, { name = "Preset " .. (#content.presets + 1), apply_tracks = true, apply_grid = true, colors = colors })
    end)
    return id
end

-- Returns the id of the preset that takes its place; nil when it is the only one
function M.delete(id)
    local neighbour
    M.edit(function(content)
        local i = index_of(content, id)
        if not i or #content.presets < 2 then return end
        table.remove(content.presets, i)
        neighbour = content.presets[math.min(i, #content.presets)].id
        if content.toggle_a == id then content.toggle_a = nil end
        if content.toggle_b == id then content.toggle_b = nil end
    end)
    return neighbour
end

function M.set_toggle(slot, id)
    return M.edit(function(content) content["toggle_" .. slot] = id end)
end

-- The preset "Switch" goes to: the other one of A and B
function M.toggle_target(active)
    local content = M.get()
    local a, b = M.find(content.toggle_a), M.find(content.toggle_b)
    if not a or not b then return nil end
    return active == a.id and b or a
end

local function signature(preset)
    local colors = type(preset.colors) == "table" and preset.colors or {}
    local parts = { tostring(preset.name), tostring(preset.apply_tracks ~= false), tostring(preset.apply_grid ~= false) }
    for _, key in ipairs(M.KEYS) do parts[#parts + 1] = tostring(colors[key] or ""):upper() end
    return table.concat(parts, "|")
end

-- Takes over presets from an older list, each of them once, even when it is edited or
-- deleted afterwards. source: shown behind a name that is taken. Returns { [index] = id }.
function M.import(list, source)
    local ids, fresh = {}, {}
    local content = M.get()
    local seen, defaults = {}, {}
    for _, word in ipairs(content.seen) do seen[word] = true end
    for _, preset in ipairs(M.factory_presets()) do defaults[signature(preset)] = true end
    local function same(preset, sig)
        for _, have in ipairs(content.presets) do
            if have.id == preset.id or signature(have) == sig then return have.id end
        end
        for _, have in ipairs(content.presets) do
            if have.name == preset.name then return have.id end
        end
    end
    for i, preset in ipairs(type(list) == "table" and list or {}) do
        if type(preset) == "table" and type(preset.colors) == "table" and M.native(preset.colors.col_arrangebg) then
            local sig = signature(preset)
            if seen[preset.id or sig] or (defaults[sig] and #content.presets > 0) then
                ids[i] = same(preset, sig)
            else
                fresh[#fresh + 1] = { index = i, preset = preset, sig = sig }
            end
        end
    end
    if #fresh == 0 then return ids end
    M.edit(function(now)
        for _, item in ipairs(fresh) do
            local copy = { id = item.preset.id, name = tostring(item.preset.name or "Preset"), colors = {},
                apply_tracks = item.preset.apply_tracks ~= false, apply_grid = item.preset.apply_grid ~= false }
            for _, key in ipairs(M.KEYS) do
                local color = item.preset.colors[key]
                copy.colors[key] = M.native(color) and color or "#000000"
            end
            now.seen[#now.seen + 1] = item.sig
            ids[item.index] = insert(now, copy, source)
        end
    end)
    return ids
end

-- Never an empty list
function M.ensure()
    if #M.get().presets > 0 then return end
    M.edit(function(content)
        for _, preset in ipairs(M.factory_presets()) do insert(content, preset) end
        content.toggle_a = content.toggle_a or content.presets[1].id
        content.toggle_b = content.toggle_b or content.presets[2].id
    end)
end

-- ---------------------------------------------------------------- who set the colors last

-- tool: "workbench", "readecorator" or "action"
function M.claim(tool, id) r.SetExtState(SECTION, "last", tool .. "|" .. (id or ""), false) end
function M.unclaim() r.SetExtState(SECTION, "last", "", false) end
-- Returns tool, preset id (each nil when there is none)
function M.owner()
    local tool, id = r.GetExtState(SECTION, "last"):match("^(.-)|(.*)$")
    return tool, id ~= "" and id or nil
end

-- ---------------------------------------------------------------- an action for one preset

local ACTION = [=[
-- @description TK Apply Arrange BG preset: %NAME%
-- @author TouristKiller
-- @version 1.1

local r = reaper

local function hex_to_native(hex)
  return r.ColorToNative(tonumber(hex:sub(2, 3), 16), tonumber(hex:sub(4, 5), 16), tonumber(hex:sub(6, 7), 16))
end

local _, _, _sec, _cmd = r.get_action_context()
local _prev_cmd = tonumber(r.GetExtState('TK_ABP', 'active_cmd')) or 0
local _prev_sec = tonumber(r.GetExtState('TK_ABP', 'active_sec')) or 0
if _prev_cmd ~= 0 and _prev_cmd ~= _cmd then
  r.SetToggleCommandState(_prev_sec, _prev_cmd, 0)
  r.RefreshToolbar2(_prev_sec, _prev_cmd)
end

r.Undo_BeginBlock()
r.PreventUIRefresh(1)
%COLORS%r.TrackList_AdjustWindows(false)
r.UpdateTimeline()
r.UpdateArrange()
%DIVIDERS%r.PreventUIRefresh(-1)
r.Undo_EndBlock('Apply Arrange BG preset: %LABEL%', -1)
r.SetExtState('TK_ARRANGE_COLORS', 'last', 'action|%ID%', false)
r.SetToggleCommandState(_sec, _cmd, 1)
r.RefreshToolbar2(_sec, _cmd)
r.SetExtState('TK_ABP', 'active_cmd', tostring(_cmd), true)
r.SetExtState('TK_ABP', 'active_sec', tostring(_sec), true)
]=]

-- Writes the action into folder and adds it to the action list. Returns the file name.
function M.make_action(preset, folder)
    local name = preset.name:gsub("[%c]", " ")
    if name == "" then name = "Preset" end
    local safe = name:gsub("[^%w%s%-_]", ""):gsub("%s+", "_")
    if safe == "" then safe = "Preset" end
    local colors, dividers = "", ""
    for _, key in ipairs(M.KEYS) do
        if M.natives(preset)[key] then
            local line = "r.SetThemeColor('" .. key .. "', hex_to_native('" .. preset.colors[key]:gsub("%s", "") .. "'), 0)\n"
            if key:find("divline", 1, true) then dividers = dividers .. line else colors = colors .. line end
        end
    end
    if dividers ~= "" then
        dividers = dividers .. "r.ThemeLayout_RefreshAll()\nr.TrackList_AdjustWindows(false)\nr.UpdateTimeline()\nr.UpdateArrange()\n"
    end
    local fill = { NAME = name, LABEL = name:gsub("['\\]", ""), COLORS = colors, DIVIDERS = dividers, ID = preset.id }
    local text = ACTION:gsub("%%(%u+)%%", fill)
    local file_name = "TK_ABP_Apply_" .. safe .. ".lua"
    local file = io.open(folder .. file_name, "w")
    if not file then return nil end
    file:write(text)
    file:close()
    r.AddRemoveReaScript(true, 0, folder .. file_name, true)
    return file_name
end

return M
