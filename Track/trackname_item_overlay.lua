-- @noindex
-- Item overlay of TK_Trackname_in_Arrange: marks selected items, or every item
-- that passes a set of filters, on the same overlay window as the track names.
--
-- How it stays cheap (the way of reading items is an idea of Oliver, OLSHALOM, who
-- does it like this in his extension version of this script):
--  * off, or "selected items" with nothing selected: nothing is done at all
--  * of a track only a list is made: which items, where, how long. That is made
--    again after a change of the project, not every few seconds, and takes at most
--    SCAN_BUDGET seconds per frame; tracks without a list go first
--  * a binary search in that list finds the items in view. Only those are looked up
--    (filters, color, takes, name, buttons), at most LOOK_BUDGET seconds per frame.
--    What was found stays with the item, so it is drawn while it is looked up again
--  * items in view are read again (place, size, selection) every frame while REAPER
--    says they are edited with the mouse (its change counter does not count that),
--    ten times a second just after a change, and less often when nothing happens
--  * with a lot of items in view those reads are spread over several frames, and
--    marks thinner than a pixel are drawn as one
--
-- An item pointer is never used unless the track still returns that same pointer
-- at that index, so a deleted item is never touched.

local r = reaper
local IO = {}

local SCAN_BUDGET = 0.002      -- seconds per frame for making lists of items
local LOOK_BUDGET = 0.002      -- and for looking up items in view
local AGAIN_SHARE = 0.5        -- of both, for what is on screen already and is only done again
local LOOK_AGAIN = 3.0         -- some script edits make no undo point: look the items in view up again anyway
local DRAG_RESCAN = 0.2        -- new lists while items are edited with the mouse, for items dragged into view
local READ_EVERY = 0.1         -- items in view are read again this often just after a change,
local READ_IDLE = 1.0          -- and at least this often when nothing happens
local READ_IDLE_FULL = 60      -- up to this many items in view it stays at READ_EVERY
local WATCH = 0.5              -- "just after" in seconds: REAPER draws a moment after a change
local FRESH = 0.1              -- an item that comes into view is read every frame this long: it can still
                               -- have the place of its last time in view
local LIVE_MAX = 300           -- items read again in one frame; more are spread over frames
local MIN_NAME_W = 18          -- narrower items get no name
local LABEL_H = 16             -- height REAPER's own label needs inside an item
-- REAPER puts the first lane of items 4 px below the top of the track, and about
-- 15 px below it when the labels are drawn above the items (the label font decides)
local ABOVE_MIN, ABOVE_MAX = 9, 30
-- every lane keeps that room above its items: 15 px, in fixed lanes 16 (measured in
-- 7.86). Per I_FREEMODE; the last value measured is used where it cannot be measured
local seen_room = { [0] = 15, [1] = 16, [2] = 16 }
-- REAPER's item buttons (lock, mute, FX ...) sit at the start of its label, one per
-- 15 px (the button images are 14 px in every theme looked at); measured in REAPER 7.86
local BUTTON_W = 15
-- the first button starts 12 px into the item with the label above it, 13 px inside it
-- (measured again 2026-12-05 in Default 7 and TK Theme Dark); REAPER's name follows
-- 2 px after the last button, so a background from here leaves a 2 px gap
local BUTTONS_AT_ABOVE, BUTTONS_AT_INSIDE = 12, 13

-- default settings, added to default_settings of the main script
IO.defaults = {
    item_overlay_enabled         = false,
    item_overlay_mode            = 1,      -- 1=Selected items, 2=Filter
    item_overlay_color_mode      = 1,      -- 1=Fixed color, 2=Item color
    item_overlay_color           = 0xFF0000FF,
    item_overlay_alpha           = 0.3,
    item_overlay_border          = false,
    item_overlay_border_mode     = 1,      -- 1=Same as mark, 2=Fixed color, 3=Item color
    item_overlay_border_color    = 0xFFFFFFFF,
    item_overlay_border_alpha    = 1.0,
    item_overlay_border_width    = 1,
    item_overlay_border_around   = 1,      -- 1=Item, 2=Item and the label REAPER draws above it
    item_overlay_names           = true,
    item_overlay_text_size       = 12,
    item_overlay_text_color      = 0xFFFFFFFF,
    item_overlay_text_opacity    = 1.0,
    item_overlay_text_mode       = 2,      -- with a name background: 1=Fixed color, 2=Automatic (black or white)
    item_overlay_text_source     = 1,      -- 1=Fixed color (item_overlay_text_color), 2=Item color
    item_overlay_text_item_tint  = 0.5,    -- of the item color for the name: below 0 darker, above 0 lighter
    item_overlay_name_bg         = false,
    item_overlay_name_bg_mode    = 1,      -- 1=Track color, 2=Item color, 3=Fixed color
    item_overlay_name_bg_color   = 0x303030FF,
    item_overlay_name_bg_tint    = -0.3,   -- of the track color: below 0 darker, above 0 lighter
    item_overlay_name_bg_item_tint = 0.0,  -- of the item color: 0 = the same as the item
    item_overlay_name_bg_sel     = 0.16,   -- item color: what the theme adds to selected items (TK Theme 0.16, Default 7 0.33)
    item_overlay_name_bg_alpha   = 1.0,
    item_overlay_name_bg_width   = 1,      -- 1=Whole item, 2=Name only
    item_overlay_name_bg_buttons = true,   -- leave REAPER's item buttons visible
    item_filter_match            = 1,      -- 1=All filters, 2=Any filter
    item_filter_reverse          = false,
    item_filter_duration         = false,
    item_filter_duration_min     = 0.0,
    item_filter_duration_max     = 0.0,    -- 0 = no maximum
    item_filter_name             = false,
    item_filter_name_text        = "",
    item_filter_name_case        = false,
    item_filter_track            = false,
    item_filter_track_text       = "",
    item_filter_track_case       = false,
    item_filter_status           = false,
    item_filter_muted            = false,
    item_filter_solo             = false,
    item_filter_midi             = false,
    item_filter_midi_notes_min   = 0,
    item_filter_midi_notes_max   = 0,      -- 0 = no maximum
    item_filter_midi_vel_min     = 0,
    item_filter_midi_vel_max     = 127,
    item_filter_audio            = false,
    item_filter_audio_rate_min   = 0,      -- 0 = any
    item_filter_audio_rate_max   = 0,
    item_filter_audio_bits_min   = 0,
    item_filter_audio_bits_max   = 0,
    item_filter_audio_chan_min   = 0,
    item_filter_audio_chan_max   = 0,
    item_filter_audio_fade_in    = false,
    item_filter_audio_fade_out   = false,
    item_filter_audio_vol_min    = -150.0, -- -150 = any
    item_filter_audio_vol_max    = 24.0,   -- 24 = any
}

-- settings that decide which items match and what is kept of them: a change means looking again
local MATCH_KEYS = { "item_overlay_mode", "item_overlay_names", "item_overlay_color_mode",
    "item_overlay_border_mode", "item_overlay_name_bg", "item_overlay_name_bg_mode",
    "item_overlay_name_bg_buttons", "item_overlay_text_source" }
for k in pairs(IO.defaults) do
    if k:match("^item_filter_") then MATCH_KEYS[#MATCH_KEYS + 1] = k end
end

local lists = {}          -- [track] = its items in track order, and what is known of those in view
local list_gen = 0        -- goes up when the lists have to be made again
local look_gen = 0        -- goes up when the items in view have to be looked up again
local read_gen = 0        -- goes up when all items in view have to be read again
local frame_no = 0
local last_count = nil    -- project state change count of this generation
local last_match = {}     -- values of MATCH_KEYS of this generation
local last_labels = nil   -- REAPER's item label setting of this generation
local last_strip = nil    -- whether this generation has a name background
local last_icons = nil    -- REAPER's item button setting of this generation
local last_look = 0
local last_lists = 0
local last_project = nil
local last_sel_n, last_sel_a, last_sel_b = 0, nil, nil
local was_editing = false
local held_moving = false -- items moved while a mouse button was held and REAPER did not call it an edit
local in_view, in_view_last = 0, 0       -- marks: items in view that match
local in_reach, in_reach_last = 0, 0     -- items in view that are read
local total_last, total = 0, 0           -- items on the tracks on screen
local midi_cache = {}     -- [take hash] = { notes, lowest, highest velocity }
local midi_cache_n = 0
local F = nil             -- what draw_track needs this frame; nil = draw nothing

IO.stats = { scanned = 0, looked = 0, read = 0, drawn = 0, in_view = 0 }   -- for the dev tests

-- ---------------------------------------------------------------- filters

local function contains(text, part, case)
    if case then return text:find(part, 1, true) ~= nil end
    return text:lower():find(part:lower(), 1, true) ~= nil
end

local function in_range(v, lo, hi)
    if lo > 0 and v < lo then return false end
    if hi > 0 and v > hi then return false end
    return true
end

local function midi_velocities(take, notes)
    local ok, hash = r.MIDI_GetHash(take, true, "")
    local e = ok and hash ~= "" and midi_cache[hash] or nil
    if e then return e.lo, e.hi end
    local lo, hi = 127, 0
    for i = 0, notes - 1 do
        local rv, _, _, _, _, _, _, vel = r.MIDI_GetNote(take, i)
        if rv then
            if vel < lo then lo = vel end
            if vel > hi then hi = vel end
        end
    end
    if ok and hash ~= "" then
        if midi_cache_n > 4000 then midi_cache, midi_cache_n = {}, 0 end
        midi_cache[hash] = { lo = lo, hi = hi }
        midi_cache_n = midi_cache_n + 1
    end
    return lo, hi
end

-- Each filter: on(S) = switched on and set to something; test(S, item, ...) = item passes
local FILTERS = {
    {
        on = function(S) return S.item_filter_duration end,
        test = function(S, item)
            local len = r.GetMediaItemInfo_Value(item, "D_LENGTH")
            return len >= S.item_filter_duration_min
                and (S.item_filter_duration_max <= 0 or len <= S.item_filter_duration_max)
        end,
    },
    {
        on = function(S) return S.item_filter_name and S.item_filter_name_text ~= "" end,
        test = function(S, item, take)
            local name = take and r.GetTakeName(take) or ""
            return contains(name, S.item_filter_name_text, S.item_filter_name_case)
        end,
    },
    {
        on = function(S) return S.item_filter_track and S.item_filter_track_text ~= "" end,
        test = function(S, _, _, track_name)
            return contains(track_name, S.item_filter_track_text, S.item_filter_track_case)
        end,
    },
    {
        on = function(S) return S.item_filter_status and (S.item_filter_muted or S.item_filter_solo) end,
        test = function(S, item)
            if S.item_filter_muted and r.GetMediaItemInfo_Value(item, "B_MUTE") == 1 then return true end
            -- C_MUTE_SOLO: -1 = soloed (overrides the item's own mute)
            return S.item_filter_solo and r.GetMediaItemInfo_Value(item, "C_MUTE_SOLO") == -1
        end,
    },
    {
        on = function(S) return S.item_filter_midi end,
        test = function(S, _, take)
            if not take or not r.TakeIsMIDI(take) then return false end
            local _, notes = r.MIDI_CountEvts(take)
            notes = notes or 0
            if not in_range(notes, S.item_filter_midi_notes_min, S.item_filter_midi_notes_max) then return false end
            if S.item_filter_midi_vel_min <= 0 and S.item_filter_midi_vel_max >= 127 then return true end
            if notes == 0 then return false end
            local lo, hi = midi_velocities(take, notes)
            return lo >= S.item_filter_midi_vel_min and hi <= S.item_filter_midi_vel_max
        end,
    },
    {
        on = function(S) return S.item_filter_audio end,
        test = function(S, item, take)
            if not take or r.TakeIsMIDI(take) then return false end
            local source = r.GetMediaItemTake_Source(take)
            if not source then return false end
            if not in_range(r.GetMediaSourceSampleRate(source), S.item_filter_audio_rate_min, S.item_filter_audio_rate_max) then return false end
            if not in_range(r.GetMediaSourceNumChannels(source), S.item_filter_audio_chan_min, S.item_filter_audio_chan_max) then return false end
            -- the bit depth is only known with the SWS extension, and 0 when the format has none
            if (S.item_filter_audio_bits_min > 0 or S.item_filter_audio_bits_max > 0) and r.CF_GetMediaSourceBitDepth then
                local bits = r.CF_GetMediaSourceBitDepth(source) or 0
                if bits <= 0 or not in_range(bits, S.item_filter_audio_bits_min, S.item_filter_audio_bits_max) then return false end
            end
            if S.item_filter_audio_fade_in and math.max(r.GetMediaItemInfo_Value(item, "D_FADEINLEN"),
                r.GetMediaItemInfo_Value(item, "D_FADEINLEN_AUTO")) <= 0 then return false end
            if S.item_filter_audio_fade_out and math.max(r.GetMediaItemInfo_Value(item, "D_FADEOUTLEN"),
                r.GetMediaItemInfo_Value(item, "D_FADEOUTLEN_AUTO")) <= 0 then return false end
            local lo, hi = S.item_filter_audio_vol_min, S.item_filter_audio_vol_max
            if lo > -150 or hi < 24 then
                local vol = math.abs(r.GetMediaItemInfo_Value(item, "D_VOL"))
                local db = vol > 0 and 20 * math.log(vol, 10) or -150
                if (lo > -150 and db < lo) or (hi < 24 and db > hi) then return false end
            end
            return true
        end,
    },
}

local function item_matches(S, item, take, track_name)
    local active, passed = 0, 0
    for i = 1, #FILTERS do
        local f = FILTERS[i]
        if f.on(S) then
            active = active + 1
            if f.test(S, item, take, track_name) then
                passed = passed + 1
            elseif S.item_filter_match == 1 then
                return S.item_filter_reverse
            end
        end
    end
    -- no filter set: every item, or none when reversed
    local ok = active == 0 or passed > 0
    return ok ~= S.item_filter_reverse
end

-- ---------------------------------------------------------------- lists per track

-- Whether the track still has this item at this place (idx from 0). An item that
-- is gone is not drawn, and the list is made again
local function still_there(L, e, idx)
    if r.GetTrackMediaItem(L.track, idx) == e.item then
        e.gone = nil
        return true
    end
    e.gone, L.stale = true, true
    return false
end

-- Reads what can change without the project change counter moving
local function read_entry(e)
    local item = e.item
    IO.stats.read = IO.stats.read + 1
    if F.filter then
        if F.item_strip or F.want_picked then e.lit = r.IsMediaItemSelected(item) end
    else
        e.lit = r.IsMediaItemSelected(item)
    end
    e.pos = r.GetMediaItemInfo_Value(item, "D_POSITION")
    e.len = r.GetMediaItemInfo_Value(item, "D_LENGTH")
    e.y = r.GetMediaItemInfo_Value(item, "I_LASTY")
    e.h = r.GetMediaItemInfo_Value(item, "I_LASTH")
    if e.lanes then
        -- more than one take: the name belongs in the lane of the active one
        local take = r.GetActiveTake(item)
        e.ty = take and r.GetMediaItemTakeInfo_Value(take, "I_LASTY") or 0
        e.th = take and r.GetMediaItemTakeInfo_Value(take, "I_LASTH") or 0
    end
    e.read_at, e.due = F.now, nil
end

local function start_scan(L)
    L.scan = { i = 0, total = L.total, items = {}, pos = {}, len = {}, maxlen = 0, last = -math.huge, sorted = true, gen = list_gen }
end

-- How many buttons REAPER draws at the start of this item's label. bits: its
-- "itemicons" setting (Preferences > Appearance > Media item buttons); which bit
-- shows which button was measured one by one in REAPER 7.86
local function count_buttons(bits, item, take)
    local function on(bit) return bits & bit ~= 0 end
    local n = 0
    if on(16384) then n = n + 1 end                                          -- volume knob
    local locked = r.GetMediaItemInfo_Value(item, "C_LOCK") % 2 == 1
    if (locked and on(1)) or (not locked and on(2)) then n = n + 1 end       -- lock
    local muted = r.GetMediaItemInfo_Value(item, "B_MUTE") ~= 0
    if (muted and on(16)) or (not muted and on(32)) then n = n + 1 end       -- mute
    local _, notes = r.GetSetMediaItemInfo_String(item, "P_NOTES", "", false)
    local noted = notes ~= nil and notes ~= ""
    if (noted and on(64)) or (not noted and on(128)) then n = n + 1 end      -- notes
    if on(256) and r.GetMediaItemInfo_Value(item, "I_GROUPID") > 0 then n = n + 1 end -- group
    local timebase = r.GetMediaItemInfo_Value(item, "C_BEATATTACHMODE") >= 0
    if on(4194304) or (on(8388608) and timebase) then n = n + 1 end          -- timebase
    if take then
        local src = r.GetMediaItemTake_Source(take)
        if src and r.GetMediaSourceType(src, "") == "MIDIPOOL" then n = n + 1 end -- pooled MIDI
        local fx = r.TakeFX_GetCount(take) > 0
        if (fx and on(4)) or (not fx and on(8)) then n = n + 1 end           -- take FX
        local env = r.CountTakeEnvelopes(take) > 0
        if (env and not on(262144)) or (not env and on(524288)) then n = n + 1 end -- envelopes
        -- properties: for all items, for phase-inverted ones, and (green "i") for
        -- items REAPER resamples, unless 4096 hides that one
        local props = on(2048) or (on(2097152) and r.GetMediaItemTakeInfo_Value(take, "D_VOL") < 0)
        if not props and not on(4096) and src and F.srate then
            local rate = r.GetMediaSourceSampleRate(src)
            props = rate > 0 and math.abs(rate - F.srate) > 0.5
        end
        if props then n = n + 1 end
    else
        if on(8) then n = n + 1 end
        if on(524288) then n = n + 1 end
        if on(2048) then n = n + 1 end
    end
    return n
end

-- Goes on with the list of this track until the time of this frame is used up
local function scan_track(L)
    local again = #L.items > 0
    local left = again and math.min(F.scan_left, F.scan_again) or F.scan_left
    if left <= 0 then return end
    local from = r.time_precise()
    local sc = L.scan
    local items, pos, len = sc.items, sc.pos, sc.len
    local i, last, maxlen = sc.i, sc.last, sc.maxlen
    local done = true
    while i < sc.total do
        local item = r.GetTrackMediaItem(L.track, i)
        if not item then break end
        i = i + 1
        local p, l = r.GetMediaItemInfo_Value(item, "D_POSITION"), r.GetMediaItemInfo_Value(item, "D_LENGTH")
        items[i], pos[i], len[i] = item, p, l
        if l > maxlen then maxlen = l end
        if p < last then sc.sorted = false end
        last = p
        if i % 16 == 0 and r.time_precise() - from >= left then
            done = i >= sc.total
            break
        end
    end
    IO.stats.scanned = IO.stats.scanned + i - sc.i
    sc.i, sc.last, sc.maxlen = i, last, maxlen
    if done then
        L.items, L.pos, L.len = items, pos, len
        L.maxlen, L.sorted, L.gen, L.scanned_total = maxlen, sc.sorted, sc.gen, sc.total
        L.id = (L.id or 0) + 1
        L.scan = nil
        -- only what is on screen is kept of the items that were looked up
        for item, e in pairs(L.known) do
            if e.seen < frame_no - 1 then L.known[item] = nil end
        end
    end
    local spent = r.time_precise() - from
    F.scan_left = F.scan_left - spent
    if again then F.scan_again = F.scan_again - spent end
end

-- What the mark depends on: filters, takes and color. label: also the name and
-- REAPER's buttons, only asked for an item wide enough to show them. False when
-- this frame has no time left for it
local function look_up(L, e, idx, mark, label)
    local again = not ((mark and not e.look) or (label and not e.label))
    if (again and math.min(F.look_left, F.look_again) or F.look_left) <= 0 then return false end
    if not still_there(L, e, idx) then return false end
    local from = r.time_precise()
    local item = e.item
    local take = r.GetActiveTake(item)
    IO.stats.looked = IO.stats.looked + 1
    if mark then
        e.look = look_gen
        e.match = not F.filter or item_matches(F.S, item, take, L.name or "")
        if e.match then
            local lanes = F.strip and r.CountTakes(item) > 1 or nil
            if lanes and not e.lanes then e.due = true end   -- its lane has not been read yet
            e.lanes = lanes
            if F.item_color then e.native = r.GetDisplayedMediaItemColor(item) end
        end
    end
    if label and e.match then
        e.label = look_gen
        if F.names then e.name = take and r.GetTakeName(take) or "" end
        e.buttons = F.icons and count_buttons(F.icons, item, take) or nil
    end
    local spent = r.time_precise() - from
    F.look_left = F.look_left - spent
    if again then F.look_again = F.look_again - spent end
    return true
end

-- ---------------------------------------------------------------- frame

function IO.clear()
    lists = {}
    list_gen, look_gen = list_gen + 1, look_gen + 1
end

-- Once per frame, before the tracks. env: draw_list, ctx, font, left, right, top, bottom (screen, of the visible arrange), scale
function IO.begin_frame(S, env)
    F = nil
    if not S.item_overlay_enabled then
        if next(lists) then IO.clear() end
        return
    end
    local filter = S.item_overlay_mode == 2
    local selected = filter and 0 or r.CountSelectedMediaItems(0)
    if not filter and selected == 0 then
        last_sel_n = 0
        return
    end

    local now = r.time_precise()
    local project = r.EnumProjects(-1)
    local count = r.GetProjectStateChangeCount(0)
    local dirty = count ~= last_count
    if project ~= last_project then
        lists = {}
        last_project = project
        dirty = true
    end
    for i = 1, #MATCH_KEYS do
        local k = MATCH_KEYS[i]
        if last_match[k] ~= S[k] then
            last_match[k] = S[k]
            dirty = true
        end
    end
    local strip = S.item_overlay_names and S.item_overlay_name_bg and S.item_overlay_name_bg_alpha > 0
    local border = S.item_overlay_border and S.item_overlay_border_alpha > 0
    local label_place = strip or (border and S.item_overlay_border_around == 2)
    local labels = 0
    if strip ~= last_strip then last_strip, dirty = strip, true end
    if label_place then
        -- switching REAPER's item labels is not a project change
        local _, v = r.get_config_var_string("labelitems2")
        labels = math.floor(tonumber(v) or 0)
        if labels ~= last_labels then last_labels, dirty = labels, true end
    else
        last_labels = nil
    end
    local icons, icons_min, srate = nil, 0, nil
    if strip and S.item_overlay_name_bg_buttons then
        local _, v = r.get_config_var_string("itemicons")
        icons = math.floor(tonumber(v) or 0)
        _, v = r.get_config_var_string("itemicons_minheight")
        icons_min = tonumber(v) or 0
        -- the rate REAPER plays at: resampled items get a button of their own
        if r.GetSetProjectInfo(0, "PROJECT_SRATE_USE", 0, false) > 0 then
            srate = r.GetSetProjectInfo(0, "PROJECT_SRATE", 0, false)
        else
            local ok, dev = r.GetAudioDeviceInfo("SRATE")
            srate = ok and tonumber(dev) or nil
        end
        local key = icons .. ":" .. tostring(srate)
        if key ~= last_icons then last_icons, dirty = key, true end
    else
        last_icons = nil
    end
    frame_no = frame_no + 1
    -- which items are selected: another number, first or last one
    local read_all = dirty
    if not filter or (strip and S.item_overlay_name_bg_mode == 2) then
        local n = filter and r.CountSelectedMediaItems(0) or selected
        local a = n > 0 and r.GetSelectedMediaItem(0, 0) or nil
        local b = n > 1 and r.GetSelectedMediaItem(0, n - 1) or a
        if n ~= last_sel_n or a ~= last_sel_a or b ~= last_sel_b then
            last_sel_n, last_sel_a, last_sel_b = n, a, b
            read_all = true
        end
    end
    -- items being moved, resized, faded or slipped with the mouse: REAPER only counts
    -- that as a change when the button is released
    local held = r.JS_Mouse_GetState and r.JS_Mouse_GetState(1) ~= 0
    if not held then held_moving = false end
    local _, _, flags = r.GetItemEditingTime2()
    local editing = held_moving or (flags or 0) ~= 0
    if editing ~= was_editing then
        -- also when it ends: an edit given up with Escape is no project change
        was_editing, read_all = editing, true
    end
    if dirty then
        list_gen, look_gen = list_gen + 1, look_gen + 1
        last_count, last_look, last_lists = count, now, now
    else
        if now - last_look >= math.max(LOOK_AGAIN, in_view / 300) then
            look_gen, last_look = look_gen + 1, now
        end
        -- new lists without a reason: the more items, the less often
        if now - last_lists >= (editing and math.max(DRAG_RESCAN, total / 10000) or math.min(math.max(LOOK_AGAIN, total / 700), 60)) then
            list_gen, last_lists = list_gen + 1, now
        end
    end
    if read_all then read_gen = read_gen + 1 end

    local vs, ve = r.GetSet_ArrangeView2(0, false, 0, 0)
    local zoom = r.GetHZoomLevel() / env.scale
    if ve <= vs or zoom <= 0 or env.right <= env.left then return end

    in_view_last, in_view = in_view, 0
    in_reach_last, in_reach = in_reach, 0
    total_last, total = total, 0
    IO.stats.drawn, IO.stats.in_view = 0, in_view_last
    local many, crowd = in_view_last > LIVE_MAX, in_reach_last > LIVE_MAX
    local line_alpha = math.floor(S.item_overlay_border_alpha * 255 + 0.5)
    -- "same as mark" follows the color setting of the mark
    local border_mode = S.item_overlay_border_mode
    if border_mode == 1 then border_mode = S.item_overlay_color_mode == 2 and 3 or 0 end
    F = {
        S = S, env = env, dl = env.draw_list, filter = filter, now = now,
        vs = vs, ve = ve, zoom = zoom,
        scan_left = SCAN_BUDGET, scan_again = SCAN_BUDGET * AGAIN_SHARE,
        look_left = LOOK_BUDGET, look_again = LOOK_BUDGET * AGAIN_SHARE,
        changed = dirty, held = held, editing = editing,
        item_color = S.item_overlay_color_mode == 2 or border_mode == 3 or (strip and S.item_overlay_name_bg_mode == 2)
            or (S.item_overlay_names and S.item_overlay_text_source == 2) or false,
        item_text = S.item_overlay_names and S.item_overlay_text_source == 2,
        fill_item = S.item_overlay_color_mode == 2,
        line_item = border_mode == 3,
        names = S.item_overlay_names,
        fill = (S.item_overlay_color & 0xFFFFFF00) | math.floor(S.item_overlay_alpha * 255 + 0.5),
        alpha = math.floor(S.item_overlay_alpha * 255 + 0.5),
        line = ((border_mode == 2 and S.item_overlay_border_color or S.item_overlay_color) & 0xFFFFFF00) | line_alpha,
        line_alpha = line_alpha,
        border = border,
        border_label = border and S.item_overlay_border_around == 2,
        text = (S.item_overlay_text_color & 0xFFFFFF00) | math.floor(S.item_overlay_text_opacity * 255 + 0.5),
        -- with a lot in view each track is read again less often, a few per frame;
        -- during an edit the selected items are then still read every frame
        read_watch = crowd and math.max(READ_EVERY, in_reach_last / LIVE_MAX / 20) or READ_EVERY,
        read_every = not editing and math.max(READ_EVERY, math.min(READ_EVERY * in_reach_last / READ_IDLE_FULL, READ_IDLE))
            or crowd and math.max(READ_EVERY, in_reach_last / LIVE_MAX / 20) or 0,
        want_picked = editing and crowd,
        read_left = LIVE_MAX, alone_left = LIVE_MAX,   -- for whole tracks, and for items one by one
        border_from = many and 16 or 6,   -- narrower marks are drawn without a border
        strip = strip,
        item_strip = strip and S.item_overlay_name_bg_mode == 2,
        strip_from = many and 8 or 3,     -- and without a name background
        strip_alpha = math.floor(S.item_overlay_name_bg_alpha * 255 + 0.5),
        label_place = label_place,
        labels_above = label_place and labels & 8 ~= 0,
        icons = icons, icons_min = icons_min, srate = srate,
        tinted = {}, text_tinted = {}, shown = {},
    }
end

-- color without alpha (0xRRGGBB00) of a REAPER color
local function rgb_of_native(native)
    local cr, cg, cb = r.ColorFromNative(native & 0xFFFFFF)
    return (cr << 24) | (cg << 16) | (cb << 8)
end

-- name background of this color, and black or white on top of it: { background, text }
-- lift: white the theme lays over the item when it is selected
local function strip_colours(rgb, tint, lift)
    local key = lift and rgb | 1 or rgb
    local c = F.tinted[key]
    if c then return c end
    local cr, cg, cb = rgb >> 24 & 0xFF, rgb >> 16 & 0xFF, rgb >> 8 & 0xFF
    local to, by = tint < 0 and 0 or 255, math.abs(tint)
    lift = lift or 0
    local function mix(v)
        v = v + (to - v) * by
        return math.floor(v + (255 - v) * lift + 0.5)
    end
    cr, cg, cb = mix(cr), mix(cg), mix(cb)
    local text = F.text
    if F.S.item_overlay_text_mode == 2 then
        local light = cr * 0.299 + cg * 0.587 + cb * 0.114 > 140
        text = (light and 0x00000000 or 0xFFFFFF00) | (F.text & 0xFF)
    end
    c = { (cr << 24) | (cg << 16) | (cb << 8) | F.strip_alpha, text }
    F.tinted[key] = c
    return c
end

-- the name in a tint of the item's color (an item without one: the theme's color for items)
local function name_colour(L, e)
    local rgb = L.theme_rgb or 0xFFFFFF00
    if e.native and e.native ~= 0 then
        if e.rgb_of ~= e.native then e.rgb, e.rgb_of = rgb_of_native(e.native), e.native end
        rgb = e.rgb
    end
    local c = F.text_tinted[rgb]
    if not c then
        local tint = F.S.item_overlay_text_item_tint
        local to, by = tint < 0 and 0 or 255, math.abs(tint)
        local function mix(v) return math.floor(v + (to - v) * by + 0.5) end
        c = (mix(rgb >> 24 & 0xFF) << 24) | (mix(rgb >> 16 & 0xFF) << 16) | (mix(rgb >> 8 & 0xFF) << 8) | (F.text & 0xFF)
        F.text_tinted[rgb] = c
    end
    return c
end

-- colors of the name background on this track when the item has none of its own
local function track_strip(track)
    local S = F.S
    if S.item_overlay_name_bg_mode == 1 then
        local native = r.GetTrackColor(track)
        if native ~= 0 then return strip_colours(rgb_of_native(native), S.item_overlay_name_bg_tint) end
    end
    if not F.fixed_strip then
        local tinted = F.tinted
        F.tinted = {}   -- the fixed color is used as it is, so it stays out of the tinted ones
        F.fixed_strip = strip_colours(S.item_overlay_name_bg_color & 0xFFFFFF00, 0)
        F.tinted = tinted
    end
    return F.fixed_strip
end

-- Name on its background. cx1..cx2: the item, cut to the arrange; y1, y2: the item, not cut
local function draw_strip(L, e, cx1, cx2, y1, y2, top, bottom, colours)
    local S, scale = F.S, F.env.scale
    local size = S.item_overlay_text_size
    local sy, sh, low
    if L.label_h > 0 then
        local label_h = L.label_h / scale
        sh = math.max(label_h, size + 2)
        sy, low = y1 - label_h, y2
    else
        sh, sy, low = math.max(LABEL_H, size + 4), y1, y2
        if e.lanes and e.th > 0 then
            sy = y1 + (e.ty - e.y) / scale
            low = sy + e.th / scale
        end
    end
    local cy1, cy2 = math.max(sy, top), math.min(sy + sh, low, bottom)
    if cy2 - cy1 < 1 then return end
    local n = e.buttons
    -- inside the item REAPER leaves the buttons out of low items
    if n and n > 0 and L.label_h == 0 and e.h < F.icons_min then n = 0 end
    if n and n > 0 then
        -- leave REAPER's buttons free: the background starts after them
        cx1 = cx1 + (L.label_h > 0 and BUTTONS_AT_ABOVE or BUTTONS_AT_INSIDE) + n * BUTTON_W
        if cx2 - cx1 < 4 then return end
    end
    if F.item_strip then
        local rgb = e.lit and L.theme_sel or L.theme_rgb
        if e.native and e.native ~= 0 then
            if e.rgb_of ~= e.native then e.rgb, e.rgb_of = rgb_of_native(e.native), e.native end
            rgb = e.rgb
        end
        colours = strip_colours(rgb, S.item_overlay_name_bg_item_tint, e.lit and S.item_overlay_name_bg_sel)
    end
    local named = e.name and e.name ~= "" and cx2 - cx1 >= MIN_NAME_W and math.min(sy + sh, low) - sy >= size
    if S.item_overlay_name_bg_width == 2 then
        if not named then return end
        local at = r.ImGui_GetFontSize(F.env.ctx)
        if e.w_of ~= e.name or e.w_at ~= at then
            e.w, e.w_of, e.w_at = r.ImGui_CalcTextSize(F.env.ctx, e.name), e.name, at
        end
        cx2 = math.min(cx2, cx1 + e.w * size / at + 7)
    end
    r.ImGui_DrawList_AddRectFilled(F.dl, cx1, cy1, cx2, cy2, colours[1])
    if named then
        r.ImGui_DrawList_AddTextEx(F.dl, F.env.font, size, cx1 + 3, sy + (sh - size) / 2,
            F.item_text and name_colour(L, e) or colours[2], e.name, 0, cx1, cy1, cx2 - 1, cy2)
    end
end

local function colours_of(e)
    if F.item_color and e.native and e.native ~= 0 then
        if e.rgb_of ~= e.native then
            e.rgb, e.rgb_of = rgb_of_native(e.native), e.native
        end
        return F.fill_item and (e.rgb | F.alpha) or F.fill, F.line_item and (e.rgb | F.line_alpha) or F.line
    end
    return F.fill, F.line
end

local function draw_mark(x1, y1, x2, y2, fill, line)
    if F.alpha > 0 then
        r.ImGui_DrawList_AddRectFilled(F.dl, x1, y1, x2, y2, fill)
    elseif F.border and x2 - x1 < F.border_from then
        -- only a border wanted, but too narrow for one: fill it, so it stays visible
        r.ImGui_DrawList_AddRectFilled(F.dl, x1, y1, x2, y2, line)
    end
    IO.stats.drawn = IO.stats.drawn + 1
end

-- After the name background, so that one does not hide it
local function draw_border(x1, y1, x2, y2, line)
    if F.border and x2 - x1 >= F.border_from and y2 > y1 then
        r.ImGui_DrawList_AddRect(F.dl, x1, y1, x2, y2, line, 0, 0, F.S.item_overlay_border_width)
    end
end

-- Room REAPER keeps above each item of this track for its label; 0 = the label is
-- inside the item. e: the highest item in view. REAPER only keeps I_LASTY up to date
-- for items in view, so only those count. L.top: the highest place seen in view since
-- the last change of the track.
local function label_room(L, e, row_h)
    local scale, y, h = F.env.scale, e.y, e.h
    if y < ABOVE_MIN * scale then return 0 end
    local mode = r.GetMediaTrackInfo_Value(L.track, "I_FREEMODE")
    local low = L.top < ABOVE_MIN * scale
    local top_lane = y <= ABOVE_MAX * scale
    if mode == 0 then
        -- a lower lane of a low track with the labels inside: lanes without room in between
        local rest = y - 4 * scale
        local n = h > 0 and math.floor(rest / h + 0.5) or 0
        if top_lane and n >= 1 and math.abs(rest - n * h) <= n then return 0 end
    else
        local at = r.GetMediaItemInfo_Value(e.item, "F_FREEMODE_Y") or 0
        if at > 0.001 then
            if mode == 1 then
                -- free positioning: what is left without the item's own place in the track
                local room = math.floor(y - at * (row_h - 4 * scale) + 0.5)
                return room >= ABOVE_MIN * scale and room <= ABOVE_MAX * scale and room or 0
            end
            top_lane = false
        end
    end
    if top_lane then
        seen_room[mode] = y / scale
        return y
    end
    -- only lower lanes in view: does it sit where a lane with room above it would be?
    local room = math.floor((seen_room[mode] or 15) * scale + 0.5)
    local step = h + room + (mode == 2 and scale or 0)
    local n = math.floor((y - room) / step + 0.5)
    if math.abs(y - room - n * step) <= n + 1 then return room end
    if low then return 0 end
    if mode == 2 then return room end
    return L.top <= ABOVE_MAX * scale and L.top or 0
end

-- One track. track_y: top of the track in the arrange (ImGui pixels);
-- clip_top: height at the top that belongs to pinned tracks (0 for a pinned track)
function IO.draw_track(track, track_y, clip_top)
    if not F then return end
    local L = lists[track]
    if not L then
        L = { track = track, items = {}, pos = {}, len = {}, known = {}, maxlen = 0, sorted = true, gen = -1,
            read_at = 0, read_gen = -1, look_gen = -1, watch_until = 0, row_h = 0, label_h = 0, top = math.huge }
        lists[track] = L
    end
    L.total = r.CountTrackMediaItems(track)
    total = total + L.total
    if L.total == 0 then
        if #L.items > 0 then L.items, L.pos, L.len, L.known = {}, {}, {}, {} end
        L.scan, L.gen, L.scanned_total = nil, list_gen, 0
        return
    end
    if not L.scan and (L.gen ~= list_gen or L.scanned_total ~= L.total or L.stale) then
        L.stale = nil
        start_scan(L)
    end
    if L.scan then scan_track(L) end

    local items, poss, lens, known, env = L.items, L.pos, L.len, L.known, F.env
    local n = #items
    if n == 0 then return end

    -- first item that can reach into view
    local first = 1
    if L.sorted then
        local lo, hi, from = 1, n + 1, F.vs - L.maxlen
        while lo < hi do
            local mid = (lo + hi) // 2
            if poss[mid] < from then lo = mid + 1 else hi = mid end
        end
        first = lo
    end

    local S, scale, now = F.S, env.scale, F.now
    if F.filter and S.item_filter_track and L.look_gen ~= look_gen then
        local _, name = r.GetTrackName(track)
        L.name = name
    end
    L.look_gen = look_gen

    -- another track height means other item heights; REAPER lays the items out a moment later
    local row_h = r.GetMediaTrackInfo_Value(track, "I_TCPH")
    local resized = row_h ~= L.row_h
    if resized or F.changed then L.watch_until, L.row_h = now + WATCH, row_h end
    local watching = now < L.watch_until
    local read = resized or (L.watched and not watching)
        or ((L.read_gen ~= read_gen or now - L.read_at >= (watching and F.read_watch or F.read_every)) and F.read_left > 0)
    L.watched = watching
    if read then L.read_at, L.read_gen = now, read_gen end
    -- until then one item is read every frame, and when that one has moved the others too
    local probe = watching and not read

    local top, bottom = env.top + clip_top, env.bottom
    local base_y = env.top + track_y
    local count = 0
    local strip = F.strip and track_strip(track)
    if F.item_strip or F.item_text then
        -- items without a color of their own get the one of the theme, which has two (odd and even tracks), and two more for selected items
        local odd = r.GetMediaTrackInfo_Value(track, "IP_TRACKNUMBER") % 2 == 1
        local native = r.GetThemeColor(odd and "col_mi_bg" or "col_mi_bg2", 0)
        L.theme_rgb = native >= 0 and rgb_of_native(native) or S.item_overlay_name_bg_color & 0xFFFFFF00
        native = r.GetThemeColor(odd and "col_tr1_itembgsel" or "col_tr2_itembgsel", 0)
        L.theme_sel = native >= 0 and rgb_of_native(native) or L.theme_rgb
    end

    -- the items in view: looked up as far as there is time, and read when that is due
    local shown, shown_n, reads = F.shown, 0, 0
    local highest, highest_fresh
    for i = first, n do
        if poss[i] > F.ve and L.sorted then break end
        local e = known[items[i]]
        if e and e.list ~= L.id then
            -- a new list: that knows better where it is
            e.list, e.gone = L.id, nil
            if not F.editing then e.pos, e.len = poss[i], lens[i] end
        end
        local p, l = poss[i], lens[i]
        if e then p, l = e.pos, e.len end
        if p + l >= F.vs and p <= F.ve then
            if not e then
                e = { item = items[i], list = L.id, pos = p, len = l, seen = -1 }
                known[items[i]] = e
            end
            if e.seen ~= frame_no - 1 then
                -- it comes into view: what REAPER says of it can be of long ago
                e.fresh, e.watch, e.due = now + FRESH, now + WATCH, true
            end
            e.seen = frame_no
            local width = l * F.zoom
            local label = (F.icons and width >= F.strip_from) or (F.names and width >= MIN_NAME_W) or false
            if F.filter and (e.look ~= look_gen or (label and e.match and e.label ~= look_gen)) then
                look_up(L, e, i - 1, e.look ~= look_gen, label and e.label ~= look_gen)
            end
            if not F.filter or e.match or F.labels_above then
                reads = reads + 1
                local alone = not read and F.alone_left > 0 and (e.due or now < e.fresh or (F.want_picked and e.lit)
                    or (now < e.watch and now - e.read_at >= READ_EVERY))
                if alone then F.alone_left = F.alone_left - 1 end
                if (read or alone or probe) and still_there(L, e, i - 1) then
                    local was, y, h = e.read_at, e.y, e.h
                    read_entry(e)
                    local moved = was and (e.pos ~= p or e.len ~= l)
                    if probe then
                        probe = false
                        if was and (moved or e.y ~= y or e.h ~= h) then
                            read = true
                            L.read_at, L.read_gen = now, read_gen
                        end
                    end
                    if moved and not F.editing then
                        if F.held then
                            held_moving = true
                        elseif L.gen == list_gen and not L.scan then
                            L.stale = true      -- a script moved it without an undo point
                        end
                    end
                end
                if not e.gone and (e.h or 0) > 0 then
                    if now < e.fresh then
                        if not highest_fresh or e.y < highest_fresh.y then highest_fresh = e end
                    elseif not highest or e.y < highest.y then
                        highest = e
                    end
                end
            end
            if not F.filter then
                -- "selected items": only those are looked up
                e.sel = e.lit
                if e.sel and not e.gone and (e.look ~= look_gen or (label and e.label ~= look_gen)) then
                    look_up(L, e, i - 1, e.look ~= look_gen, label and e.label ~= look_gen)
                    if e.due and not e.gone then read_entry(e) end
                end
                count = count + 1
            else
                e.sel = e.match
                if e.match then count = count + 1 end
            end
            if e.sel and e.look and not e.gone and (e.h or 0) > 0 then
                shown_n = shown_n + 1
                shown[shown_n] = e
                e.ready = not label or e.label ~= nil
            end
        end
    end
    in_reach = in_reach + reads
    if read then F.read_left = F.read_left - reads end
    if not F.labels_above then
        L.label_h = 0
    else
        highest = highest or highest_fresh
        if highest then
            if read or watching or highest.y < L.top then L.top = highest.y end
            if read or L.label_of ~= highest or L.label_y ~= highest.y then
                L.label_of, L.label_y = highest, highest.y
                L.label_h = label_room(L, highest, row_h)
            end
        end
    end
    local above = F.labels_above and L.label_h / scale or 0
    local border_up = F.border_label and above or 0
    -- pending run of marks thinner than a pixel
    local px1, px2, py1, py2, pfill, pline
    for i = 1, shown_n do
        local e = shown[i]
        local x1 = env.left + (e.pos - F.vs) * F.zoom
        local x2 = x1 + e.len * F.zoom
        local y1 = base_y + e.y / scale
        local y2 = y1 + e.h / scale
        local cx1, cx2 = math.max(x1, env.left), math.min(x2, env.right)
        local cy1, cy2 = math.max(y1, top), math.min(y2, bottom)
        if cx2 > cx1 and cy2 <= cy1 and above > 0 and y2 > top and y1 - above < bottom then
            -- only the label above the item is in view
            if strip and e.ready and x2 - x1 >= F.strip_from then
                draw_strip(L, e, cx1, cx2, y1, y2, top, bottom, strip)
            end
            if border_up > 0 then
                local _, line = colours_of(e)
                draw_border(cx1, math.max(y1 - border_up, top), cx2, bottom, line)
            end
        elseif cx2 > cx1 and cy2 > cy1 then
            local fill, line = colours_of(e)
            if x2 - x1 < 1.5 then
                if px1 and fill == pfill and line == pline and cy1 == py1 and cy2 == py2 and cx1 <= px2 + 0.5 then
                    px2 = math.max(px2, cx2, cx1 + 1)
                else
                    if px1 then draw_mark(px1, py1, px2, py2, pfill, pline) end
                    px1, px2, py1, py2, pfill, pline = cx1, math.max(cx2, cx1 + 1), cy1, cy2, fill, line
                end
            else
                draw_mark(cx1, cy1, cx2, cy2, fill, line)
                if strip then
                    if e.ready and x2 - x1 >= F.strip_from then
                        draw_strip(L, e, cx1, cx2, y1, y2, top, bottom, strip)
                    end
                end
                draw_border(cx1, math.max(y1 - border_up, top), cx2, cy2, line)
                if not strip and F.names and e.name and e.name ~= "" and cx2 - cx1 >= MIN_NAME_W
                    and cy2 - cy1 >= S.item_overlay_text_size then
                    r.ImGui_DrawList_AddTextEx(F.dl, env.font, S.item_overlay_text_size, cx1 + 3, y1 + 2,
                        F.item_text and name_colour(L, e) or F.text, e.name, 0, cx1, cy1, cx2 - 1, cy2)
                end
            end
        end
    end
    if px1 then draw_mark(px1, py1, px2, py2, pfill, pline) end
    in_view = in_view + count
end

return IO
