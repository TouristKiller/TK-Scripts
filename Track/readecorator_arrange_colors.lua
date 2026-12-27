-- REAPER's theme colors for the arrange, as ReaDecorator sets them: from the sliders or from
-- a preset of the shared list. It remembers what it set and only ever takes that back, so
-- colors from TK Workbench or a preset action stay.

local r = reaper
local M = {}
local Presets
local ME = "readecorator"

M.defaults = { arrange_use_preset = false, arrange_preset_id = "" }

local mine = {} -- [theme color] = the value set here

local function now(key) return r.GetThemeColor(key, 0) & 0xFFFFFF end

function M.init(presets) Presets = presets end

-- The preset in use; the first one when it no longer exists
function M.preset(settings)
    return Presets.find(settings.arrange_preset_id) or Presets.get().presets[1]
end

local function wanted(settings)
    if settings.arrange_use_preset then
        local preset = M.preset(settings)
        if preset then return Presets.natives(preset), preset.id end
    end
    local out = {}
    local function grey(key, value, least)
        value = math.max((value * 255) // 1, least)
        out[key] = r.ColorToNative(value, value, value)
    end
    if settings.grid_color_enabled then
        for _, key in ipairs(Presets.GRID) do grey(key, settings.grid_color, 0) end
        grey("col_tr1_divline", settings.grid_color, 0)
        grey("col_tr2_divline", settings.grid_color, 0)
    end
    if settings.bg_brightness_enabled then grey("col_arrangebg", settings.bg_brightness, 13) end
    grey("col_tr1_bg", settings.bg_brightness_tr1, 13)
    grey("col_tr2_bg", settings.bg_brightness_tr2, 13)
    grey("selcol_tr1_bg", settings.sel_brightness_tr1, 13)
    grey("selcol_tr2_bg", settings.sel_brightness_tr2, 13)
    return out
end

local function give_back(key)
    if mine[key] and now(key) == mine[key] then r.SetThemeColor(key, -1, 0) end
    mine[key] = nil
end

-- True when something else set the colors after ReaDecorator did. A theme that was loaded
-- again does not count: then the colors are simply those of the theme.
function M.taken()
    if not next(mine) then return false end
    if Presets.owner() ~= ME then return true end
    for key, value in pairs(mine) do
        local shown = now(key)
        if shown ~= value and shown ~= r.GetThemeColor(key, 1) & 0xFFFFFF then return true end
    end
    return false
end

function M.release()
    if not next(mine) then return end
    local owner, id = Presets.owner()
    if owner and owner ~= ME then
        -- the other tool may have set the very same colors: those are its colors now
        local preset = Presets.find(id)
        for key in pairs(preset and Presets.natives(preset) or {}) do mine[key] = nil end
    end
    for _, key in ipairs(Presets.KEYS) do give_back(key) end
    if owner == ME then Presets.unclaim() end
    r.UpdateArrange()
end

-- mine_again: also when something else set the colors in the meantime (the user asked for it)
function M.apply(settings, mine_again)
    if not settings.custom_colors_enabled then return M.release() end
    if not mine_again and M.taken() then return end
    local colors, id = wanted(settings)
    local changed = false
    for _, key in ipairs(Presets.KEYS) do
        local value = colors[key]
        if value then
            if now(key) ~= value & 0xFFFFFF then
                r.SetThemeColor(key, value, 0)
                changed = true
            end
            mine[key] = value & 0xFFFFFF
        elseif mine[key] then
            give_back(key)
            changed = true
        end
    end
    Presets.claim(ME, id)
    if changed then
        r.UpdateArrange()
        r.UpdateTimeline()
    end
end

-- Every round of the main loop: writes edits, and follows a preset that Workbench changed
local rev
function M.update(settings)
    Presets.flush()
    local latest = Presets.revision()
    if rev == latest then return end
    if rev and settings.custom_colors_enabled and settings.arrange_use_preset then M.apply(settings) end
    rev = latest
end

-- Once: the presets of the separate script TK_Arrange_Background_Presets
function M.import(json, section)
    if r.GetExtState(section, "arrange_presets_imported") == "" then
        local file = io.open(r.GetResourcePath() .. "/Scripts/TK Scripts/Track/TK_Arrange_Background_Presets.json", "r")
        if file then
            local text = file:read("*a")
            file:close()
            local ok, old = pcall(json.decode, text)
            if ok and type(old) == "table" then
                local ids = Presets.import(old.presets, "Background Presets")
                local content = Presets.get()
                if not content.toggle_a and not content.toggle_b and ids[old.toggle_a] and ids[old.toggle_b] then
                    Presets.edit(function(c) c.toggle_a, c.toggle_b = ids[old.toggle_a], ids[old.toggle_b] end)
                end
            end
        end
        r.SetExtState(section, "arrange_presets_imported", "1", true)
    end
    Presets.ensure()
end

return M
