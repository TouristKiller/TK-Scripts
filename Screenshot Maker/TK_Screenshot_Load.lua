-- Starts the shared screenshot engine and its window. Every package that uses them ships
-- this file and its own copy of the shared files; the newest copy goes to
-- "TK Scripts/Shared" and that one runs. When it cannot, the package's own copy does.
--
--   local shots = dofile(folder .. "TK_Screenshot_Load.lua")(folder)
--   shots.engine                       the engine (TK_Screenshot_Engine.lua)
--   shots.window()                     the window (TK_Screenshot_Window.lua)

local r = reaper
local SEP = package.config:sub(1, 1)

local function read(path)
    local f = io.open(path, "rb")
    if not f then return nil end
    local s = f:read("a")
    f:close()
    return s
end

local function version(text) return text and tonumber(text:match("VERSION%s*=%s*(%d+)")) or 0 end

local function put(path, data)
    local f = io.open(path, "wb")
    if not f then return false end
    f:write(data)
    f:close()
    return read(path) == data
end

return function(own)
    local shared = r.GetResourcePath() .. SEP .. "Scripts" .. SEP .. "TK Scripts" .. SEP .. "Shared" .. SEP

    local function load_newest(name)
        local mine, theirs = read(own .. name), read(shared .. name)
        if mine and version(mine) > version(theirs) and load(mine, "@" .. name) then
            r.RecursiveCreateDirectory((shared:gsub("[/\\]$", "")), 0)
            put(shared .. name, mine)
        end
        for _, dir in ipairs({ shared, own }) do
            local text = read(dir .. name)
            local chunk = text and load(text, "@" .. dir .. name)
            if chunk then
                local ok, result = pcall(chunk, dir)
                if ok and result then return result, dir end
            end
        end
        error("TK Screenshots: " .. name .. " could not be loaded")
    end

    local shots = {}
    shots.engine = load_newest("TK_Screenshot_Engine.lua")
    function shots.window()
        r.RecursiveCreateDirectory(shared .. "fonts", 0)
        for _, font in ipairs({ "BarlowSemiCondensed-Medium-TKFXB.ttf", "BarlowSemiCondensed-SemiBold-TKFXB.ttf", "OFL-Barlow.txt" }) do
            if not r.file_exists(shared .. "fonts" .. SEP .. font) then
                local data = read(own .. "fonts" .. SEP .. font)
                if data then put(shared .. "fonts" .. SEP .. font, data) end
            end
        end
        local window, dir = load_newest("TK_Screenshot_Window.lua")
        return window(shots.engine, dir)
    end
    return shots
end
