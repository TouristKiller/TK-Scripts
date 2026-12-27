-- TK Screenshot Engine
-- Makes and finds the plugin pictures that the TK Scripts share: screenshots, track
-- icons, script thumbnails and pictures of REAPER itself.
--
-- Every package that uses it ships a copy; the newest copy is kept in "TK Scripts/Shared"
-- and that is the one that runs (see TK_Screenshot_Load.lua). So this file must stay
-- backward compatible: add functions, never rename one or change what it answers.
-- Raise VERSION with every change.

local r = reaper
local M = { VERSION = 10 }

local SEP = package.config:sub(1, 1)
local MAC = (r.GetOS():match("OSX") or r.GetOS():match("macOS")) and true or false
local EXT = "TK Screenshots"

-- The caller can hand over ImGui_PointConvertNative here; macOS needs it to place the
-- rectangle that is read from the screen.
M.to_native = nil

-- ---------------------------------------------------------------------------
-- Files and folders
-- ---------------------------------------------------------------------------

local ROOT = r.GetResourcePath() .. SEP .. "Scripts" .. SEP .. "TK Scripts" .. SEP
local SHARED = ROOT .. "Shared" .. SEP
local OLD = {
    shots = ROOT .. "FX" .. SEP .. "Screenshots" .. SEP,
    icons = ROOT .. "FX" .. SEP .. "TrackIcons" .. SEP,
    own = ROOT .. "FX" .. SEP .. "CustomImages" .. SEP,
}
local NEW = { shots = "Screenshots", icons = "TrackIcons", thumbs = "ScriptThumbnails", pictures = "REAPER Screenshots" }

local function is_dir(path)
    path = path:gsub("[/\\]+$", "")
    local ok, _, code = os.rename(path, path)
    return ok ~= nil or code == 13
end

-- Where pictures of this kind are written: "shots", "icons", "thumbs" or "pictures".
-- Screenshots stay in FX/Screenshots, where every released script looks, until the shared
-- folder for them exists. The other kinds go to the shared folder right away.
function M.folder(kind)
    local new = SHARED .. NEW[kind] .. SEP
    if kind == "shots" and not is_dir(new) then return OLD.shots end
    return new
end

function M.shared_folder() return SHARED end

local function ensure(path)
    r.RecursiveCreateDirectory((path:gsub("[/\\]+$", "")), 0)
    return path
end
M.ensure_folder = ensure

-- The file name for a plugin (without ".png"). Every TK script uses this same rule.
function M.file_name(name) return (tostring(name):gsub("[^%w%s-]", "_")) end

local function read(path, mode)
    local f = io.open(path, mode or "rb")
    if not f then return nil end
    local s = f:read("a")
    f:close()
    return s
end

local function write(path, s)
    local f = io.open(path, "wb")
    if not f then return false end
    local ok = f:write(s)
    return f:close() and ok and true or false
end

-- What is missing on this computer, or nil when everything is there.
function M.missing()
    if not (r.JS_GDI_GetClientDC and r.JS_LICE_ScaledBlit and r.JS_Window_GetClientRect) then return "js_ReaScriptAPI" end
end

-- ---------------------------------------------------------------------------
-- Finding a plugin's picture
-- ---------------------------------------------------------------------------
-- The plugin's name and the file names are reduced to keys: lower case, no "VST3: ", no
-- x86 marks, letters and digits only. So a picture taken as VST3 also serves the CLAP, and
-- one from Windows serves the AU on a Mac. Shortened keys (without the maker, without
-- "(mono)") only fill a gap that no full name has taken.

local KINDS = { "vst3i", "vst3", "vsti", "vst", "clapi", "clap", "jsfx", "js", "aui", "au", "lv2i", "lv2", "dxi", "dx" }
local RESCAN = 10

local function strip_kind(name)
    local lower = name:lower()
    for _, kind in ipairs(KINDS) do
        local rest = lower:match("^%s*" .. kind .. "[%s_:%-]+()")
        if rest then return name:sub(rest) end
    end
    return name
end

local function key_of(name)
    local n = strip_kind(name):lower()
    n = n:gsub("%s*[%(%[]x[68][46][^%)%]]*[%)%]]", "")
    n = n:gsub("[_%s%-]*x[68][46][_%s%-]*bridged[_%s%-:]*", " ")
    n = n:gsub("[_%s%-]+x[68][46][_%s%-]*$", "")
    return (n:gsub("[^%w]+", ""))
end

local function strip_trail(n)
    return (n:gsub("%s*%([^()]+%)%s*$", ""):gsub("%s*%[[^%[%]]+%]%s*$", ""):gsub("[_%s]+_[^_]+_%s*$", ""))
end

local function strip_chan(n)
    return (n:gsub("%s*%([Mm]ono%)", ""):gsub("%s*%([Ss]tereo%)", ""):gsub("[_%s]+_[Mm]ono_", " "):gsub("[_%s]+_[Ss]tereo_", " "))
end

local function keys_of(name)
    name = tostring(name or "")
    local full, short, seen = {}, {}, {}
    local function add(list, value)
        local key = key_of(value)
        if key ~= "" and not seen[key] then seen[key] = true list[#list + 1] = key end
    end
    add(full, name)
    -- An AU is called "Maker: Name"
    local maker, plugin
    if name:lower():match("^%s*aui?[%s_:]") then maker, plugin = strip_kind(name):match("^([^:]+):%s*(.+)$") end
    if maker then add(full, plugin .. " (" .. maker .. ")") end
    local chan = strip_chan(name)
    add(full, chan)
    add(short, strip_trail(name))
    add(short, strip_trail(chan))
    add(short, strip_trail(strip_trail(name)))
    if maker then
        add(short, plugin)
        add(short, strip_trail(plugin))
        add(short, strip_trail(strip_chan(plugin)))
    end
    return full, short
end

local function read_folder(dir, into)
    local files, i = {}, 0
    r.EnumerateFiles(dir, -1) -- read the folder again
    while true do
        local file = r.EnumerateFiles(dir, i)
        if not file then break end
        local base = file:match("^(.+)%.[Pp][Nn][Gg]$") or file:match("^(.+)%.[Jj][Pp][Ee]?[Gg]$")
        if base then files[#files + 1] = { base = base, path = dir .. file } end
        i = i + 1
    end
    table.sort(files, function(a, b) return a.base < b.base end)
    for _, f in ipairs(files) do
        f.full, f.short = keys_of(f.base)
        for _, key in ipairs(f.full) do into[key] = into[key] or f.path end
    end
    for _, f in ipairs(files) do
        for _, key in ipairs(f.short) do into[key] = into[key] or f.path end
    end
    return #files
end

local index
local function get_index(again)
    local now = r.time_precise()
    if index and not (again and now - index.time > RESCAN) then return index end
    local fresh = { time = now, own = {}, shots = {}, icons = {} }
    read_folder(OLD.own, fresh.own)
    fresh.count = read_folder(SHARED .. NEW.shots .. SEP, fresh.shots) + read_folder(OLD.shots, fresh.shots)
    read_folder(SHARED .. NEW.icons .. SEP, fresh.icons)
    read_folder(OLD.icons, fresh.icons)
    index = fresh
    return index
end

local function lookup(maps, name)
    local full, short = keys_of(name)
    for _, map in ipairs(maps) do
        for _, keys in ipairs({ full, short }) do
            for _, key in ipairs(keys) do
                if map[key] then return map[key], map end
            end
        end
    end
end

-- The picture of a plugin: your own one from CustomImages first, then the screenshot.
-- Answers path, "own" or "shot". A miss reads the folders again, at most every 10 seconds;
-- fast = true leaves that out.
function M.find(name, fast)
    for pass = 1, fast and 1 or 2 do
        local idx = get_index(pass == 2)
        local path, map = lookup({ idx.own, idx.shots }, name)
        if path then return path, map == idx.own and "own" or "shot" end
    end
end

function M.find_icon(name) return (lookup({ get_index().icons }, name)) end

function M.count() return get_index().count end

function M.refresh() index = nil end

-- Is a TK Screenshot Maker window open, in whatever script? show = true: bring it to the front.
-- The scripts that only read screenshots look at the same "window" and "show".
function M.maker_open(show)
    local seen = tonumber(r.GetExtState(EXT, "window"))
    if not seen or math.abs(r.time_precise() - seen) > 1.5 then return false end
    if show then r.SetExtState(EXT, "show", "1", false) end
    return true
end

-- A picture was just written: found from now on, without reading the folder again. The other
-- scripts see "rev" change and look again for what they missed.
local function note(kind, name, path)
    r.SetExtState(EXT, "rev", tostring(r.time_precise()), false)
    local idx = get_index()
    local map = idx[kind]
    local full, short = keys_of(name)
    if kind == "shots" and not map[full[1]] then idx.count = idx.count + 1 end
    for _, key in ipairs(full) do map[key] = path end
    for _, key in ipairs(short) do map[key] = map[key] or path end
end

-- ---------------------------------------------------------------------------
-- The installed plugins
-- ---------------------------------------------------------------------------

-- One plugin: { name = REAPER's full name, type = "VST3i", label = "Vital", maker = "Vital Audio" }
function M.describe(name, ident)
    local kind, rest = name:match("^(%w+): (.+)$")
    local label, maker = rest or name, ""
    local bare = label:gsub("%s*%(%d+%->%d+ch%)$", ""):gsub("%s*%(%d+ out%)$", "")
    local a, b = bare:match("^(.-)%s*%(([^()]*)%)$")
    if kind == "AU" or kind == "AUi" then
        local m, p = label:match("^([^:]+): (.+)$")
        if m then label, maker = p, m end
    elseif a and a ~= "" and kind ~= "JS" then
        label, maker = a .. label:sub(#bare + 1), b
    end
    return { name = name, type = kind or "Other", label = label, maker = maker, ident = ident or "" }
end

-- All of them, sorted by label.
function M.plugins()
    local list, i = {}, 0
    while r.EnumInstalledFX do
        local ok, name, ident = r.EnumInstalledFX(i)
        if not ok then break end
        i = i + 1
        if name ~= "" and not name:find("^ReWire: ") then list[#list + 1] = M.describe(name, ident) end
    end
    table.sort(list, function(a, b)
        local x, y = a.label:lower(), b.label:lower()
        if x ~= y then return x < y end
        return a.name < b.name
    end)
    return list
end

-- REAPER's own FX folders: { { name = "EQs", has = { [plugin name] = true } }, ... }
function M.fx_folders(plugins)
    local text = read(r.GetResourcePath() .. SEP .. "reaper-fxfolders.ini")
    if not text then return {} end
    local by_id = {}
    for _, p in ipairs(plugins) do
        local id = p.ident:lower()
        by_id[id] = p
        local tail = id:match("([^/\\]+)$")
        if p.type ~= "JS" and tail then
            by_id[tail] = by_id[tail] or p
            local shell = tail:match("^(.-<%d+){") -- one of the plugins in a shell file
            if shell then by_id[shell] = by_id[shell] or p end
        end
    end
    local names, found, now, items = {}, {}, nil, {}
    -- A smart folder: words that must all be in the name, with OR, NOT and "exact words".
    local function smart(query, has)
        local groups = { {} }
        local rest = query:gsub('"([^"]*)"', function(w) return (w:gsub("%s", "\1")) end)
        local no = false
        for word in rest:gmatch("%S+") do
            if word == "OR" or word == "|" then groups[#groups + 1] = {}
            elseif word == "NOT" then no = true
            elseif word ~= "AND" then
                table.insert(groups[#groups], { text = word:gsub("\1", " "):lower(), no = no })
                no = false
            end
        end
        for _, p in ipairs(plugins) do
            local target = p.name:lower()
            for _, group in ipairs(groups) do
                local all = #group > 0
                for _, w in ipairs(group) do
                    if (target:find(w.text, 1, true) ~= nil) == w.no then all = false break end
                end
                if all then has[p.name] = true break end
            end
        end
    end
    for line in text:gmatch("[^\r\n]+") do
        local section = line:match("^%[(.-)%]$")
        if section then
            now, items = tonumber(section:match("^Folder(%d+)$")), {}
            if now then found[now] = found[now] or {} end
        elseif now then
            local n, v = line:match("^Item(%d+)=(.*)$")
            if n then items[n] = v end
            local t, kind = line:match("^Type(%d+)=(%d+)")
            if t and items[t] then
                if kind == "1048576" then smart(items[t], found[now])
                else
                    local id = items[t]:lower()
                    local p = by_id[id] or by_id[id:match("([^/\\]+)$") or id]
                    if p then found[now][p.name] = true end
                end
            end
        else
            local n, name = line:match("^Name(%d+)=(.*)$")
            if n then names[#names + 1] = { id = tonumber(n), name = name } end
        end
    end
    local out = {}
    for _, f in ipairs(names) do
        if found[f.id] and next(found[f.id]) then out[#out + 1] = { name = f.name, has = found[f.id] } end
    end
    return out
end

-- A JSON file of TK FX BROWSER as a table, or nil.
local function browser_json(file)
    local ok, json = pcall(dofile, ROOT .. "FX" .. SEP .. "json.lua")
    local text = read(ROOT .. "FX" .. SEP .. file)
    if not (ok and type(json) == "table" and json.decode and text) then return nil end
    local good, t = pcall(json.decode, text)
    return good and type(t) == "table" and t or nil
end

-- The plugins you do not want pictures of: { [name] = true }. They are in Shared/skipped
-- plugins.txt, for all scripts. The first time they are taken from TK FX BROWSER, where they
-- used to be. It is a new table each time the list has changed, also by another script.
local SKIPPED = SHARED .. "skipped plugins.txt"
local hidden, hidden_stamp

local function store_hidden()
    local names = {}
    for name in pairs(hidden) do names[#names + 1] = name end
    table.sort(names)
    return write(ensure(SHARED) .. "skipped plugins.txt", table.concat(names, "\n") .. "\n")
end

function M.hidden(again) -- again: read them anew
    local stamp = r.GetExtState(EXT, "skipped")
    if hidden and stamp == hidden_stamp and not again then return hidden end
    hidden, hidden_stamp = {}, stamp
    local text = read(SKIPPED)
    if text then
        for line in text:gmatch("[^\r\n]+") do hidden[line] = true end
        return hidden
    end
    local c = browser_json("config.json")
    for name, on in pairs(c and type(c.plugin_visibility) == "table" and c.plugin_visibility or {}) do
        if on == false then hidden[name] = true end
    end
    if c then store_hidden() end
    return hidden
end

-- Skip these plugins from now on, or not any more (on = false).
function M.skip(names, on)
    M.hidden(true)
    for _, name in ipairs(names) do hidden[name] = on and true or nil end
    local ok = store_hidden()
    r.SetExtState(EXT, "skipped", tostring(r.time_precise()), false)
    return ok
end

-- The favorites and custom folders of TK FX BROWSER: { { name, has = { [name] = true } }, ... }.
-- A folder has what is in its subfolders too.
function M.browser_folders()
    local out, favorites = {}, {}
    for line in (read(ROOT .. "FX" .. SEP .. "favorite_plugins.txt") or ""):gmatch("[^\r\n]+") do favorites[line] = true end
    if next(favorites) then out[1] = { name = "Favorites", has = favorites } end
    local function walk(node, path, depth)
        local entry = { name = path, has = {} }
        if path then out[#out + 1] = entry end
        local function plugins(list)
            for _, name in ipairs(list) do if type(name) == "string" then entry.has[name] = true end end
        end
        plugins(node)
        local children = node
        if path and (type(node.plugins) == "table" or type(node.subfolders) == "table") then
            plugins(type(node.plugins) == "table" and node.plugins or {})
            children = type(node.subfolders) == "table" and node.subfolders or {}
        end
        local names = {}
        for name, child in pairs(children) do if type(name) == "string" and type(child) == "table" then names[#names + 1] = name end end
        table.sort(names, function(a, b) return a:lower() < b:lower() end)
        for _, name in ipairs(names) do
            if depth < 12 then
                for plugin in pairs(walk(children[name], path and path .. " / " .. name or name, depth + 1)) do entry.has[plugin] = true end
            end
        end
        return entry.has
    end
    walk(browser_json("custom_folders.json") or {}, nil, 0)
    return out
end

-- How pictures are taken, the same for every script: size (500, or 0: as it is), source
-- ("window"/"screen"), wait (seconds), srcx, srcy and bottom (pixels cut off at the left,
-- top and bottom), quick ("shot"/"icon": what the browsers' own menus make),
-- colors ("studio"/"theme": the window's own colours, or those of the REAPER theme). What was never
-- set here is taken once from TK FX BROWSER, where these settings used to be.
local SETTINGS = "TK Screenshot Maker"
local DEFAULTS = { size = 500, source = "window", wait = 0.5, srcx = 0, srcy = 27, bottom = 0, quick = "shot", colors = "studio" }

function M.set(key, value) r.SetExtState(SETTINGS, key, tostring(value), true) end

function M.settings()
    local out, new = {}, {}
    for key, default in pairs(DEFAULTS) do
        local v = r.GetExtState(SETTINGS, key)
        if type(default) == "number" then v = tonumber(v) elseif v == "" then v = nil end
        if v == nil then new[#new + 1] = key end
        out[key] = v == nil and default or v
    end
    local c = new[1] and browser_json("config.json")
    if c then
        local old = { srcx = tonumber(c.srcx), srcy = tonumber(c.srcy), bottom = tonumber(c.capture_height_offset) }
        if c.screenshot_size_option == 1 then old.quick = "icon" elseif c.screenshot_size_option == 3 then old.size = 0 end
        if c.follow_tk_theme then old.colors = "theme" end
        local wait = tonumber(c.screenshot_delay)
        if wait then
            old.wait = 4
            for _, w in ipairs({ 2, 1, 0.5 }) do if wait <= w then old.wait = w end end
        end
        for _, key in ipairs(new) do
            if old[key] ~= nil then out[key] = old[key] end
            M.set(key, out[key])
        end
    end
    return out
end

-- ---------------------------------------------------------------------------
-- Pixels
-- ---------------------------------------------------------------------------

-- One flat colour (looked at on a 24 x 24 grid): nothing has been drawn yet.
local function is_blank(bmp, w, h)
    if not (r.JS_LICE_GetPixel and w > 0 and h > 0) then return false end
    local first
    for gy = 1, 24 do
        for gx = 1, 24 do
            local c = r.JS_LICE_GetPixel(bmp, math.floor(w * (gx - 0.5) / 24), math.floor(h * (gy - 0.5) / 24))
            if first == nil then first = c elseif c ~= first then return false end
        end
    end
    return true
end

-- LICE picks one pixel when it makes a picture smaller. Laying shifted copies over each
-- other averages them, which keeps thin lines and small letters readable.
local function scaled(src, w, h, dw, dh)
    local own
    if dw > w or dh > h then -- larger: first much too large, then averaged down
        local bw, bh = dw * 3, dh * 3
        own = r.JS_LICE_CreateBitmap(true, bw, bh)
        r.JS_LICE_ScaledBlit(own, 0, 0, bw, bh, src, 0, 0, w, h, 1, "COPY")
        src, w, h = own, bw, bh
    end
    while w > dw * 4 or h > dh * 4 do
        local bw, bh = math.max(dw, math.ceil(w / 4)), math.max(dh, math.ceil(h / 4))
        local step = scaled(src, w, h, bw, bh)
        if own then r.JS_LICE_DestroyBitmap(own) end
        own, src, w, h = step, step, bw, bh
    end
    local out = r.JS_LICE_CreateBitmap(true, dw, dh)
    local nx, ny, k = math.max(1, math.ceil(w / dw)), math.max(1, math.ceil(h / dh)), 0
    for y = 0, ny - 1 do
        for x = 0, nx - 1 do
            k = k + 1
            r.JS_LICE_ScaledBlit(out, 0, 0, dw, dh, src, x, y, w - nx + 1, h - ny + 1, 1 / k, "COPY")
        end
    end
    if own then r.JS_LICE_DestroyBitmap(own) end
    return out
end

-- Written next to its final place first: a failure never costs the picture that was there.
local function save_png(bmp, path, alpha)
    local tmp = ensure(SHARED) .. "writing.tmp"
    r.JS_LICE_WritePNG(tmp, bmp, alpha == true)
    local data = read(tmp)
    os.remove(tmp)
    if not data or #data < 60 then return nil, "The picture could not be written" end
    ensure(path:match("^(.*[/\\])"))
    if not write(path, data) then return nil, "Could not write to " .. path end
    return path
end

-- width: 500, or 0 for the size it has.
local function save_wide(bmp, w, h, path, width, only_smaller)
    if width == 0 or width == w or (only_smaller and w <= width) then return save_png(bmp, path) end
    local out = scaled(bmp, w, h, width, math.max(1, math.floor(h * width / w)))
    local ok, why = save_png(out, path)
    r.JS_LICE_DestroyBitmap(out)
    return ok, why
end

-- 128 x 128, the whole picture in it, what is left over is see-through.
local function save_icon(bmp, w, h, path)
    local f = 128 / math.max(w, h)
    local dw, dh = math.max(1, math.floor(w * f + 0.5)), math.max(1, math.floor(h * f + 0.5))
    local x, y = (128 - dw) // 2, (128 - dh) // 2
    local small = scaled(bmp, w, h, dw, dh)
    local out = r.JS_LICE_CreateBitmap(true, 128, 128)
    r.JS_LICE_Clear(out, 0)
    r.JS_LICE_Blit(out, x, y, small, 0, 0, dw, dh, 1, "COPY")
    -- Windows leaves the alpha at 0, a picture from a file has 255: make both 255
    r.JS_LICE_FillRect(out, x, y, dw, dh, 0xFF000000, 1, "ADD")
    r.JS_LICE_DestroyBitmap(small)
    local ok, why = save_png(out, path, true)
    r.JS_LICE_DestroyBitmap(out)
    return ok, why
end

local function load_picture(path)
    local f = path:lower():match("%.jpe?g$") and r.JS_LICE_LoadJPG or r.JS_LICE_LoadPNG
    local bmp = f and f(path)
    if not bmp then return nil end
    return bmp, r.JS_LICE_GetWidth(bmp), r.JS_LICE_GetHeight(bmp)
end

local function client(hwnd)
    local ok, l, t, rr, b = r.JS_Window_GetClientRect(hwnd)
    if not ok then return nil end
    return l, t, rr - l, MAC and t - b or b - t
end

local function mac_shot(x, y, w, h)
    if M.to_native then x, y = M.to_native(x, y) end
    local tmp = ensure(SHARED) .. "screen.tmp.png"
    os.remove(tmp)
    os.execute(('screencapture -x -R %d,%d,%d,%d -t png "%s"'):format(x, y, w, h, tmp))
    local bmp, bw, bh = load_picture(tmp)
    os.remove(tmp)
    if not bmp then return nil, "macOS gave no picture. Allow REAPER under Screen Recording in System Settings" end
    return bmp, bw, bh
end

-- A rectangle of the screen, or of a window (x and y are then counted from its corner).
local function blit(dc, x, y, w, h)
    local bmp = r.JS_LICE_CreateBitmap(true, w, h)
    r.JS_GDI_Blit(r.JS_LICE_GetDC(bmp), 0, 0, dc, x, y, w, h)
    return bmp
end

local function from_window(hwnd, x, y, w, h)
    local dc = r.JS_GDI_GetClientDC(hwnd)
    if not dc then return nil end
    local bmp = blit(dc, x, y, w, h)
    r.JS_GDI_ReleaseDC(hwnd, dc)
    if is_blank(bmp, w, h) then r.JS_LICE_DestroyBitmap(bmp) return nil end
    return bmp
end

local function from_screen(x, y, w, h)
    local dc = r.JS_GDI_GetScreenDC and r.JS_GDI_GetScreenDC()
    if not dc then return nil end
    local bmp = blit(dc, x, y, w, h)
    r.JS_GDI_ReleaseDC(nil, dc)
    if is_blank(bmp, w, h) then r.JS_LICE_DestroyBitmap(bmp) return nil end
    return bmp
end

-- The inside of a window, less `top` and `bottom` pixels. source "window" asks the window
-- itself and "screen" reads what is on the screen; when one gives nothing the other is
-- tried. Answers bitmap, width, height (destroy it yourself), or nil and the reason.
local function grab(hwnd, source, left, top, bottom)
    local x, y, w, h = client(hwnd)
    if not x then return nil, "The window has gone" end
    if MAC then return mac_shot(x, y, w, h) end
    left, top = left or 0, top or 0
    w, h = w - left, h - top - (bottom or 0)
    if w < 8 or h < 8 then return nil, "The window is too small" end
    local bmp
    if source == "screen" then
        bmp = from_screen(x + left, y + top, w, h) or from_window(hwnd, left, top, w, h)
    else
        bmp = from_window(hwnd, left, top, w, h) or from_screen(x + left, y + top, w, h)
    end
    if not bmp then return nil, "The window stayed blank" end
    return bmp, w, h
end

-- ---------------------------------------------------------------------------
-- Plugins that took REAPER down
-- ---------------------------------------------------------------------------
-- The plugin that is being photographed is written down first. When REAPER starts again
-- and the note is still there, that plugin was the last thing that happened.

local PENDING, CRASHED = SHARED .. "in progress.txt", SHARED .. "crashed plugins.txt"
local crashed

function M.crashed()
    if crashed then return crashed end
    crashed = {}
    for line in (read(CRASHED) or ""):gmatch("[^\r\n]+") do crashed[line] = true end
    return crashed
end

local function store_crashed()
    local names = {}
    for name in pairs(M.crashed()) do names[#names + 1] = name end
    table.sort(names)
    if #names == 0 then os.remove(CRASHED) else write(ensure(SHARED) .. "crashed plugins.txt", table.concat(names, "\n") .. "\n") end
end

-- Once at the start of a script: the name of the plugin that crashed REAPER, or nil.
function M.check_crash()
    local name = read(PENDING)
    if not name or r.GetExtState(EXT, "busy") ~= "" then return nil end
    os.remove(PENDING)
    name = name:match("^[^\r\n]+")
    if name then M.crashed()[name] = true store_crashed() end
    return name
end

-- Not skipped any longer.
function M.forgive(name)
    if M.crashed()[name] then M.crashed()[name] = nil store_crashed() end
end

-- ---------------------------------------------------------------------------
-- A run
-- ---------------------------------------------------------------------------

local function top_windows()
    local out = {}
    if not r.JS_Window_ListAllTop then return out end
    local _, list = r.JS_Window_ListAllTop()
    for a in (list or ""):gmatch("[^,]+") do
        local hwnd = r.JS_Window_HandleFromAddress(tonumber(a))
        if hwnd then out[#out + 1] = hwnd end
    end
    return out
end

-- The plugins are loaded in a project tab of their own, in the background: the project you
-- work in gets no track, no undo step and is not marked as changed.
local bench = {}

local function open_bench()
    bench.home = r.EnumProjects(-1)
    r.PreventUIRefresh(1)
    r.Main_OnCommand(41929, 0) -- New project tab (ignore default template)
    local tab = r.EnumProjects(-1)
    if tab ~= bench.home then
        bench.tab = tab
        r.InsertTrackInProject(tab, 0, 0)
        bench.track = r.GetTrack(tab, 0)
        if bench.track then r.SetMediaTrackInfo_Value(bench.track, "B_MAINSEND", 0) end
        r.SelectProjectInstance(bench.home)
    end
    r.PreventUIRefresh(-1)
    return bench.track ~= nil
end

local function bench_ok()
    return bench.tab and r.ValidatePtr(bench.tab, "ReaProject*") and r.ValidatePtr2(bench.tab, bench.track, "MediaTrack*")
end

local function close_bench()
    if bench_ok() and r.CountTracks(bench.tab) == 1 then
        local back = r.EnumProjects(-1)
        if back == bench.tab then back = bench.home end
        r.PreventUIRefresh(1)
        r.SelectProjectInstance(bench.tab)
        if r.EnumProjects(-1) == bench.tab then
            -- An empty project over it, or REAPER asks whether to save the tab.
            local empty = ensure(SHARED) .. "empty.rpp"
            r.DeleteTrack(bench.track)
            write(empty, '<REAPER_PROJECT 0.1 "7.0" 1\n>\n')
            r.Main_openProject("noprompt:template:" .. empty)
            os.remove(empty)
            r.Main_OnCommand(40860, 0) -- Close current project tab
        end
        if r.ValidatePtr(back, "ReaProject*") then r.SelectProjectInstance(back) end
        r.PreventUIRefresh(-1)
    end
    bench = {}
end

local Run = {}
Run.__index = Run

local function snapshot()
    local seen = {}
    for _, hwnd in ipairs(top_windows()) do seen[r.JS_Window_AddressFromHandle(hwnd)] = true end
    return seen
end

-- The window of a plugin. A 32 bit plugin has a window in another program, which REAPER
-- does not know: then the window that appeared after it was opened is taken.
local function plugin_window(track, fx, name, before)
    local hwnd = r.TrackFX_GetFloatingWindow(track, fx)
    if hwnd or MAC or not before then return hwnd end
    local core = name:gsub("^%w+:%s*", ""):gsub("%s*%(.*$", ""):lower()
    local main, found, only, count = r.GetMainHwnd(), nil, nil, 0
    for _, w in ipairs(top_windows()) do
        if w ~= main and not before[r.JS_Window_AddressFromHandle(w)] and r.JS_Window_IsVisible(w)
            and not (r.JS_Window_GetClassName(w) or ""):find("^reaper_imgui") then
            local _, l, t, rr, b = r.JS_Window_GetClientRect(w)
            if rr - l >= 64 and b - t >= 32 then
                if core ~= "" and (r.JS_Window_GetTitle(w) or ""):lower():find(core, 1, true) then found = w break end
                only, count = w, count + 1
            end
        end
    end
    found = found or (count == 1 and only) or nil
    if found and r.JS_Window_SetForeground then r.JS_Window_SetForeground(found) end
    return found
end

local function sleep(seconds)
    local start = r.time_precise()
    repeat coroutine.yield() until r.time_precise() - start >= seconds
end

local function store(self, item, bmp, w, h)
    local base = M.file_name(item.name) .. ".png"
    if self.want.shot then
        local path, why = save_wide(bmp, w, h, (self.shots_folder or M.folder("shots")) .. base, self.size)
        if not path then return false, why end
        note("shots", item.name, path)
        item.shot_path = path
    end
    if self.want.icon then
        local path, why = save_icon(bmp, w, h, M.folder("icons") .. base)
        if not path then return false, why end
        note("icons", item.name, path)
        item.icon_path = path
    end
    return true
end

-- Waits for the window to be drawn and takes its picture. The wait asked for is the least;
-- after that it is looked at every 0.25 s, and must look drawn twice in a row. Slow
-- instruments get 8 seconds, or twice the wait.
local function photograph(self, item, track, fx, before)
    local crop, start, drawn = self.crop or M.settings(), r.time_precise(), false
    local bottom = item.name:find("^JS") and 0 or crop.bottom
    local longest = math.max(8, self.wait * 2)
    local ara = r.TrackFX_GetNamedConfigParm(track, fx, "ARA")
    sleep(self.wait)
    -- The caller takes the picture (a part of the screen, chosen by hand). It is asked
    -- every defer, and answers nil until it has one; false, reason when it was called off.
    local function by_hand(hwnd)
        if hwnd and r.JS_Window_SetForeground then r.JS_Window_SetForeground(hwnd) end
        sleep(0.15)
        while true do
            local bmp, w, h = self.by_hand(item)
            if bmp then
                local ok, why = store(self, item, bmp, w, h)
                r.JS_LICE_DestroyBitmap(bmp)
                return ok, why
            elseif bmp == false then return false, w end
            coroutine.yield()
        end
    end
    while true do
        if not r.ValidatePtr2(item.track and 0 or bench.tab, track, "MediaTrack*") then return false, "The track has gone" end
        local hwnd = plugin_window(track, fx, item.name, before)
        local late = r.time_precise() - start >= longest
        if self.by_hand and late then return by_hand(hwnd) end
        if hwnd then
            if self.source == "screen" and not item.raised and r.JS_Window_SetForeground then
                item.raised = true
                r.JS_Window_SetForeground(hwnd)
                sleep(0.15)
            end
            local bmp, w, h = grab(hwnd, self.source, crop.srcx, crop.srcy, bottom)
            if bmp and self.by_hand and (drawn or ara or MAC) then
                r.JS_LICE_DestroyBitmap(bmp)
                return by_hand(hwnd)
            end
            if bmp and (drawn or ara or late or MAC) then
                local ok, why = store(self, item, bmp, w, h)
                r.JS_LICE_DestroyBitmap(bmp)
                return ok, why
            end
            if bmp then r.JS_LICE_DestroyBitmap(bmp) end
            drawn = bmp ~= nil
            if late then return false, w or "The window stayed blank" end
        elseif late then
            return false, "It has no window of its own"
        end
        sleep(0.25)
    end
end

local function take_loaded(self, item)
    if not r.ValidatePtr2(0, item.track, "MediaTrack*") or r.TrackFX_GetFXGUID(item.track, item.fx) ~= item.guid then
        return false, "It is no longer on this track"
    end
    if r.TrackFX_GetOffline(item.track, item.fx) then return false, "It is offline" end
    local before = snapshot()
    if not r.TrackFX_GetFloatingWindow(item.track, item.fx) then
        r.TrackFX_Show(item.track, item.fx, 3)
        self.opened = item
    end
    return photograph(self, item, item.track, item.fx, before)
end

local function close_opened(self)
    local item = self.opened
    self.opened = nil
    if item and r.ValidatePtr2(0, item.track, "MediaTrack*") and r.TrackFX_GetFXGUID(item.track, item.fx) == item.guid then
        r.TrackFX_Show(item.track, item.fx, 2)
    end
end

local function take_installed(self, item)
    if not bench_ok() then
        bench = {}
        if not open_bench() then return false, "REAPER opened no project tab to load it in" end
    end
    write(ensure(SHARED) .. "in progress.txt", item.name)
    r.SetExtState(EXT, "busy", "1", false)
    local before = snapshot()
    local fx = r.TrackFX_AddByName(bench.track, item.name, false, -1)
    if fx < 0 then return false, "REAPER could not load it" end
    r.TrackFX_Show(bench.track, fx, 3)
    return photograph(self, item, bench.track, fx, before)
end

local function clear_bench()
    if bench_ok() then
        for fx = r.TrackFX_GetCount(bench.track) - 1, 0, -1 do
            r.TrackFX_Show(bench.track, fx, 2)
            r.TrackFX_Delete(bench.track, fx)
        end
    end
    os.remove(PENDING)
    r.DeleteExtState(EXT, "busy", false)
end

local function one(self, item)
    if M.missing() then return false, "js_ReaScriptAPI is not installed" end
    -- Only an icon, and there is a picture already: no need to load the plugin.
    if self.want.icon and not self.want.shot and not self.by_hand and not self.fresh then
        local path = M.find(item.name, true)
        local bmp, w, h
        if path then bmp, w, h = load_picture(path) end
        if bmp then
            local ok, why = store(self, item, bmp, w, h)
            r.JS_LICE_DestroyBitmap(bmp)
            coroutine.yield()
            return ok, why
        end
    end
    if item.track then return take_loaded(self, item) end
    if M.crashed()[item.name] and not self.force then return false, "Skipped: it crashed REAPER before" end
    -- Its VST3 or CLAP twin got a picture earlier in this run.
    if item.was_missing and not self.by_hand and self.want.shot and not self.want.icon and M.find(item.name, true) then return true end
    return take_installed(self, item)
end

-- Makes pictures for `items`: { name = REAPER's full plugin name }, and for a plugin that
-- is on a track also track, fx and guid (nothing is loaded then).
-- opts: shot, icon (what to make), size (500, or 0: as it is), source ("window"/"screen"),
-- wait (seconds), force (also what crashed before), on_item(item, "now"/"ok"/"bad", reason),
-- by_hand(item): takes the picture itself once the plugin is open (see photograph),
-- crop { srcx, srcy, bottom } (else M.settings), shots_folder (else M.folder),
-- fresh (an icon is not made from the screenshot that is there), keep (leaves the project
-- tab open for the next run; M.release closes it).
-- Call :tick() every defer until it answers true; :stop() ends it, also from atexit.
function M.run(items, opts)
    local self = setmetatable({ items = items, i = 0, ok = 0, bad = 0, want = { shot = opts.shot, icon = opts.icon }, size = opts.size or 500,
        source = opts.source or "window", wait = opts.wait or 0.5, force = opts.force, by_hand = opts.by_hand,
        crop = opts.crop, shots_folder = opts.shots_folder, fresh = opts.fresh, keep = opts.keep, tell = opts.on_item or function() end }, Run)
    for _, item in ipairs(items) do item.was_missing = opts.shot and not item.track and not M.find(item.name, true) or nil end
    self.co = coroutine.create(function()
        for i, item in ipairs(items) do
            self.i, self.item = i, item
            self.tell(item, "now")
            coroutine.yield()
            local fine, ok, why = pcall(one, self, item)
            if not fine then ok, why = false, "Error: " .. tostring(ok):gsub("^.-:%d+: ", "") end
            close_opened(self)
            clear_bench()
            if fine and ok and self.force and M.crashed()[item.name] then M.crashed()[item.name] = nil store_crashed() end
            self[ok and "ok" or "bad"] = self[ok and "ok" or "bad"] + 1
            self.tell(item, ok and "ok" or "bad", why)
            coroutine.yield() -- one frame for REAPER to close the window
        end
    end)
    return self
end

function Run:tick()
    if self.finished then return true end
    local ok, err = coroutine.resume(self.co)
    if not ok then self.error = err end
    if not ok or coroutine.status(self.co) == "dead" then self:stop() end
    return self.finished == true
end

function Run:stop()
    if self.finished then return end
    self.finished = true
    self.stopped = coroutine.status(self.co) ~= "dead" or self.error ~= nil
    close_opened(self)
    clear_bench()
    if not self.keep then close_bench() end
end

function M.release() close_bench() end

-- Pictures for a script that asks for them one by one. They wait for each other, share one
-- project tab, and need no tick. opts as for M.run; done(ok, reason, item) comes later.
local queue, current, idle_since = {}, nil, nil

local function pump()
    if current then
        if current.job:tick() then
            local c = current
            current, idle_since = nil, r.time_precise()
            if c.done then
                local fine, err = pcall(c.done, c.ok, c.why or c.job.error, c.item)
                if not fine then r.ShowConsoleMsg("TK Screenshots: " .. tostring(err) .. "\n") end
            end
        end
    elseif queue[1] then
        current = table.remove(queue, 1)
        local c = current
        c.opts.keep = true
        c.opts.on_item = function(_, state, why) if state ~= "now" then c.ok, c.why = state == "ok", why end end
        c.ok = false
        c.job = M.run({ c.item }, c.opts)
    elseif r.time_precise() - idle_since > 1 then
        idle_since = nil
        close_bench()
        return
    end
    r.defer(pump)
end

function M.shoot(item, opts, done)
    queue[#queue + 1] = { item = item, opts = opts, done = done }
    if not idle_since then idle_since = r.time_precise() r.defer(pump) end
end

-- From atexit: drops what waits, and takes away what is open.
function M.stop_shooting()
    queue = {}
    if current then current.job:stop() current = nil end
    close_bench()
end

-- ---------------------------------------------------------------------------
-- A track's plugins, and its icon
-- ---------------------------------------------------------------------------

-- The plugins on a track, containers opened: items for M.run.
function M.track_fx(track)
    local out = {}
    local function parm(fx, key) local ok, v = r.TrackFX_GetNamedConfigParm(track, fx, key) return ok and v or "" end
    local function add(fx, depth)
        local n = tonumber(parm(fx, "container_count"))
        if n then
            for i = 0, n - 1 do
                local child = tonumber(parm(fx, "container_item." .. i))
                if child and depth < 8 then add(child, depth + 1) end
            end
            return
        end
        local name = parm(fx, "fx_name")
        if name == "" then name = select(2, r.TrackFX_GetFXName(track, fx, "")) end
        out[#out + 1] = { name = name, track = track, fx = fx, guid = r.TrackFX_GetFXGUID(track, fx) }
    end
    for fx = 0, r.TrackFX_GetCount(track) - 1 do add(fx, 0) end
    return out
end

function M.set_track_icon(track, path)
    r.Undo_BeginBlock()
    r.GetSetMediaTrackInfo_String(track, "P_ICON", path, true)
    r.Undo_EndBlock("Set track icon", 1)
end

-- A picture from a file as this plugin's screenshot and/or icon.
function M.use_file(name, path, opts)
    local bmp, w, h = load_picture(path)
    if not bmp then return false, "This picture could not be read. Use a PNG or JPG file" end
    local ok, why = store({ want = { shot = opts.shot, icon = opts.icon }, size = opts.size or 500 }, { name = name }, bmp, w, h)
    r.JS_LICE_DestroyBitmap(bmp)
    return ok, why
end

-- ---------------------------------------------------------------------------
-- Windows and the screen
-- ---------------------------------------------------------------------------

-- REAPER, the whole screen and the open windows of scripts and plugins:
-- { kind = "reaper"/"screen"/"window", title, hwnd, w, h }
function M.windows()
    local main = r.GetMainHwnd()
    local _, _, w, h = client(main)
    local out = { { kind = "reaper", title = "REAPER", hwnd = main, w = w, h = h } }
    local x1, y1, x2, y2 = M.screen_rect()
    out[2] = { kind = "screen", title = "Whole screen", hwnd = main, w = x2 - x1, h = math.abs(y2 - y1) }
    local more = {}
    for _, hwnd in ipairs(top_windows()) do
        local title = hwnd ~= main and r.JS_Window_IsVisible(hwnd) and r.JS_Window_GetTitle(hwnd) or ""
        local class = title and r.JS_Window_GetClassName(hwnd) or ""
        if title == "" and class:find("gfx") and r.JS_Window_IsVisible(hwnd) then title = "Script window" end
        if title ~= "" then
            local owner = r.JS_Window_GetRelated and r.JS_Window_GetRelated(hwnd, "OWNER")
            local _, _, ww, wh = client(hwnd)
            if (owner == main or class:lower():find("reaper") or MAC) and ww and ww > 40 and wh > 24 then
                more[#more + 1] = { kind = "window", title = title, hwnd = hwnd, w = ww, h = wh }
            end
        end
    end
    table.sort(more, function(a, b) return a.title:lower() < b.title:lower() end)
    for _, win in ipairs(more) do out[#out + 1] = win end
    return out
end

-- The monitor REAPER is on.
function M.screen_rect()
    local _, l, t, rr, b = r.JS_Window_GetRect(r.GetMainHwnd())
    return r.my_getViewport(0, 0, 0, 0, l, t, rr, b, false)
end

-- What M.windows listed, as a bitmap (destroy it yourself), width, height; or nil, reason.
-- `quick` is for a preview: the window itself, without bringing anything to the front.
function M.take(win, quick)
    if win.kind ~= "screen" and not r.ValidatePtr(win.hwnd, "HWND") then return nil, "This window has been closed" end
    if quick then
        if win.kind == "screen" or MAC then return nil, "No preview" end
        local x, _, w, h = client(win.hwnd)
        local bmp = x and w > 8 and h > 8 and from_window(win.hwnd, 0, 0, w, h)
        if not bmp then return nil, "No preview" end
        r.JS_LICE_FillRect(bmp, 0, 0, w, h, 0xFF000000, 1, "ADD") -- opaque, for ImGui_CreateImageFromLICE
        return bmp, w, h
    end
    if win.kind == "window" then return grab(win.hwnd, "screen") end
    local x1, y1, x2, y2 = M.screen_rect()
    if win.kind == "reaper" then
        -- With the title bar, without the invisible border around it.
        local cx, _, cw = client(win.hwnd)
        local _, _, wt, _, wb = r.JS_Window_GetRect(win.hwnd)
        local _, cy, _, ch = client(win.hwnd)
        if MAC then return mac_shot(cx, wt, cw, math.abs(wt - wb)) end
        local l, t, rr, b = math.max(x1, cx), math.max(y1, wt), math.min(x2, cx + cw), math.min(y2, cy + ch)
        local bmp = rr - l > 8 and b - t > 8 and from_screen(l, t, rr - l, b - t)
        if bmp then return bmp, rr - l, b - t end
        return grab(win.hwnd, "window")
    end
    if MAC then return mac_shot(x1, math.max(y1, y2), x2 - x1, math.abs(y2 - y1)) end
    local bmp = from_screen(x1, y1, x2 - x1, y2 - y1)
    if not bmp then return nil, "The screen stayed blank" end
    return bmp, x2 - x1, y2 - y1
end

-- The monitor under the mouse: { x, y = its top left, w, h, down } in screen coordinates;
-- down is -1 on macOS, where y counts upwards.
function M.mouse_monitor()
    local mx, my = r.GetMousePosition()
    local x1, y1, x2, y2 = r.my_getViewport(0, 0, 0, 0, mx, my, mx + 1, my + 1, false)
    return { x = x1, y = MAC and math.max(y1, y2) or math.min(y1, y2), w = x2 - x1, h = math.abs(y2 - y1), down = MAC and -1 or 1 }
end

-- A part of the screen, area = { x, y, w, h } as above: bitmap, width, height; or nil, reason.
function M.take_area(area)
    if MAC then return mac_shot(area.x, area.y, area.w, area.h) end
    local bmp = from_screen(area.x, area.y, area.w, area.h)
    if not bmp then return nil, "There is nothing to see in this part of the screen" end
    r.JS_LICE_FillRect(bmp, 0, 0, area.w, area.h, 0xFF000000, 1, "ADD") -- opaque, for ImGui_CreateImageFromLICE
    return bmp, area.w, area.h
end

-- A part of a bitmap, as a new one.
function M.crop(bmp, x, y, w, h)
    local out = r.JS_LICE_CreateBitmap(true, w, h)
    r.JS_LICE_Blit(out, 0, 0, bmp, x, y, w, h, 1, "COPY")
    return out, w, h
end

-- kind "pictures" gets the date and time in its name, "thumbs" the title of the window.
function M.save(bmp, w, h, kind, title, width)
    local name = M.file_name(title):match("^%s*(.-)%s*$")
    if kind == "pictures" then name = name .. " " .. os.date("%Y-%m-%d %H-%M-%S") end
    return save_wide(bmp, w, h, M.folder(kind) .. name .. ".png", width or 0, true)
end

-- A window as script thumbnail: done(path) or done(nil, reason). A window drawn by the
-- graphics card has nothing to read; that one is put on top and read from the screen, so
-- the answer comes a moment later.
function M.shoot_window(hwnd, title, done)
    if M.missing() then return done(nil, "js_ReaScriptAPI is not installed") end
    if not r.ValidatePtr(hwnd, "HWND") then return done(nil, "This window has been closed") end
    local function finish(bmp, w, h)
        if not bmp then return done(nil, w) end
        local path, why = M.save(bmp, w, h, "thumbs", title, 0)
        r.JS_LICE_DestroyBitmap(bmp)
        done(path, why)
    end
    local x, _, w, h = client(hwnd)
    if not x or w < 8 or h < 8 then return done(nil, "The window is too small") end
    -- With OpenGL a ReaImGui window answers with what is behind it.
    local drawn_by_card = (r.JS_Window_GetClassName(hwnd) or ""):find("^reaper_imgui")
    local bmp = not MAC and not drawn_by_card and from_window(hwnd, 0, 0, w, h)
    if bmp then return finish(bmp, w, h) end
    if r.JS_Window_SetZOrder then r.JS_Window_SetZOrder(hwnd, "TOP") end
    local start = r.time_precise()
    local function wait()
        if r.time_precise() - start < 0.3 then return r.defer(wait) end
        if not r.ValidatePtr(hwnd, "HWND") then return done(nil, "This window has been closed") end
        finish(grab(hwnd, "screen"))
    end
    r.defer(wait)
end

-- ---------------------------------------------------------------------------
-- Moving the pictures of the old folders to the shared one
-- ---------------------------------------------------------------------------
-- Only when the user asks for it. A file is never written over: when a name is in both
-- places, the newest stays and the other goes to Shared/Duplicates. Track icons are copied,
-- because projects keep the full path of theirs.

local OLD_THUMBS = { ROOT .. "FX" .. SEP .. "ScriptThumbnails" .. SEP, ROOT .. "TK Workbench" .. SEP .. "ScriptThumbnails" .. SEP }
local DUPLICATES = SHARED .. "Duplicates" .. SEP

local function pictures_in(dir)
    local list, i = {}, 0
    r.EnumerateFiles(dir, -1)
    while true do
        local name = r.EnumerateFiles(dir, i)
        if not name then return list end
        local ext = name:lower():match("%.(%w+)$")
        if ext == "png" or ext == "jpg" or ext == "jpeg" or ext == "bmp" then list[#list + 1] = name end
        i = i + 1
    end
end

local function size_of(path)
    local f = io.open(path, "rb")
    if not f then return nil end
    local size = f:seek("end")
    f:close()
    return size
end

local function same_file(a, b) return size_of(a) == size_of(b) and read(a) == read(b) end

local function copy_file(from, to)
    local data = read(from)
    if not data then return false, "it could not be read" end
    if size_of(to) then return false, "the name is taken" end
    if write(to, data) and read(to) == data then return true end
    os.remove(to)
    return false, "it could not be written"
end

local function move_file(from, to)
    local size = size_of(from)
    if not size then return false, "it could not be read" end
    if size_of(to) then return false, "the name is taken" end
    if os.rename(from, to) then
        if size_of(to) == size then return true end
        return false, "it is not complete"
    end
    -- Another disk, or a file that is in use
    local ok, why = copy_file(from, to)
    if not ok then return false, why end
    os.remove(from)
    if size_of(from) then
        os.remove(to)
        return false, "it is in use"
    end
    return true
end

local function modified(path)
    if not r.JS_File_Stat then return "" end
    local ok, _, _, time = r.JS_File_Stat(path)
    return ok == 0 and time or ""
end

-- A free place in Duplicates for this file.
local function spare(sub, name)
    local dir = ensure(DUPLICATES .. sub .. SEP)
    local base, ext = name:match("^(.*)(%.%w+)$")
    local path, n = dir .. name, 1
    while size_of(path) do
        n = n + 1
        path = dir .. base .. " " .. n .. ext
    end
    return path
end

-- Answers "moved", "copied", "same", "double", "kept", or nil and the reason.
local function move_one(it)
    local from, to = it.dir .. it.name, it.to .. it.name
    if not size_of(to) then
        local ok, why = (it.copy and copy_file or move_file)(from, to)
        return ok and (it.copy and "copied" or "moved") or nil, why
    end
    if it.copy then return "kept" end
    if same_file(from, to) then
        os.remove(from)
        if size_of(from) then return nil, "it is in use" end
        return "same"
    end
    local other = spare(it.sub, it.name)
    if modified(from) <= modified(to) then
        local ok, why = move_file(from, other)
        return ok and "double" or nil, why
    end
    local ok, why = move_file(to, other)
    if not ok then return nil, why end
    ok, why = move_file(from, to)
    if not ok then move_file(other, to) return nil, why end
    return "double"
end

local function remove_empty(dir)
    r.EnumerateFiles(dir, -1)
    r.EnumerateSubdirectories(dir, -1)
    if r.EnumerateFiles(dir, 0) or r.EnumerateSubdirectories(dir, 0) then return end
    dir = dir:gsub("[/\\]+$", "")
    if not is_dir(dir) then return end
    -- Neither of these removes a folder that has something in it
    if SEP == "\\" then r.ExecProcess('cmd.exe /c rmdir "' .. dir .. '"', 3000) else os.remove(dir) end
end

local function to_move()
    local list = {}
    local function add(kind, dir, copy)
        for _, name in ipairs(pictures_in(dir)) do
            if not (copy and size_of(SHARED .. NEW[kind] .. SEP .. name)) then
                list[#list + 1] = { kind = kind, dir = dir, name = name, to = SHARED .. NEW[kind] .. SEP, sub = NEW[kind], copy = copy }
            end
        end
    end
    add("shots", OLD.shots)
    for _, dir in ipairs(OLD_THUMBS) do add("thumbs", dir) end
    add("icons", OLD.icons, true)
    return list
end

-- What the old folders still have: { shots =, thumbs =, icons =, total = }, and shared = true
-- when the screenshots already go to the shared folder.
function M.old_pictures()
    local n = { shots = 0, thumbs = 0, icons = 0, total = 0, shared = is_dir(SHARED .. NEW.shots) }
    for _, it in ipairs(to_move()) do n[it.kind], n.total = n[it.kind] + 1, n.total + 1 end
    return n
end

-- The installed TK scripts that do not look in the shared folder yet, by name.
function M.old_scripts()
    local found = {}
    for _, s in ipairs({
        { "TK FX BROWSER", "FX/TK_FX_BROWSER.lua", nil, "SHOTS.moved" },
        { "TK FX BROWSER Mini", "FX/TK_FX_BROWSER Mini.lua", nil, "SHOTS.moved" },
        { "TK Workbench", "TK Workbench/TK_Workbench.lua", "TK Workbench/core/fx_shots.lua", "function M.thumb" },
        { "TK Patchbay Viewer", "FX/TK_Patchbay_Standalone.lua", "FX/TKFXBPatchbay_Standalone.lua", "Shared/Screenshots" },
        { "TK Slot Machine", "FX/TK_Slot_Machine.lua", nil, "screenshot_dirs" },
        { "TK Theme Bit", "TK Theme Bit/TK_Theme_Bit_Devices_Panel.lua", nil, "Shared/Screenshots" },
    }) do
        local main = ROOT .. s[2]:gsub("/", SEP)
        if size_of(main) then
            local text = read(s[3] and ROOT .. s[3]:gsub("/", SEP) or main) or ""
            if not text:find(s[4], 1, true) then found[#found + 1] = s[1] end
        end
    end
    return found
end

-- Moves them. Call job:tick() every frame until it answers true. Then job.count has how many
-- were moved, copied, same (already there), double (one of the two is in Duplicates) and kept,
-- job.failed a list of { name =, why = }. Answers nil and the scripts when some are too old.
function M.move_pictures()
    local old = M.old_scripts()
    if #old > 0 then return nil, old end
    local list = to_move()
    local job = { total = #list, i = 0, failed = {}, count = { moved = 0, copied = 0, same = 0, double = 0, kept = 0 } }
    for _, kind in ipairs({ "shots", "icons", "thumbs" }) do ensure(SHARED .. NEW[kind] .. SEP) end
    if not is_dir(SHARED .. NEW.shots) then
        job.failed[1], job.i = { name = SHARED .. NEW.shots, why = "the folder could not be made" }, job.total
    end
    -- Not finished when REAPER closes: the window goes on with it the next time
    r.SetExtState(EXT, "moving", "1", true)
    function job:tick()
        if self.ready then return true end
        local stop = r.time_precise() + 0.015
        while self.i < self.total do
            self.i = self.i + 1
            local it = list[self.i]
            local ok, what, why = pcall(move_one, it)
            if ok and what then self.count[what] = self.count[what] + 1
            else self.failed[#self.failed + 1] = { name = it.name, why = ok and why or tostring(what) } end
            if r.time_precise() > stop then return false end
        end
        remove_empty(OLD.shots)
        for _, dir in ipairs(OLD_THUMBS) do remove_empty(dir) end
        r.DeleteExtState(EXT, "moving", true)
        index = nil
        local now = tostring(r.time_precise())
        r.SetExtState(EXT, "moved", now, false) -- the open scripts see this and look in the new place
        r.SetExtState(EXT, "rev", now, false)
        self.ready = true
        return true
    end
    return job
end

function M.move_unfinished() return r.GetExtState(EXT, "moving") ~= "" end

-- Where a script thumbnail is now: the path itself, or the one in the shared folder when it
-- was in an old folder and has moved.
function M.thumb(path)
    if type(path) ~= "string" or not path:find("ScriptThumbnails", 1, true) or r.file_exists(path) then return path end
    local new = SHARED .. NEW.thumbs .. SEP .. (path:match("[^/\\]+$") or "")
    return r.file_exists(new) and new or path
end

-- ---------------------------------------------------------------------------
-- The colours of the theme that REAPER has loaded, for windows that follow it
-- ---------------------------------------------------------------------------

local BLACK, WHITE = 0x000000FF, 0xFFFFFFFF
local function mix(a, b, t)
    local out = 0
    for s = 24, 8, -8 do
        local x, y = (a >> s) & 255, (b >> s) & 255
        out = out | (math.floor(x + (y - x) * t + 0.5) << s)
    end
    return out | 255
end
local function luma(c) return (0.299 * ((c >> 24) & 255) + 0.587 * ((c >> 16) & 255) + 0.114 * ((c >> 8) & 255)) / 255 end

-- What TK Theme (and TK Theme Bit) publishes, when that is the theme that is loaded.
local function tk_palette(loaded)
    local f = io.open(r.GetResourcePath() .. "/Data/TK Theme/palette.txt", "rb")
    if not f then return nil end
    local s = f:read("a")
    f:close()
    if (s:match("theme=([^\r\n]*)") or ""):lower() ~= loaded then return nil end
    local p = {}
    for k, hex in s:gmatch("([%w_]+)=#(%x%x%x%x%x%x)") do p[k] = tonumber(hex, 16) << 8 | 255 end
    if not (p.panel and p.base and p.raised and p.glass and p.text and p.accent) then return nil end
    p.ink, p.light = p.ink or p.text, s:match("mode=(%a+)") == "light"
    return p
end

-- Any other theme: its window and text colours. Themes leave a lot unset or unreadable
-- (nobody sees some of these colours in REAPER), so each one has to earn its place.
local function reaper_palette()
    local function get(name)
        local v = r.GetThemeColor(name, 0)
        if v < 0 then return nil end
        local cr, cg, cb = r.ColorFromNative(v)
        return cr << 24 | cg << 16 | cb << 8 | 255
    end
    local panel = get("col_main_bg2") or get("col_main_bg") or 0x333333FF
    local light = luma(panel) > 0.5
    local ink = light and BLACK or WHITE
    -- Nearly white: nothing can be lighter, so the window is toned down and fields are darker.
    local white = luma(panel) > 0.85
    if luma(panel) > 0.93 then panel = mix(panel, BLACK, 0.07) end
    local p = { light = light, ink = ink, panel = panel, base = mix(panel, ink, 0.04), raised = mix(panel, ink, light and 0.05 or 0.09) }
    p.text = get("col_main_text2") or get("col_main_text") or ink
    if math.abs(luma(p.text) - luma(panel)) < 0.56 then p.text = mix(panel, ink, 0.86) end
    p.soft = mix(p.text, panel, 0.22)
    p.glass = get("genlist_bg")
    local step = p.glass and (luma(p.glass) - luma(panel)) * (light and 1 or -1) or -1 -- lighter in a light theme, darker in a dark one
    if white then p.glass = mix(panel, BLACK, 0.09)
    elseif step < 0.015 or step > 0.25 then p.glass = mix(panel, light and WHITE or BLACK, light and 0.5 or 0.28) end
    for _, name in ipairs({ "genlist_selbg", "docker_selface", "col_seltrack", "col_tl_bgsel", "marker", "region", "playcursor_color" }) do
        local c = get(name)
        if c then
            local cr, cg, cb = (c >> 24) & 255, (c >> 16) & 255, (c >> 8) & 255
            if math.max(cr, cg, cb) - math.min(cr, cg, cb) > 50 and math.abs(luma(c) - luma(panel)) > 0.12 then p.accent = c break end
        end
    end
    p.accent = p.accent or 0xF0A43AFF
    if math.abs(luma(p.accent) - luma(panel)) < 0.25 then p.accent = mix(p.accent, ink, 0.25) end
    return p
end

-- By role, as 0xRRGGBBAA: panel, base, raised, glass, ink, text, soft, accent, and from TK
-- Theme also warn and danger; light = true/false. key changes when any of them does. Call it
-- as often as you like: the theme is looked at twice a second.
local palette, palette_at
function M.theme_palette()
    local now = r.time_precise()
    if palette and now - palette_at < 0.5 then return palette end
    palette_at = now
    local loaded = (r.GetLastColorThemeFile() or ""):match("([^/\\]*)$"):gsub("%.%w+$", ""):lower()
    local p = tk_palette(loaded) or reaper_palette()
    local key = {}
    for role, c in pairs(p) do key[#key + 1] = role .. "=" .. tostring(c) end
    table.sort(key)
    p.key = table.concat(key, ",")
    if not palette or palette.key ~= p.key then palette = p end
    return palette
end

return M
