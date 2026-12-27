-- Does a track have a note? For the note icon. Only reads, never writes or moves a note.
--   the note TK Notes, TK Workbench and TK Theme Bit share (in the track, P_EXT:TK_NOTES_SHARED)
--   what TK Notes and TK Workbench kept before that, while the track has no shared note yet
--   REAPER's own track notes (P_NOTES)
-- The format is that of TK_Notes_Store.lua (FX) / notes_store.lua (TK Workbench).

local r = reaper
local M = {}
local json

local EVERY = 1.0       -- seconds between two looks at the same track
local seen = {}         -- [track] = { at, raw, shared, has }

function M.init(json_module) json = json_module end
function M.forget() seen = {} end

local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local B64_VALUE = {}
for i = 1, #B64 do B64_VALUE[B64:byte(i)] = i - 1 end

local function decode64(text)
    text = text:gsub("[^%w+/]", "")
    local out, char = {}, string.char
    for i = 1, #text, 4 do
        local a, b, c, d = text:byte(i, i + 3)
        if not b then break end
        local n = B64_VALUE[a] << 18 | B64_VALUE[b] << 12 | (c and B64_VALUE[c] or 0) << 6 | (d and B64_VALUE[d] or 0)
        out[#out + 1] = d and char(n >> 16, n >> 8 & 255, n & 255) or c and char(n >> 16, n >> 8 & 255) or char(n >> 16)
    end
    return table.concat(out)
end

local function filled(list) return type(list) == "table" and next(list) ~= nil end
local function written(text) return type(text) == "string" and text:find("%S") ~= nil end

-- Without the hidden codes for bold and text size
local function plain(text) return (text:gsub("{s=%d+}", ""):gsub("{/s}", ""):gsub("%*%*", "")) end

-- Text, an image or a drawing in one of the blocks; second: the first text there is
local function read_blocks(raw)
    if raw == "" then return false end
    local first = raw:sub(1, 1)
    if first ~= "{" and first ~= "[" then raw = decode64(raw) end
    local ok, doc = pcall(json.decode, raw)
    if not ok or type(doc) ~= "table" then return false end
    local has = false
    for _, block in ipairs(type(doc.blocks) == "table" and doc.blocks or doc) do
        if type(block) == "table" then
            local bag = type(block.app) == "table" and type(block.app.tk) == "table" and block.app.tk or {}
            if written(block.body) then return true, plain(block.body) end
            has = has or filled(block.images) or filled(block.strokes) or filled(bag.strokes)
        end
    end
    return has
end

local function field(track, key)
    local ok, value = r.GetSetMediaTrackInfo_String(track, key, "", false)
    return ok and value or ""
end
local function project_value(section, key)
    local _, value = r.GetProjExtState(0, section, key)
    return value or ""
end

local function old_note(track)
    local guid = r.GetTrackGUID(track)
    local text = project_value("TK_NOTES", guid)
    if written(text) then return true, plain(text) end
    -- tabs: enabled|active|name:text|name:text
    local nr = 0
    for part in project_value("TK_NOTES", guid .. "::tabs_data"):gmatch("[^|]+") do
        nr = nr + 1
        text = nr > 2 and part:match(":(.*)$")
        if written(text) then return true, plain(text) end
    end
    local raw = field(track, "P_EXT:TK_WB_NOTE")
    if raw == "" then raw = project_value("TK_WORKBENCH_NOTES", guid .. "::blocks") end
    local has
    has, text = read_blocks(raw)
    return has or project_value("TK_NOTES", guid .. "::images") ~= "", text
end

local MAX_LINES = 20
local NONE = {}
local function split(text)
    if not text then return NONE end
    local lines = {}
    for line in text:gmatch("[^\r\n]+") do
        if line:find("%S") then
            lines[#lines + 1] = line:gsub("\t", "  "):gsub("%s+$", "")
            if #lines == MAX_LINES then break end
        end
    end
    return lines
end

local function look(track)
    local now = r.time_precise()
    local known = seen[track]
    if known and now - known.at < EVERY and now >= known.at then return known end
    known = known or {}
    seen[track] = known
    known.at = now
    local raw = field(track, "P_EXT:TK_NOTES_SHARED")
    if known.raw ~= raw then                    -- decoded only when it changed
        known.raw = raw
        known.shared, known.shared_text = read_blocks(raw)
    end
    local has, text = known.shared, known.shared_text
    if not has and raw == "" then has, text = old_note(track) end
    if not text then
        local own = field(track, "P_NOTES")
        if written(own) then has, text = true, own end
    end
    if not known.lines or known.text ~= text then known.text, known.lines = text, split(text) end
    known.has = has
    return known
end

function M.has(track) return look(track).has end
-- The lines with text on them (not the empty ones), the first MAX_LINES
function M.lines(track) return look(track).lines end

-- The start of a text of at most this many characters
function M.shorten(text, most)
    local length = utf8.len(text)
    if not length then return #text <= most and text or text:sub(1, most) .. "..." end
    if length <= most then return text end
    return text:sub(1, utf8.offset(text, most + 1) - 1):gsub("%s+$", "") .. "..."
end

-- A sheet with a folded corner and lines of text, size = its height
function M.width(size) return math.floor(size * 0.8 + 0.5) end
function M.draw(draw_list, x, y, size, color, opacity)
    local w = M.width(size)
    local fold = size * 0.3
    local alpha = math.floor(math.max(0, math.min(1, opacity)) * 255 + 0.5)
    if alpha == 0 then return end
    local paper = (color & 0xFFFFFF00) | alpha
    local ink = 0x00000000 | (alpha * 3 // 5)
    r.ImGui_DrawList_AddRectFilled(draw_list, x, y, x + w - fold, y + size, paper)
    r.ImGui_DrawList_AddRectFilled(draw_list, x + w - fold, y + fold, x + w, y + size, paper)
    r.ImGui_DrawList_AddTriangleFilled(draw_list, x + w - fold, y, x + w, y + fold, x + w - fold, y + fold, paper)
    r.ImGui_DrawList_AddTriangleFilled(draw_list, x + w - fold, y, x + w, y + fold, x + w - fold, y + fold, ink)
    local thick = math.max(1, size * 0.07)
    for i = 0, 2 do
        local line_y = y + size * (0.45 + i * 0.18)
        r.ImGui_DrawList_AddLine(draw_list, x + w * 0.2, line_y, x + w * (i == 2 and 0.55 or 0.8), line_y, ink, thick)
    end
end

return M
