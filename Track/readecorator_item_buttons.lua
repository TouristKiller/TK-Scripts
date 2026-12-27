-- The buttons REAPER draws on media items (its own preference, Appearance > Media item buttons).
-- Replaces the separate script "TK_Hide Item Buttons". Works with or without ReaDecorator running.

local r = reaper
local M = {}

M.BUTTONS = {
    { id = "volume",     label = "Volume",     bit = 0x4000 },
    { id = "lock",       label = "Lock",       bit = 0x2 },
    { id = "mute",       label = "Mute",       bit = 0x20 },
    { id = "notes",      label = "Notes",      bit = 0x80 },
    { id = "fx",         label = "FX",         bit = 0x8 },
    { id = "envelopes",  label = "Envelopes",  bit = 0x80000 },
    { id = "properties", label = "Properties", bit = 0x800 },
}

local ALL = 0
for _, b in ipairs(M.BUTTONS) do ALL = ALL | b.bit end

function M.available() return r.SNM_GetIntConfigVar ~= nil end

function M.get() return r.SNM_GetIntConfigVar("itemicons", 0) end

local function put(bits)
    r.SNM_SetIntConfigVar("itemicons", bits)
    r.UpdateArrange()
    r.TrackList_AdjustWindows(false)
end

-- One kind of button on or off; everything else in REAPER's setting stays as it is
function M.set(button, on)
    local bits = M.get()
    put(on and (bits | button.bit) or (bits & ~button.bit))
end

function M.any_shown() return M.get() & ALL ~= 0 end

-- Hides all, or brings back the ones that were there before
function M.toggle(section)
    local bits = M.get()
    local shown = bits & ALL
    if shown ~= 0 then
        r.SetExtState(section, "item_buttons_before", tostring(shown), true)
        put(bits & ~ALL)
        return false
    end
    local before = math.floor(tonumber(r.GetExtState(section, "item_buttons_before")) or 0) & ALL
    put(bits | (before ~= 0 and before or ALL))
    return true
end

return M
