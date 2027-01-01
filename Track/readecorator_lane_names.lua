-- ReaDecorator: the names of fixed item lanes, written in the arrange (not an action, loaded by
-- TK_ReaDecorator.lua). The names are REAPER's own: "Track lanes: Rename lane under mouse".
local r = reaper
local M = {}

local MIN_SIZE, MARGIN = 8, 20

-- A new lane is called after its number and a comping lane C1, C2...
function M.is_own_name(name)
    return name ~= "" and not name:match("^%s*[Cc]?%d*%s*$")
end

local function lane_name(track, lane, only_named)
    local ok, name = r.GetSetMediaTrackInfo_String(track, "P_LANENAME:" .. lane, "", false)
    if not ok or not name or not name:match("%S") then return nil end
    if only_named and not M.is_own_name(name) then return nil end
    return name
end

-- What to write on this track: calls write(name, top, height), in pixels from the top of the track.
-- All lanes are equally high. With one lane shown, the lanes that play lie over each other.
function M.each(track, height, only_named, visible, write)
    if r.GetMediaTrackInfo_Value(track, "I_FREEMODE") ~= 2 then return end
    local count = math.floor(r.GetMediaTrackInfo_Value(track, "I_NUMFIXEDLANES"))
    if count < 1 then return end
    if r.GetMediaTrackInfo_Value(track, "C_LANESCOLLAPSED") ~= 0 then
        local names = {}
        for lane = 0, count - 1 do
            if r.GetMediaTrackInfo_Value(track, "C_LANEPLAYS:" .. lane) > 0 then
                names[#names + 1] = lane_name(track, lane, only_named)
            end
        end
        if #names > 0 then write(table.concat(names, " + "), 0, height) end
        return
    end
    local step = height / count
    for lane = 0, count - 1 do
        if visible(lane * step, step) then
            local name = lane_name(track, lane, only_named)
            if name then write(name, lane * step, step) end
        end
    end
end

-- v: ctx, draw_list, font, track, y and height of the track, left, right, top and bottom of what
-- can be seen, color, background (or nil)
function M.draw(settings, v)
    local base = settings.text_size
    local wanted = settings.lane_names_size
    local function text_place(top, height)
        local size = math.min(wanted, math.floor(height) - 2)
        return v.y + top + (height - size) / 2, size
    end
    M.each(v.track, v.height, settings.lane_names_only_named, function(top, height)
        local y, size = text_place(top, height)
        return size >= MIN_SIZE and y >= v.top and y < v.bottom
    end, function(name, top, height)
        local y, size = text_place(top, height)
        if size < MIN_SIZE or y < v.top or y >= v.bottom then return end
        local width = r.ImGui_CalcTextSize(v.ctx, name) * size / base
        local x
        if settings.lane_names_position == 1 then x = v.left + MARGIN
        elseif settings.lane_names_position == 2 then x = (v.left + v.right - width) / 2
        else x = v.right - MARGIN - width end
        x = math.max(x, v.left + 2)
        if v.background then
            local pad = math.max(0, math.min(settings.label_height_padding, (height - size) / 2 - 1))
            r.ImGui_DrawList_AddRectFilled(v.draw_list, x - 6, math.max(y - pad, v.top), x + width + 6, y + size + pad, v.background, 4.0)
        end
        r.ImGui_DrawList_AddTextEx(v.draw_list, v.font, size, x, y, v.color, name)
    end)
end

return M
