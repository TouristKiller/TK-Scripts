-- Screenshots for TK FX BROWSER and TK FX BROWSER Mini: hands the work to the shared
-- TK Screenshot Engine, with the settings of TK Screenshot Maker.
--   SHOTS = dofile(script_path .. "TKFXBShots.lua")

local r = reaper
local dir = debug.getinfo(1, "S").source:match("@?(.*[/\\])")
local SEP = package.config:sub(1, 1)

local S = {}
local load_shots = dofile(dir .. "TK_Screenshot_Load.lua")
local E = load_shots(dir).engine
S.engine = E

-- Where the screenshots are: next to this script, until the shared folder for them exists.
local function find_path()
    S.path = E.folder("shots")
    if S.path:sub(1, #E.shared_folder()) ~= E.shared_folder() then S.path = dir .. "Screenshots" .. SEP end
end
find_path()

-- True once after TK Screenshot Maker has moved the pictures to the shared folder; S.path is
-- the new place then.
local moved = r.GetExtState("TK Screenshots", "moved")
function S.moved()
    local now = r.GetExtState("TK Screenshots", "moved")
    if now == moved then return false end
    moved = now
    E.refresh()
    find_path()
    return true
end

-- The thumbnails of the script launcher, where they are now.
function S.fix_thumbs(list)
    for _, s in ipairs(list) do s.thumb = E.thumb(s.thumb) end
end

E.settings() -- the first time this takes them over from this browser's own config

local function options(more)
    local set = E.settings()
    local o = {
        shot = set.quick ~= "icon", icon = set.quick == "icon", size = set.size, source = set.source,
        wait = set.wait, fresh = true, shots_folder = S.path, crop = set,
    }
    for key, value in pairs(more or {}) do o[key] = value end
    return o
end

-- What a screenshot from the menus is: 1 = a track icon, 2 = 500 wide, 3 = as it is.
function S.size_option()
    local set = E.settings()
    return set.quick == "icon" and 1 or set.size == 0 and 3 or 2
end

-- TK Screenshot Maker in a window of its own, with its own copy of the engine, so that it
-- can work while this browser does. changed(name) is called for every picture it makes.
local maker_open
function S.open_maker(changed)
    if E.maker_open(true) or maker_open then return end
    maker_open = true
    load_shots(dir).window().open({
        tab = "plugins",
        on_saved = changed,
        on_close = function() maker_open = nil end,
    })
end

local function native()
    E.to_native = function(x, y) return r.ImGui_PointConvertNative(ctx, x, y, false) end
end

-- One plugin, loaded in a project tab in the background; done(ok, reason).
-- how.screen: read it from the screen (OpenGL/DX), how.force: also when it crashed before.
function S.make(name, how, done)
    native()
    E.shoot({ name = name }, options(how.screen and { source = "screen", wait = 3, force = true } or { force = how.force }), done)
end

-- The first plugin on a track, as it is there, in its own size; done(ok, reason, name).
function S.first_on_track(track, done)
    native()
    local item = E.track_fx(track)[1]
    if not item then return done(false, "No FX on the track") end
    E.shoot(item, options({ shot = true, icon = false, size = 0 }), function(ok, why) done(ok, why, item.name) end)
end

function S.window(hwnd, title, done)
    native()
    E.shoot_window(hwnd, title, done)
end

function S.icon_exists(name)
    return r.file_exists(E.folder("icons") .. E.file_name(name) .. ".png")
        or r.file_exists(dir .. "TrackIcons" .. SEP .. E.file_name(name) .. ".png")
end

-- The plugin that took REAPER down while it was photographed, or nil. The first name is
-- one that an older version of the browser wrote down.
function S.crashed()
    local path = dir .. "pending_capture.txt"
    local f = io.open(path, "r")
    local name = f and f:read("*l")
    if f then f:close() os.remove(path) end
    return E.check_crash() or (name ~= "" and name or nil)
end

return S
