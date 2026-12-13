-- @description TK Automation Item Manager (AIM)
-- @version 0.2.1
-- @author TouristKiller
-- @about
--   Automation Item Manager with visual previews and ReaCurve integration
-- @changelog:
--   v0.2.1
--   + Replace selected item: select an automation item in REAPER, click a pattern, and that item gets the curve. Its place and length stay, a looped item gets the pattern in every repeat, and one undo brings the old curve back. With nothing selected a click places a new item at the edit cursor as before, and dragging always places a new one. The line above the buttons tells when a click will replace something, and you can switch it off in the settings. Requested by Vagelis
--   + Pooled copies of the item change along, and the message tells how many.
--   + Changed: an item you just placed is no longer left selected, so the next click does not replace it. Save, Edges, Pool and Unpool still work on it when nothing else is selected.

-- THANX TO MPL FOR ALL THE THINGS HE DOES FOR THE REAPER COMMUNITY!! (I Used code inspired by MPL to do the conversions)
-- ScaleConverter logic inspired by sailok's ReaCurve Suite (EnvConvert/ScaleConverter)
-------------------------------------------------------------------------------------------------------
local r = reaper
local script_name = "TK AIM"

if not r.ImGui_CreateContext then
    r.ShowMessageBox("ReaImGui extension required.", "Missing Extension", 0)
    return
end

local script_path = debug.getinfo(1, "S").source:match("@?(.*[/\\])")
package.path = script_path .. "?.lua;" .. package.path

local json_ok, json = pcall(require, "json_aim")
if not json_ok then
    json = {
        encode = function(t) return "" end,
        decode = function(s) return {} end
    }
end

local ctx = r.ImGui_CreateContext(script_name, r.ImGui_ConfigFlags_DockingEnable())
local automation_items = {}
local startup_warnings = {}

function ValidateContext()

    if not ctx or not r.ImGui_ValidatePtr(ctx, 'ImGui_Context*') then
        ctx = r.ImGui_CreateContext(script_name, r.ImGui_ConfigFlags_DockingEnable())
    end
    return ctx
end

function VF_CheckReaperVrs(rvrs, showmsg) 
    local vrs_num = r.GetAppVersion()
    vrs_num = tonumber(vrs_num:match('[%d%.]+'))
    if rvrs > vrs_num then 
    if showmsg then SetFooterMessage('Update REAPER to newer version ('..rvrs..' or newer)') end
        return
    else
        return true
    end
end
local cache_file = script_path .. "automation_cache.json"
local settings_file = script_path .. "automation_settings.json"
local automation_folder = r.GetResourcePath() .. "/AutomationItems"
local automation_folder_exists = false

local preview_width = 120
local preview_height = 60
local GRID_GAP = 8
local ITEM_SIZE_MIN, ITEM_SIZE_MAX = 50, 240
local item_size = preview_width  -- smallest item width; items grow to fill the row
local show_item_info = true

local enable_loop = false
local show_lines_only = false  
local move_edit_cursor = false
local use_time_selection = true
local show_tooltips = true
local always_on_top = false
local docked, dock_id = false, nil
local follow_tk_theme = false
local replace_selected = true

local curve_color = 0x00FF00FF   
local points_color = 0xFFFF00FF  
local own_colors = false  -- off: the curves take the accent colour of the window

local footer_message = ""
local footer_message_time = 0
local footer_message_duration = 4.0  
local has_sws = reaper and reaper.BR_GetMouseCursorContext ~= nil
local is_dragging = false
local drag_item = nil
local drag_hover_env = nil
local drag_hover_pos = nil
local drag_hover_name = nil

function ClampItemSize(size)
    return math.floor(math.max(ITEM_SIZE_MIN, math.min(ITEM_SIZE_MAX, size)))
end

function SetFooterMessage(msg)
    footer_message = msg
    footer_message_time = r.time_precise()
end

---------------------------------------------------
-- Cache functies
---------------------------------------------------

function SaveCache()
    if not json_ok then return end
    local file = io.open(cache_file, "w")
    if file then
        file:write(json.encode(automation_items))
        file:close()
    end
end

function SaveSettings()
    local settings = {
        enable_loop = enable_loop,
        show_lines_only = show_lines_only,
        move_edit_cursor = move_edit_cursor,
        use_time_selection = use_time_selection,
        show_tooltips = show_tooltips,
        item_size = item_size,
        show_item_info = show_item_info,
        always_on_top = always_on_top,
        docked = docked,
        dock_id = dock_id,
        follow_tk_theme = follow_tk_theme,
        replace_selected = replace_selected,
        own_colors = own_colors,
        curve_color = curve_color,
        points_color = points_color
    }
    
    local file = io.open(settings_file, "w")
    if file then
        file:write(json.encode(settings))
        file:close()
    end
end

function LoadSettings()
    local file = io.open(settings_file, "r")
    if file then
        local content = file:read("*all")
        file:close()
        content = content:gsub("^\239\187\191", "")
        local ok, settings = pcall(json.decode, content)
        if not ok or not settings or type(settings) ~= "table" then
            os.remove(settings_file)
            return false
        end
        if settings and type(settings) == "table" then
            enable_loop = settings.enable_loop or false
            show_lines_only = settings.show_lines_only or false
            move_edit_cursor = settings.move_edit_cursor or false
            if settings.use_time_selection ~= nil then use_time_selection = settings.use_time_selection else use_time_selection = true end
            if settings.show_tooltips ~= nil then show_tooltips = settings.show_tooltips else show_tooltips = true end
            item_size = ClampItemSize(tonumber(settings.item_size) or preview_width)
            if settings.show_item_info ~= nil then show_item_info = settings.show_item_info else show_item_info = true end
            if settings.curve_color then curve_color = settings.curve_color end
            if settings.points_color then points_color = settings.points_color end
            always_on_top = settings.always_on_top == true
            docked = settings.docked == true
            dock_id = math.tointeger(settings.dock_id)
            follow_tk_theme = settings.follow_tk_theme == true
            replace_selected = settings.replace_selected ~= false
            if settings.own_colors ~= nil then
                own_colors = settings.own_colors
            else
                -- Settings from before 'own colours' existed: keep colours that were picked by hand
                own_colors = curve_color & 0xFFFFFFFF ~= 0x00FF00FF or points_color & 0xFFFFFFFF ~= 0xFFFF00FF
            end
            return true
        end
    end
    return false
end

---------------------------------------------------
-- Utility functies
---------------------------------------------------

function GetEnvelopeType(envelope)
    if not envelope then return "unknown" end
    
    local retval, env_name = r.GetEnvelopeName(envelope)
    if not retval then return "unknown" end
    
    env_name = env_name:lower()
    
    if env_name:match("volume") or env_name:match("vol") or env_name:match("track volume") then
        return "volume"
    end
    
    if env_name:match("pan") or env_name:match("track pan") then
        return "pan"
    end

    if env_name:match("mute") or env_name:match("track mute") then
        return "mute"
    end

    if env_name:match("pitch") or env_name:match("item pitch") then
        return "pitch"
    end
    
    if env_name:match("send") then
        return "send"
    end
    
    if env_name:match("fx") or env_name:match("vst") or env_name:match("param") then
        return "fxparam"
    end
    
    return "unknown"
end

---------------------------------------------------
-- ScaleConverter (gebaseerd op sailok's ReaCurve)
---------------------------------------------------

local SC = {}
SC.__index = SC

local VOL_PARAMS = {
    [3] = { split = 1.0000, n = 3.3219, max_db = 0 },
    [2] = { split = 0.8421, n = 3.3180, max_db = 6 },
    [6] = { split = 0.7083, n = 3.3164, max_db = 12 },
    [7] = { split = 0.5387, n = 3.4490, max_db = 24 },
}

function SC.newVolume()
    local raw = 7
    if r.SNM_GetIntConfigVar then
        raw = r.SNM_GetIntConfigVar("volenvrange", 0)
    end
    local p = VOL_PARAMS[raw] or VOL_PARAMS[7]
    local self = setmetatable({}, SC)
    self.type = "volume"
    self.max_db = p.max_db
    self.max_gain = 10.0 ^ (p.max_db / 20.0)
    self.split = p.split
    self.n = p.n
    return self
end

function SC.newPitch()
    local range = 12
    if r.SNM_GetIntConfigVar then
        local raw = r.SNM_GetIntConfigVar("pitchenvrange", 0)
        local val = raw & 0xFF
        if val > 0 then range = val end
    end
    local self = setmetatable({}, SC)
    self.type = "pitch"
    self.range = range
    return self
end

function SC.newTempo()
    local t_min, t_max = 60, 180
    if r.SNM_GetIntConfigVar then
        local mn = r.SNM_GetIntConfigVar("tempoenvmin", -1)
        local mx = r.SNM_GetIntConfigVar("tempoenvmax", -1)
        if mn > 0 then t_min = mn end
        if mx > 0 then t_max = mx end
    end
    local self = setmetatable({}, SC)
    self.type = "tempo"
    self.t_min = t_min
    self.t_max = t_max
    return self
end

function SC:toNative(v)
    if self.type == "volume" then
        if v <= 0 then return 0.0 end
        if v >= 1 then return self.max_gain end
        if v <= self.split then
            return (v / self.split) ^ self.n
        else
            local db = (v - self.split) / (1.0 - self.split) * self.max_db
            return 10.0 ^ (db / 20.0)
        end
    elseif self.type == "pitch" then
        return (math.max(0, math.min(1, v)) * 2.0 - 1.0) * self.range
    elseif self.type == "tempo" then
        return self.t_min + math.max(0, math.min(1, v)) * (self.t_max - self.t_min)
    end
end

function SC:fromNative(native)
    if self.type == "volume" then
        if native <= 0 then return 0.0 end
        if native >= self.max_gain then return 1.0 end
        if native <= 1.0 then
            return self.split * (native ^ (1.0 / self.n))
        else
            local db = math.log(native) / math.log(10) * 20.0
            return self.split + (1.0 - self.split) * db / self.max_db
        end
    elseif self.type == "pitch" then
        return (math.max(-self.range, math.min(self.range, native)) / self.range + 1.0) / 2.0
    elseif self.type == "tempo" then
        return (math.max(self.t_min, math.min(self.t_max, native)) - self.t_min) / (self.t_max - self.t_min)
    end
end

function SC:toEnvelope(linear_val, scaling_mode)
    return r.ScaleToEnvelopeMode(scaling_mode, self:toNative(linear_val))
end

function SC:fromEnvelope(env_val, scaling_mode)
    return self:fromNative(r.ScaleFromEnvelopeMode(scaling_mode, env_val))
end

---------------------------------------------------
-- Envelope value conversion (ReaCurve-compatibel)
---------------------------------------------------

function ToEnvValue(v, conv, lo, hi, mode)
    if conv then
        if conv.type == "volume" then return conv:toEnvelope(v, mode)
        else return conv:toNative(v) end
    end
    local v_fader = (mode == 1) and v or (lo + v * (hi - lo))
    return r.ScaleToEnvelopeMode(mode, v_fader)
end

function FromEnvValue(v_raw, conv, lo, hi, mode)
    local result
    if conv then
        if conv.type == "volume" then result = conv:fromEnvelope(v_raw, mode)
        else result = conv:fromNative(v_raw) end
    else
        local vf = r.ScaleFromEnvelopeMode(mode, v_raw)
        if mode == 1 then result = vf
        else
            local range = hi - lo
            if math.abs(range) < 1e-9 then result = 0.5
            else result = (vf - lo) / range end
        end
    end
    if result ~= result or result >= math.huge or result <= -math.huge then return 0.0 end
    return result
end

function GetEnvelopeInfo(env)
    if not env then return nil end
    local _, env_name = r.GetEnvelopeName(env)
    env_name = env_name or ""

    local mode = r.GetEnvelopeScalingMode(env)

    local conv = nil
    if env_name == "Volume" or env_name == "Volume (Pre-FX)" then
        conv = SC.newVolume()
    elseif env_name == "Pitch" then
        conv = SC.newPitch()
    elseif env_name == "Tempo map" or env_name == "Tempo" then
        conv = SC.newTempo()
    end

    local lo, hi = 0, 1
    if mode ~= 1 then
        local ok, chunk = r.GetEnvelopeStateChunk(env, "", false)
        if ok and chunk then
            local mn = chunk:match("\nMINVAL ([%-%.%d]+)")
            local mx = chunk:match("\nMAXVAL ([%-%.%d]+)")
            if mn and mx then
                local clo, chi = tonumber(mn), tonumber(mx)
                if chi - clo > 1e-9 then lo = clo; hi = chi end
            end
        end
        if env_name == "Pan" or env_name == "Pan (Pre-FX)" then lo = -1; hi = 1
        elseif env_name == "Width" or env_name == "Width (Pre-FX)" then lo = -1; hi = 1
        end
    end

    local pmin = r.GetEnvelopeInfo_Value(env, "PARM_MIN")
    local pmax = r.GetEnvelopeInfo_Value(env, "PARM_MAX")
    if pmin and pmax and (pmax - pmin) > 1e-9 then
        lo = pmin; hi = pmax
    end

    return {
        name = env_name,
        conv = conv,
        lo = lo,
        hi = hi,
        mode = mode,
    }
end

function NormalizeSourceValue(value, source_type)
    if source_type == "pan_or_bipolar" then
        return (value + 1.0) / 2.0
    elseif source_type == "volume_or_gain" and value > 1.0 then
        local vol_conv = SC.newVolume()
        return vol_conv:fromNative(value)
    end
    return math.max(0, math.min(1, value))
end

---------------------------------------------------
-- Time inside automation item files
-- REAPER stores it in beats. Only when the timebase of the track, or else of the
-- project, is set to time, one unit is always half a second.
---------------------------------------------------

function UsesBeats(env)
    local mode = -1
    local track = env and r.Envelope_GetParentTrack(env)
    if track then mode = r.GetMediaTrackInfo_Value(track, "C_BEATATTACHMODE") end
    if mode < 0 then
        local ok, value = r.get_config_var_string("itemtimelock")
        mode = ok and tonumber(value) or 1
    end
    return mode ~= 0
end

-- The points of a take envelope count from the start of the media item
function EnvelopeOffset(env)
    local take = r.Envelope_GetParentTake(env)
    local media_item = take and r.GetMediaItemTake_Item(take)
    if not media_item then return 0 end
    return r.GetMediaItemInfo_Value(media_item, "D_POSITION"), r.GetMediaItemInfo_Value(media_item, "D_LENGTH")
end

-- The project time that lies a number of file units after start
function FileTimeToProject(env, start, units)
    if UsesBeats(env) then
        return r.TimeMap2_QNToTime(0, r.TimeMap2_timeToQN(0, start) + units)
    end
    return start + units * 0.5
end

function ProjectToFileTime(env, start, time)
    if UsesBeats(env) then
        return r.TimeMap2_timeToQN(0, time) - r.TimeMap2_timeToQN(0, start)
    end
    return (time - start) * 2
end

---------------------------------------------------
-- Target envelope resolution (track + take support)
---------------------------------------------------

function ResolveTargetEnvelope()
    local sel_env = r.GetSelectedEnvelope(0)
    if sel_env then return sel_env end

    if r.CountSelectedMediaItems(0) > 0 then
        local item = r.GetSelectedMediaItem(0, 0)
        local take = r.GetActiveTake(item)
        if take then
            for e = 0, r.CountTakeEnvelopes(take) - 1 do
                local env = r.GetTakeEnvelope(take, e)
                local ok, chunk = r.GetEnvelopeStateChunk(env, "", false)
                if ok and chunk then
                    local vis = chunk:match("\nVIS (%d)")
                    if not vis or tonumber(vis) == 1 then
                        return env
                    end
                end
            end
        end
    end

    return nil
end

---------------------------------------------------
-- Time selection support
---------------------------------------------------

function GetEffectiveRange(default_length)
    if use_time_selection then
        local ts_s, ts_e = r.GetSet_LoopTimeRange2(0, false, false, 0, 0, false)
        if (ts_e - ts_s) >= 0.01 then
            return ts_s, ts_e, true
        end
    end
    local cursor = r.GetCursorPosition()
    return cursor, cursor + (default_length or 1.0), false
end

function LoadCache()
    if not json_ok then return false end
    local file = io.open(cache_file, "r")
    if file then
        local content = file:read("*all")
        file:close()
        content = content:gsub("^\239\187\191", "")
        local ok, cached_items = pcall(json.decode, content)
        if not ok or not cached_items then
            os.remove(cache_file)
            return false
        end
        if cached_items and type(cached_items) == "table" and next(cached_items) ~= nil then
            automation_items = cached_items
            -- Rebuild from the cached points: stored curves may come from an older version
            for _, item in ipairs(automation_items) do
                item.preview = GeneratePreview(item)
            end
            
            table.sort(automation_items, function(a, b)
                local folder_a = (a.display_folder or "Home"):lower()
                local folder_b = (b.display_folder or "Home"):lower()
                
                if folder_a ~= folder_b then
                    if folder_a == "home" then return true end
                    if folder_b == "home" then return false end
                    return folder_a < folder_b
                end
                
                local name_a = (a.name or ""):lower()
                local name_b = (b.name or ""):lower()
                return name_a < name_b
            end)
            
            return true
        end
    end
    return false
end

local dir_sep = package.config:sub(1,1)
local function path_join(a,b)
    if a:sub(-1) == '/' or a:sub(-1) == '\\' then return a..b end
    return a..dir_sep..b
end
local function normalize_path(p)
    local n = p:gsub('\\', '/')
    if n:sub(-1) == '/' then n = n:sub(1, -2) end
    return n
end
local function basename(p)
    local name = p:match("([^/\\]+)$")
    return name or p
end
local function dirname(p)
    local d = p:match("^(.*[/\\])")
    if not d then return '' end
    if d:sub(-1) == '/' or d:sub(-1) == '\\' then d = d:sub(1, -2) end
    return d
end
local function walk_autoitem_files(root)
    local results = {}
    -- quick existence probe: if parent doesn't contain root as a subdir, treat as missing
    local function walk(dir)
        local i = 0
        while true do
            local f = r.EnumerateFiles(dir, i)
            if not f then break end
            if f:lower():sub(-15) == ".reaperautoitem" then
                table.insert(results, path_join(dir, f))
            end
            i = i + 1
        end
        local j = 0
        while true do
            local sub = r.EnumerateSubdirectories(dir, j)
            if not sub then break end
            walk(path_join(dir, sub))
            j = j + 1
        end
    end
    walk(root)
    return results
end

local function AutomationFolderExists()
    local parent = dirname(automation_folder)
    local target = basename(automation_folder):lower()
    if not parent or parent == "" then return false end
    local j = 0
    while true do
        local sub = r.EnumerateSubdirectories(parent, j)
        if not sub then break end
        if sub:lower() == target then return true end
        j = j + 1
    end
    return false
end

local function OpenPathInExplorer(path)
    local osn = r.GetOS()
    if osn:match('^Win') then
        local win = path:gsub('/', '\\')
        os.execute('explorer /e,"' .. win .. '"')
    elseif osn:match('^OSX') then
        os.execute('open "' .. path .. '"')
    else
        os.execute('xdg-open "' .. path .. '"')
    end
end

local function EnsureAutomationFolderExists()
    automation_folder_exists = AutomationFolderExists()
    if automation_folder_exists then return true end
    local ret = r.ShowMessageBox("AutomationItems folder not found:\n" .. automation_folder .. "\n\nCreate it now?", script_name, 4)
    if ret == 6 then -- Yes
        local ok = r.RecursiveCreateDirectory and (r.RecursiveCreateDirectory(automation_folder, 0) == 1)
        if ok then
            automation_folder_exists = true
            SetFooterMessage("AutomationItems folder created")
            return true
        else
            SetFooterMessage("Could not create AutomationItems folder")
            return false
        end
    end
    return false
end

---------------------------------------------------
-- Automation Item functies
---------------------------------------------------

function ScanAutomationItems()
    automation_items = {}
    automation_folder_exists = AutomationFolderExists()
    if not automation_folder_exists then
        SetFooterMessage("AutomationItems folder not found at: " .. automation_folder .. " — save an automation item first or create this folder")
        return
    end
    local files = walk_autoitem_files(automation_folder)
    local norm_root = normalize_path(automation_folder)
    for _, full_path in ipairs(files) do
        local filename = basename(full_path)
        local norm_full = normalize_path(full_path)
        local relative_path = ""
        local prefix = norm_root .. "/"
        if norm_full:sub(1, #prefix) == prefix then
            relative_path = norm_full:sub(#prefix + 1)
        else
            relative_path = filename
        end
        local folder_path = relative_path:match("^(.*)/[^/]+$") or ""
        local display_folder = "Home"
        local first = folder_path:match("^([^/]+)")
        if first and first ~= "" then display_folder = first end
        local item_data = ParseAutomationFile(full_path)
        if item_data then
            item_data.name = filename:gsub("%.ReaperAutoItem$", "")
            item_data.filename = filename
            item_data.path = full_path
            item_data.folder = folder_path
            item_data.display_folder = display_folder
            item_data.relative_path = relative_path
            item_data.preview = GeneratePreview(item_data)
            table.insert(automation_items, item_data)
        end
    end
    table.sort(automation_items, function(a, b)
        local folder_a = (a.display_folder or "Home"):lower()
        local folder_b = (b.display_folder or "Home"):lower()
        if folder_a ~= folder_b then
            if folder_a == "home" then return true end
            if folder_b == "home" then return false end
            return folder_a < folder_b
        end
        local name_a = (a.name or ""):lower()
        local name_b = (b.name or ""):lower()
        return name_a < name_b
    end)
    SaveCache()
end

function ParseAutomationFile(file_path)
    if not file_path then return nil end
    
    local file = io.open(file_path, "r")
    if not file then return nil end
    
    local content = file:read("*all")
    file:close()
    
    local data = {
        points = {},
        srclen = 1.0,
        point_count = 0,
        source_file = file_path,
        source_envelope_type = "unknown",
        value_range = {min = math.huge, max = -math.huge}
    }
    
    for line in content:gmatch("[^\r\n]+") do
        line = line:gsub("^%s+", ""):gsub("%s+$", "")
        
        if line:match("^SRCLEN") then
            data.srclen = tonumber(line:match("SRCLEN%s+([%d%.%-]+)")) or 1.0
            
        elseif line:match("^PPT") then
          
            local time_str, value_str, shape_str, tension_str = line:match("PPT%s+([%d%.%-]+)%s+([%d%.%-]+)%s+([%d%.%-]+)%s*([%d%.%-]*)")
            if time_str and value_str and shape_str then
                local time = tonumber(time_str)
                local value = tonumber(value_str)
                local shape = tonumber(shape_str) or 0
                local tension = tonumber(tension_str) or 0
                
                if time and value then
                    table.insert(data.points, {
                        time = time, 
                        value = value,
                        shape = shape,
                        tension = tension
                    })
                    data.point_count = data.point_count + 1
                    data.value_range.min = math.min(data.value_range.min, value)
                    data.value_range.max = math.max(data.value_range.max, value)
                end
            end
        end
    end

    if data.value_range.min == math.huge then data.value_range.min = 0 end
    if data.value_range.max == -math.huge then data.value_range.max = 1 end

    if data.value_range.min ~= math.huge and data.value_range.max ~= -math.huge then
        local min_val = data.value_range.min
        local max_val = data.value_range.max
        
        if min_val >= 0.0 and max_val <= 1.0 then
            data.source_envelope_type = "mute_or_normalized"
        elseif min_val >= -1.0 and max_val <= 1.0 then
            data.source_envelope_type = "pan_or_bipolar"
        elseif min_val >= 0.0 and max_val > 1.0 then
            data.source_envelope_type = "volume_or_gain"
        else
            data.source_envelope_type = "custom_range"
        end
    end
    
    return data
end

---------------------------------------------------
-- Preview functies
---------------------------------------------------

function GeneratePreview(item_data)
    if not item_data then
        return nil
    end
    
    if not item_data.points then
        return nil
    end
    
    if #item_data.points == 0 then
        return nil
    end
    
    local preview = {
        width = preview_width,
        height = preview_height,
        curve_points = {},
        control_points = {}
    }
 
    local pixel_points = {}
    for i, point in ipairs(item_data.points) do
        if not point then

            goto continue
        end
        
        if not point.time or not point.value then

            goto continue
        end
        
        local x = (point.time / item_data.srclen) * preview_width
        local normalized_value = point.value

        local envelope_type = item_data.source_envelope_type
        if not envelope_type or envelope_type == "unknown" then
   
            local max_val = 0
            for _, p in ipairs(item_data.points) do
                if p.value and p.value > max_val then max_val = p.value end
            end
            
            if max_val > 2.0 then
                envelope_type = "volume_or_gain"
            elseif point.value >= -1 and point.value <= 1 then
                envelope_type = "pan_or_bipolar"
            else
                envelope_type = "mute_or_normalized"
            end
        end
        
        if envelope_type == "pan_or_bipolar" then
            normalized_value = (point.value + 1.0) / 2.0
        else
            normalized_value = math.max(0.0, math.min(1.0, point.value))
        end
        
        local y = (1.0 - normalized_value) * preview_height
        
        local pixel_point = {
            x = x, 
            y = y, 
            value = normalized_value,
            shape = point.shape or 0,
            tension = point.tension or 0
        }
        
        table.insert(pixel_points, pixel_point) 
        table.insert(preview.control_points, {x = x, y = y})
        
        ::continue::
    end
    
    for i = 1, #pixel_points - 1 do
        local p1 = pixel_points[i]
        local p2 = pixel_points[i + 1]
        
        if not p1 or not p2 then

            goto continue_outer
        end
        
        if not p1.x or not p1.y or not p2.x or not p2.y then

            goto continue_outer
        end
        
        table.insert(preview.curve_points, {x = p1.x, y = p1.y})
        
        local segment_length = p2.x - p1.x
        if p1.shape == 1 then
            table.insert(preview.curve_points, {x = p2.x, y = p1.y})
        elseif segment_length > 0 then
            local steps = math.max(1, math.ceil(segment_length / 1.5))
            local bezier = p1.shape == 5 and GetBezierControlPoints(pixel_points[i - 1], p1, p2, pixel_points[i + 2]) or nil
            
            for step = 1, steps - 1 do
                local t = step / steps
                local curve_x = p1.x + (p2.x - p1.x) * t
                local curve_y = InterpolateValue(p1.value, p2.value, t, p1.shape, bezier)
                curve_y = (1.0 - curve_y) * preview_height
                
                table.insert(preview.curve_points, {x = curve_x, y = curve_y})
            end
        end
        
        ::continue_outer::
    end
    
    if #pixel_points > 0 then
        local last_point = pixel_points[#pixel_points]
        if last_point then
            table.insert(preview.curve_points, {x = last_point.x, y = last_point.y})
        end
    end
    
    return preview
end

-- REAPER's own curve math, as documented in SWS (BR_EnvelopeUtil.cpp) and WDL (lice_bezier.h)
-- Returns the two inner control points of the segment p1-p2, with x running from 0 to 1
function GetBezierControlPoints(p0, p1, p2, p3)
    local length = p2.x - p1.x
    local v1, v2 = p1.value, p2.value
    p0 = p0 or p1
    p3 = p3 or p2

    local slope1 = (v2 - p0.value) / (p2.x - p0.x) * length
    local slope2 = (p3.value - v1) / (p3.x - p1.x) * length
    local x1, y1 = 0.25, v1 + slope1 * 0.25
    local x2, y2 = 0.75, v2 - slope2 * 0.25

    local tension = p1.tension
    if tension > 0 then
        x1 = x1 + tension * (1.0 - x1)
        x2 = x2 + tension * (1.0 - x2)
        y1 = y1 - tension * (y1 - v1)
        y2 = y2 - tension * (y2 - v1)
    else
        x1 = x1 + tension * x1
        x2 = x2 + tension * x2
        y1 = y1 - tension * (v2 - y1)
        y2 = y2 - tension * (v2 - y2)
    end

    local function clamp(v) return math.max(0.0, math.min(1.0, v)) end
    return {x1 = clamp(x1), y1 = clamp(y1), x2 = clamp(x2), y2 = clamp(y2)}
end

function EvaluateBezier(val1, val2, t, bezier)
    -- Find the curve parameter whose x equals t; x never decreases, so bisection is safe
    local lo, hi = 0.0, 1.0
    local s, inv = 0.5, 0.5
    for _ = 1, 20 do
        s = (lo + hi) * 0.5
        inv = 1.0 - s
        local x = 3.0 * inv * inv * s * bezier.x1 + 3.0 * inv * s * s * bezier.x2 + s * s * s
        if x < t then lo = s else hi = s end
    end
    return inv * inv * inv * val1 + 3.0 * inv * inv * s * bezier.y1 + 3.0 * inv * s * s * bezier.y2 + s * s * s * val2
end

function InterpolateValue(val1, val2, t, shape, bezier)
    if shape == 1 then
        -- Square
        return t >= 1.0 and val2 or val1
    elseif shape == 2 then
        -- Slow start/end
        return val1 + (val2 - val1) * (t * t * (3.0 - 2.0 * t))
    elseif shape == 3 then
        -- Fast start
        return val1 + (val2 - val1) * (1.0 - (1.0 - t) ^ 3)
    elseif shape == 4 then
        -- Fast end
        return val1 + (val2 - val1) * t ^ 3
    elseif shape == 5 and bezier then
        return EvaluateBezier(val1, val2, t, bezier)
    end
    -- Linear
    return val1 + (val2 - val1) * t
end

---------------------------------------------------
-- Look: the Studio style shared by the TK scripts
-- Everything here draws at a place it is given, in screen pixels.
---------------------------------------------------

local UI = {
    colors = nil,
    fonts = {},
    widths = {}, width_count = 0,
    heights = {},
    flash = {},
    search = "",
    folder = nil,
}

UI.STUDIO = {
    window_bg = 0x161719FF, popup_bg = 0x1D1F22FF, bar = 0x131416FF, well = 0x121315FF,
    card_bg = 0x1D1F22FF, card_border = 0x2A2C30FF, border = 0x2E3135FF,
    frame_bg = 0x202226FF, frame_hover = 0x2B2D31FF, frame_active = 0x34373CFF,
    text = 0xEBE7DFFF, text_dim = 0x9A9CA1FF, text_faint = 0x76797FFF, bright = 0xFFFFFFFF,
    accent = 0xF0A43AFF, accent_hover = 0xFFB854FF, accent_dim = 0x33291BFF,
    success = 0x8FD4A8FF, danger = 0xE5484DFF,
}

function UI.mix(a, b, t)
    local out = 0
    for shift = 24, 8, -8 do
        local x, y = (a >> shift) & 0xFF, (b >> shift) & 0xFF
        out = out | (math.floor(x + (y - x) * t + 0.5) << shift)
    end
    return out | 0xFF
end

function UI.fade(c, a)
    return (c & 0xFFFFFF00) | math.floor(math.max(0, math.min(1, a)) * 255 + 0.5)
end

-- TK Theme writes the colours of the theme it applied to Data/TK Theme/palette.txt and
-- raises a number in ExtState. Without that file this window keeps the Studio colours.
function UI.ReadThemePalette()
    local f = io.open(r.GetResourcePath() .. "/Data/TK Theme/palette.txt", "r")
    if not f then return nil end
    local p = {}
    for line in f:lines() do
        local key, hex = line:match("^%s*(%w+)%s*=%s*#(%x%x%x%x%x%x)")
        if key then p[key:lower()] = (tonumber(hex, 16) << 8) | 0xFF end
        p.mode = line:match("^%s*mode%s*=%s*(%a+)") or p.mode
    end
    f:close()
    if not (p.panel and p.base and p.text and p.accent) then return nil end

    local mix = UI.mix
    local light = p.mode == "light"
    local ink = light and 0x000000FF or 0xFFFFFFFF
    local card = light and mix(p.panel, 0xFFFFFFFF, 0.45) or p.base
    local pill = p.raised or mix(p.panel, ink, 0.06)
    local dim = p.soft or mix(p.text, card, 0.35)
    return {
        window_bg = p.panel, popup_bg = mix(card, pill, 0.6),
        bar = mix(p.panel, 0x000000FF, light and 0.04 or 0.18),
        well = p.glass or mix(card, 0x000000FF, light and 0.06 or 0.22),
        card_bg = card, card_border = mix(card, ink, light and 0.12 or 0.08),
        border = mix(pill, ink, light and 0.14 or 0.09),
        frame_bg = pill, frame_hover = mix(pill, ink, 0.08), frame_active = mix(pill, ink, 0.14),
        text = p.text, text_dim = dim, text_faint = p.dim and mix(dim, p.dim, 0.6) or mix(dim, card, 0.4),
        bright = p.ink or (light and 0x101114FF or 0xFFFFFFFF),
        accent = p.accent, accent_hover = mix(p.accent, 0xFFFFFFFF, 0.18), accent_dim = mix(card, p.accent, 0.16),
        success = light and 0x1F7A45FF or 0x8FD4A8FF, danger = p.danger or 0xE5484DFF,
    }
end

function UI.UpdateColors()
    if not follow_tk_theme then
        UI.colors, UI.theme_rev = UI.STUDIO, nil
        return
    end
    local rev = r.GetExtState("TK Theme Palette", "rev")
    if UI.theme_rev ~= rev then
        UI.theme_rev = rev
        UI.colors = UI.ReadThemePalette() or UI.STUDIO
    end
end

-- Fonts ship with the script; a missing file falls back to the system's sans-serif
UI.FACES = {
    logo  = { "BarlowSemiCondensed-Bold.ttf", 18 },
    body  = { "BarlowSemiCondensed-Medium.ttf", 15 },
    bold  = { "BarlowSemiCondensed-SemiBold.ttf", 14 },
    small = { "BarlowSemiCondensed-Medium.ttf", 13 },
    tiny  = { "BarlowSemiCondensed-Medium.ttf", 12 },
}

function UI.LoadFonts()
    if UI.fonts.ctx == ctx then return end
    UI.fonts = { ctx = ctx }
    UI.widths, UI.width_count, UI.heights = {}, 0, {}
    local from_file = r.ImGui_CreateFontFromFile -- ReaImGui 0.10: a font has no size of its own
    local shared = {}
    for key, face in pairs(UI.FACES) do
        local id = from_file and face[1] or (face[1] .. face[2])
        if not shared[id] then
            local path = script_path .. "TK_AIM_Fonts/" .. face[1]
            local ok, font = false, nil
            if r.file_exists(path) then
                if from_file then ok, font = pcall(from_file, path)
                else ok, font = pcall(r.ImGui_CreateFont, path, face[2]) end
            end
            local real = ok and font
            if not real then font = r.ImGui_CreateFont("sans-serif", face[2]) end
            r.ImGui_Attach(ctx, font)
            -- Middle of the capitals as a share of the line height
            shared[id] = { font = font, mid = real and 650 / 1200 or 0.5 }
        end
        UI.fonts[key] = { font = shared[id].font, mid = shared[id].mid, size = face[2] }
    end
end

function UI.PushFont(key)
    local f = UI.fonts[key]
    if r.ImGui_CreateFontFromFile then r.ImGui_PushFont(ctx, f.font, f.size)
    else r.ImGui_PushFont(ctx, f.font) end
end

function UI.Measure(key, s)
    UI.PushFont(key)
    local w, h = r.ImGui_CalcTextSize(ctx, s)
    r.ImGui_PopFont(ctx)
    return w, h
end

function UI.LineHeight(key)
    if not UI.heights[key] then
        local _, h = UI.Measure(key, "A")
        UI.heights[key] = h
    end
    return UI.heights[key]
end

function UI.TextWidth(key, s)
    if s == "" then return 0 end
    local id = key .. "\1" .. s
    if not UI.widths[id] then
        if UI.width_count > 3000 then UI.widths, UI.width_count = {}, 0 end
        UI.widths[id] = (UI.Measure(key, s))
        UI.width_count = UI.width_count + 1
    end
    return UI.widths[id]
end

-- Cut to fit, never inside a UTF-8 character
function UI.Fit(key, s, max_w)
    if UI.TextWidth(key, s) <= max_w then return s end
    local lo, hi = 0, #s
    while lo < hi do
        local n = (lo + hi + 1) // 2
        if UI.TextWidth(key, s:sub(1, n) .. "..") <= max_w then lo = n else hi = n - 1 end
    end
    while lo > 0 and (s:byte(lo + 1) or 0) & 0xC0 == 0x80 do lo = lo - 1 end
    return lo > 0 and (s:sub(1, lo):gsub("%s+$", "") .. "..") or ""
end

-- Text with its capitals in the middle of a box of height h. Returns the width drawn.
function UI.Text(key, x, y, h, color, s, max_w)
    if max_w then s = UI.Fit(key, s, max_w) end
    if s == "" then return 0 end
    local f = UI.fonts[key]
    r.ImGui_DrawList_AddTextEx(UI.dl, f.font, f.size, math.floor(x + 0.5),
        math.floor(y + h / 2 - f.mid * UI.LineHeight(key) + 0.5), color, s)
    return UI.TextWidth(key, s)
end

function UI.Centre(key, x, y, w, h, color, s)
    s = UI.Fit(key, s, w - 6)
    UI.Text(key, x + (w - UI.TextWidth(key, s)) / 2, y, h, color, s)
end

-- Break on spaces. Returns the lines.
function UI.Wrap(key, s, max_w)
    local lines, row = {}, ""
    for word in s:gmatch("%S+") do
        local try = row == "" and word or (row .. " " .. word)
        if row ~= "" and UI.TextWidth(key, try) > max_w then
            lines[#lines + 1], row = row, word
        else
            row = try
        end
    end
    lines[#lines + 1] = row
    return lines
end

function UI.Rect(x1, y1, x2, y2, color, rounding, corners)
    if x2 > x1 and y2 > y1 then
        r.ImGui_DrawList_AddRectFilled(UI.dl, x1, y1, x2, y2, color, rounding or 0, corners or 0)
    end
end

function UI.Frame(x1, y1, x2, y2, color, rounding, thickness)
    if x2 > x1 and y2 > y1 then
        r.ImGui_DrawList_AddRect(UI.dl, x1 + 0.5, y1 + 0.5, x2 - 0.5, y2 - 0.5, color, rounding or 0, 0, thickness or 1)
    end
end

-- Line icons, drawn in a box of 24 by 24
function UI.Icon(name, x, y, size, color)
    local k = size / 24
    local th = math.max(1.2, 2 * k)
    local dl = UI.dl
    local function L(a, b, c, d) r.ImGui_DrawList_AddLine(dl, x + a * k, y + b * k, x + c * k, y + d * k, color, th) end
    if name == "close" then L(6, 6, 18, 18) L(18, 6, 6, 18)
    elseif name == "caret" then L(6, 9, 12, 15) L(12, 15, 18, 9)
    elseif name == "pin" then
        L(8, 3, 16, 3) L(9, 3, 9, 10) L(15, 3, 15, 10) L(9, 10, 5, 15) L(15, 10, 19, 15) L(5, 15, 19, 15) L(12, 15, 12, 22)
    elseif name == "sliders" then
        for _, row in ipairs({ { 6, 15 }, { 12, 9 }, { 18, 17 } }) do
            L(3, row[1], row[2] - 2, row[1]) L(row[2] + 2, row[1], 21, row[1])
            r.ImGui_DrawList_AddCircle(dl, x + row[2] * k, y + row[1] * k, 2 * k, color, 0, th)
        end
    elseif name == "search" then
        r.ImGui_DrawList_AddCircle(dl, x + 11 * k, y + 11 * k, 6.5 * k, color, 0, th)
        L(16, 16, 20.5, 20.5)
    elseif name == "folder" then
        L(3, 6, 3, 19) L(3, 19, 21, 19) L(21, 19, 21, 8) L(21, 8, 12, 8) L(12, 8, 10, 5) L(10, 5, 4, 5) L(4, 5, 3, 6)
    elseif name == "refresh" then
        r.ImGui_DrawList_PathArcTo(dl, x + 12 * k, y + 12 * k, 8 * k, 0.45, 2 * math.pi - 0.38, 0)
        r.ImGui_DrawList_PathStroke(dl, color, 0, th)
        L(19.5, 3.5, 19.5, 9) L(19.5, 9, 14, 9)
    end
end

function UI.Tip(text)
    if not (text and show_tooltips and r.ImGui_IsItemHovered(ctx)) then return end
    UI.BeginTip()
    r.ImGui_Text(ctx, text)
    UI.EndTip()
end

function UI.BeginTip()
    r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowPadding(), 10, 8)
    r.ImGui_BeginTooltip(ctx)
end

function UI.EndTip()
    r.ImGui_EndTooltip(ctx)
    r.ImGui_PopStyleVar(ctx, 1)
end

function UI.Hit(id, x, y, w, h)
    r.ImGui_SetCursorScreenPos(ctx, x, y)
    local clicked = r.ImGui_InvisibleButton(ctx, id, math.max(1, w), math.max(1, h))
    return clicked, r.ImGui_IsItemHovered(ctx)
end

function UI.IconButton(id, x, y, size, icon, on, tip)
    local C = UI.colors
    local clicked, hovered = UI.Hit(id, x, y, size, size)
    if on or hovered then UI.Rect(x, y, x + size, y + size, on and C.accent_dim or C.frame_hover, 6) end
    local color = on and C.accent or (hovered and (icon == "close" and C.danger or C.bright) or C.text_dim)
    local icon_size = math.floor(size * 0.62)
    UI.Icon(icon, math.floor(x + (size - icon_size) / 2 + 0.5), math.floor(y + (size - icon_size) / 2 + 0.5), icon_size, color)
    UI.Tip(tip)
    return clicked
end

-- accent: outlined, for the one button a new user needs first
function UI.Pill(id, x, y, w, h, label, accent, tip)
    local C = UI.colors
    local clicked, hovered = UI.Hit(id, x, y, w, h)
    local bg, border, color = C.frame_bg, C.border, C.text
    if accent then
        bg, border, color = hovered and C.accent_dim or C.card_bg, C.accent, C.accent
    elseif hovered then
        bg, border, color = C.frame_hover, UI.mix(C.border, C.text, 0.25), C.bright
    end
    UI.Rect(x, y, x + w, y + h, bg, 6)
    UI.Frame(x, y, x + w, y + h, border, 6)
    UI.Centre("small", x, y, w, h, color, label)
    UI.Tip(tip)
    return clicked
end

function UI.PushStyle()
    local C = UI.colors
    local colors = {
        WindowBg = C.window_bg, ChildBg = 0x00000000, PopupBg = C.popup_bg, Border = C.border, Separator = C.border,
        Text = C.text, TextDisabled = C.text_faint,
        FrameBg = C.well, FrameBgHovered = C.well, FrameBgActive = C.well,
        Button = C.frame_bg, ButtonHovered = C.frame_hover, ButtonActive = C.frame_active,
        Header = C.frame_hover, HeaderHovered = C.frame_hover, HeaderActive = C.frame_active,
        CheckMark = C.accent, SliderGrab = C.accent, SliderGrabActive = C.accent_hover,
        ScrollbarBg = 0x00000000, ScrollbarGrab = C.frame_hover,
        ScrollbarGrabHovered = C.frame_active, ScrollbarGrabActive = C.accent,
        ResizeGrip = 0x00000000, ResizeGripHovered = C.frame_active, ResizeGripActive = C.accent,
    }
    UI.color_count = 0
    for name, value in pairs(colors) do
        r.ImGui_PushStyleColor(ctx, r["ImGui_Col_" .. name](), value)
        UI.color_count = UI.color_count + 1
    end
    r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowPadding(), 0, 0)
    r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowRounding(), 8)
    r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_PopupRounding(), 6)
    r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FrameRounding(), 5)
    r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FrameBorderSize(), 1)
    r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_GrabRounding(), 4)
    r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FramePadding(), 6, 4)
    r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_ItemSpacing(), 8, 6)
    r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_ScrollbarSize(), 10)
    r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_ScrollbarRounding(), 5)
    UI.PushFont("body")
end

function UI.PopStyle()
    r.ImGui_PopFont(ctx)
    r.ImGui_PopStyleVar(ctx, 10)
    r.ImGui_PopStyleColor(ctx, UI.color_count)
end

---------------------------------------------------
-- Preview drawing
---------------------------------------------------

function UI.CurveColors()
    if own_colors then return curve_color, points_color end
    return UI.colors.accent, UI.colors.bright
end

-- The curve in screen pixels, kept until the item moves: the line as one list of
-- points, and the soft fill under it as columns of 2 px, joined where the curve is flat
function UI.CurveShape(curve, x, y, w, h, left, top, sx, sy, inset)
    local shape = { x = x, y = y, w = w, h = h, columns = {} }
    if #curve < 2 then return shape end
    local points = {}
    for _, point in ipairs(curve) do
        points[#points + 1] = left + point.x * sx
        points[#points + 1] = top + point.y * sy
    end
    shape.line = r.new_array(points)

    local index, last = 1, nil
    local px = math.floor(left)
    while px < left + w - inset * 2 do
        local at = (px + 1 - left) / sx
        while index < #curve - 1 and curve[index + 1].x < at do index = index + 1 end
        local a, b = curve[index], curve[index + 1]
        if at >= a.x and at <= b.x then
            local t = b.x > a.x and (at - a.x) / (b.x - a.x) or 0
            local height = top + (a.y + (b.y - a.y) * t) * sy
            if last and last[3] == px and math.abs(last[2] - height) < 0.3 then
                last[3] = px + 2
            else
                last = { px, height, px + 2 }
                shape.columns[#shape.columns + 1] = last
            end
        else
            last = nil
        end
        px = px + 2
    end
    return shape
end

function DrawPreview(preview, x, y, w, h)
    if not preview then
        UI.Centre("tiny", x, y, w, h, UI.colors.text_faint, "No preview")
        return
    end

    -- Room for the line and the dots at the very top, bottom and sides
    local inset = math.max(3, math.min(6, w * 0.04))
    local left, top = x + inset, y + inset
    local sx, sy = (w - inset * 2) / preview.width, (h - inset * 2) / preview.height
    local line_color, dot_color = UI.CurveColors()
    local dl = UI.dl
    local shape = preview.shape
    if not shape or shape.x ~= x or shape.y ~= y or shape.w ~= w or shape.h ~= h then
        shape = UI.CurveShape(preview.curve_points, x, y, w, h, left, top, sx, sy, inset)
        preview.shape = shape
    end

    r.ImGui_DrawList_PushClipRect(dl, x, y, x + w, y + h, true)

    local fill = UI.fade(line_color, 0.13)
    local bottom = y + h - 1
    for _, column in ipairs(shape.columns) do
        r.ImGui_DrawList_AddRectFilled(dl, column[1], column[2], column[3], bottom, fill)
    end
    if shape.line then r.ImGui_DrawList_AddPolyline(dl, shape.line, line_color, 0, 1.5) end

    -- The dots get smaller when an item has more of them, and stay away when they would touch
    local dots = preview.control_points
    local spacing = (w - inset * 2) / math.max(1, #dots - 1)
    if not show_lines_only and spacing >= 2.5 then
        local radius = math.max(1.2, math.min(3, w / 40, spacing * 0.35))
        for _, point in ipairs(dots) do
            r.ImGui_DrawList_AddCircleFilled(dl, left + point.x * sx, top + point.y * sy, radius, dot_color)
        end
    end

    r.ImGui_DrawList_PopClipRect(dl)
end

---------------------------------------------------
-- Automation Item Insert functies
---------------------------------------------------

function InsertAutomationItemAtCursor(item_data)
    
    if not item_data then
        return false
    end

    local selected_env = r.GetSelectedEnvelope(0)
    if not selected_env then
        SetFooterMessage("Please select an envelope lane first")
        return false
    end

    local retval, env_name = r.GetEnvelopeName(selected_env)
    local cursor_pos = r.GetCursorPosition()

    local success = ApplyParsedDataAsEnvelopePoints(item_data, cursor_pos, false)
    
    if success then
        SetFooterMessage("Successfully applied: " .. (item_data.name or "Unknown"))
        return true
    else
        SetFooterMessage("Failed to apply automation data")
        return false
    end
end

---------------------------------------------------
-- Apply Parsed Data als Envelope Points
---------------------------------------------------

function ApplyParsedDataAsEnvelopePoints(item_data, target_position, replace_existing)
    if not item_data or not item_data.points or #item_data.points == 0 then
        SetFooterMessage("No valid automation data")
        return false
    end

    local env = ResolveTargetEnvelope()
    if not env then
        SetFooterMessage("Select an envelope lane first")
        return false
    end

    local env_info = GetEnvelopeInfo(env)
    local source_start = target_position or r.GetCursorPosition()
    local source_length = FileTimeToProject(env, source_start, item_data.srclen or 1.0) - source_start

    local insert_start, insert_end, has_ts
    if target_position then
        insert_start = target_position
        insert_end = target_position + source_length
        has_ts = false
    else
        insert_start, insert_end, has_ts = GetEffectiveRange(source_length)
    end

    local target_length = insert_end - insert_start
    local time_scale = (has_ts and source_length > 0.001) and (target_length / source_length) or 1.0
    replace_existing = replace_existing or false
    local offset = EnvelopeOffset(env)

    r.Undo_BeginBlock()
    r.PreventUIRefresh(1)

    if replace_existing then
        for ptidx = r.CountEnvelopePoints(env) - 1, 0, -1 do
            local ok, time = r.GetEnvelopePointEx(env, -1, ptidx)
            if ok and time >= insert_start - offset and time <= insert_end - offset then
                r.DeleteEnvelopePointEx(env, -1, ptidx)
            end
        end
    end

    local points_added = 0
    for _, point in ipairs(item_data.points) do
        local corrected_time = FileTimeToProject(env, insert_start, point.time) - insert_start
        local scaled_time = corrected_time * time_scale
        local absolute_time = insert_start + scaled_time - offset

        local norm_value = NormalizeSourceValue(point.value, item_data.source_envelope_type)
        local final_value = ToEnvValue(norm_value, env_info.conv, env_info.lo, env_info.hi, env_info.mode)

        local ok = r.InsertEnvelopePoint(env, absolute_time, final_value, point.shape or 0, point.tension or 0, false, true)
        if ok then points_added = points_added + 1 end
    end

    r.Envelope_SortPoints(env)
    r.PreventUIRefresh(-1)
    r.UpdateArrange()
    r.Undo_EndBlock("TK AIM: Apply envelope points (" .. points_added .. ")", -1)

    SetFooterMessage("Applied " .. points_added .. " envelope points" .. (has_ts and " (fitted to time selection)" or ""))
    return true
end

function SelectedAutomationItems(env)
    local list = {}
    for index = 0, r.CountAutomationItems(env) - 1 do
        if r.GetSetAutomationItemInfo(env, index, "D_UISEL", 0, false) > 0 then list[#list + 1] = index end
    end
    return list
end

-- How many automation items on the tracks of this project share one of these pools
function CountPooledItems(pools)
    local count = 0
    for t = -1, r.CountTracks(0) - 1 do
        local track = t < 0 and r.GetMasterTrack(0) or r.GetTrack(0, t)
        for e = 0, r.CountTrackEnvelopes(track) - 1 do
            local env = r.GetTrackEnvelope(track, e)
            for index = 0, r.CountAutomationItems(env) - 1 do
                if pools[r.GetSetAutomationItemInfo(env, index, "D_POOL_ID", 0, false)] then count = count + 1 end
            end
        end
    end
    return count
end

-- Puts the curve in automation items that are already there. Their place, length and loop stay:
-- a looped item gets the pattern in every repeat, any other item gets it once, over its whole length.
function FillAutomationItems(item_data, env, selected)
    local source_units = item_data.srclen or 0
    if not item_data.points or #item_data.points == 0 or source_units <= 0 then
        SetFooterMessage("No valid automation data")
        return false
    end
    local env_info = GetEnvelopeInfo(env)
    local offset = EnvelopeOffset(env)
    local pools, on_track = {}, r.Envelope_GetParentTrack(env) ~= nil

    r.Undo_BeginBlock()
    r.PreventUIRefresh(1)
    for _, index in ipairs(selected) do
        local function info(key) return r.GetSetAutomationItemInfo(env, index, key, 0, false) end
        local function set(key, value) r.GetSetAutomationItemInfo(env, index, key, value, true) end
        local pool = info("D_POOL_ID")
        if not pools[pool] then -- Pooled copies share their points, once is enough
            pools[pool] = true
            local env_start, rate = info("D_POSITION"), info("D_PLAYRATE")
            if rate <= 0 then rate = 1 end
            local start = env_start + offset
            local units = ProjectToFileTime(env, start, start + info("D_LENGTH")) * rate
            local source, source_offset = info("D_POOL_QNLEN"), info("D_STARTOFFS")
            local repeats = info("D_LOOPSRC") > 0 and source > 0 and source < units - 0.001

            -- 0x10000000: all points, also those outside the visible part
            r.DeleteEnvelopePointRangeEx(env, index | 0x10000000, -1e9, 1e9)
            set("D_STARTOFFS", 0)
            if repeats then units = source else set("D_POOL_QNLEN", units) end

            local scale = units / source_units / rate
            local env_end = FileTimeToProject(env, start, units / rate) - offset
            for _, point in ipairs(item_data.points) do
                local time = FileTimeToProject(env, start, point.time * scale) - offset
                -- REAPER drops a point at the very end: for an automation item that is already outside
                if math.abs(time - env_end) < 0.00001 then time = env_end - 0.000001 end
                local norm_value = NormalizeSourceValue(point.value, item_data.source_envelope_type)
                local final_value = ToEnvValue(norm_value, env_info.conv, env_info.lo, env_info.hi, env_info.mode)
                if time < env_end then
                    r.InsertEnvelopePointEx(env, index, time, final_value, point.shape or 0, point.tension or 0, false, true)
                end
            end
            r.Envelope_SortPointsEx(env, index)
            if repeats then set("D_STARTOFFS", source_offset) end
        end
    end
    r.PreventUIRefresh(-1)
    r.UpdateArrange()
    r.Undo_EndBlock("TK AIM: Replace pattern in automation item", -1)

    local copies = on_track and CountPooledItems(pools) - #selected or 0
    SetFooterMessage((#selected > 1 and (#selected .. " items now have: ") or "Selected item now has: ") .. (item_data.name or "Unknown") ..
        (copies > 0 and (copies == 1 and " (1 pooled copy changed too)" or " (" .. copies .. " pooled copies changed too)") or ""))
    return true
end

function ApplyAndCreateAutomationItem(item_data, target_env, target_time)
    if not item_data or not item_data.points or #item_data.points == 0 then
        SetFooterMessage("No valid automation data")
        return false
    end

    local env = target_env or ResolveTargetEnvelope()
    if not env then
        SetFooterMessage("Select an envelope lane first")
        return false
    end

    local env_info = GetEnvelopeInfo(env)

    local ts_start, ts_end = r.GetSet_LoopTimeRange2(0, false, false, 0, 0, false)
    local has_ts = use_time_selection and (ts_end - ts_start) >= 0.01
    local insert_start = target_time or (has_ts and ts_start) or r.GetCursorPosition()
    local source_length = FileTimeToProject(env, insert_start, item_data.srclen or 1.0) - insert_start
    if source_length < 0.01 then
        SetFooterMessage("This item is too short to place")
        return false
    end
    local final_length = has_ts and (ts_end - ts_start) or source_length
    local time_scale = final_length / source_length
    local insert_end = insert_start + final_length

    local offset, media_length = EnvelopeOffset(env)
    local env_start, env_end = insert_start - offset, insert_end - offset
    if media_length and (env_start < -0.00001 or env_start >= media_length) then
        SetFooterMessage("Put the edit cursor inside the media item")
        return false
    end

    -- A new automation item takes the envelope points it covers along; they are put back below
    local function in_range(time) return time >= env_start - 0.00001 and time <= env_end + 0.00001 end
    local original_points = {}
    for ptidx = 0, r.CountEnvelopePoints(env) - 1 do
        local ok, time, value, shape, tension, selected = r.GetEnvelopePointEx(env, -1, ptidx)
        if ok and in_range(time) then
            table.insert(original_points, {time = time, value = value, shape = shape, tension = tension, selected = selected})
        end
    end

    r.Undo_BeginBlock()
    r.PreventUIRefresh(1)

    local item_idx = r.InsertAutomationItem(env, -1, env_start, final_length)
    if item_idx < 0 then
        -- Older REAPER versions have no automation items on take envelopes
        r.PreventUIRefresh(-1)
        r.Undo_EndBlock("TK AIM: Create automation item", -1)
        return ApplyParsedDataAsEnvelopePoints(item_data, target_time, false)
    end
    r.GetSetAutomationItemInfo(env, item_idx, "D_LOOPSRC", enable_loop and 1 or 0, true)

    r.DeleteEnvelopePointRangeEx(env, item_idx, env_start - 1, env_end + 1)
    for _, point in ipairs(item_data.points) do
        local time = env_start + (FileTimeToProject(env, insert_start, point.time) - insert_start) * time_scale
        -- REAPER drops a point at the very end: for an automation item that is already outside
        if math.abs(time - env_end) < 0.00001 then time = env_end - 0.000001 end
        local norm_value = NormalizeSourceValue(point.value, item_data.source_envelope_type)
        local final_value = ToEnvValue(norm_value, env_info.conv, env_info.lo, env_info.hi, env_info.mode)
        r.InsertEnvelopePointEx(env, item_idx, time, final_value, point.shape or 0, point.tension or 0, false, true)
    end
    r.Envelope_SortPointsEx(env, item_idx)
    -- REAPER selects a new item, and then the next click would replace it
    r.GetSetAutomationItemInfo(env, item_idx, "D_UISEL", 0, true)
    UI.placed = { env = env, position = env_start, pool = r.GetSetAutomationItemInfo(env, item_idx, "D_POOL_ID", 0, false) }

    for ptidx = r.CountEnvelopePoints(env) - 1, 0, -1 do
        local ok, time = r.GetEnvelopePointEx(env, -1, ptidx)
        if ok and in_range(time) then r.DeleteEnvelopePointEx(env, -1, ptidx) end
    end
    for _, orig in ipairs(original_points) do
        r.InsertEnvelopePoint(env, orig.time, orig.value, orig.shape, orig.tension, orig.selected, true)
    end
    r.Envelope_SortPoints(env)

    r.PreventUIRefresh(-1)
    r.UpdateArrange()
    r.Undo_EndBlock("TK AIM: Create automation item", -1)

    if move_edit_cursor then r.SetEditCurPos(insert_end, true, false) end

    return true
end

---------------------------------------------------
-- Drag & Drop (requires SWS for context)
---------------------------------------------------
function HandleDragAndDrop()
    if not is_dragging or not drag_item then return end
    
    ValidateContext() -- Ensure context is valid before using ImGui functions
    
    if has_sws then
        r.BR_GetMouseCursorContext()
        local env = r.BR_GetMouseCursorContext_Envelope()
        local pos = r.BR_GetMouseCursorContext_Position and r.BR_GetMouseCursorContext_Position() or nil
        if env and pos then
            drag_hover_env = env
            drag_hover_pos = pos
            local ok, name = r.GetEnvelopeName(env)
            drag_hover_name = ok and name or nil
        end
    end
    if r.ImGui_IsMouseReleased(ctx, r.ImGui_MouseButton_Left()) then
        local placed = false
        if has_sws then
            r.BR_GetMouseCursorContext()
            local env = r.BR_GetMouseCursorContext_Envelope() or drag_hover_env
            local pos = (r.BR_GetMouseCursorContext_Position and r.BR_GetMouseCursorContext_Position()) or drag_hover_pos
            if env and pos then
                ApplyAndCreateAutomationItem(drag_item, env, pos)
                placed = true
            end
        end
        if not placed then
            if not has_sws then
                SetFooterMessage("Drag&Drop needs SWS extension installed")
            else
                SetFooterMessage("Drop on an envelope lane to place item")
            end
        end
        is_dragging = false
        drag_item = nil
        drag_hover_env = nil
        drag_hover_pos = nil
        drag_hover_name = nil
    end
end

function InsertActualAutomationItem(item_data)  
    if not item_data then

        return false
    end
    
    local selected_env = r.GetSelectedEnvelope(0)
    if not selected_env then
    SetFooterMessage("Please select an envelope lane first")
        return false
    end
    
    local cursor_pos = r.GetCursorPosition()
    local retval, env_name = r.GetEnvelopeName(selected_env)
        
    r.Undo_BeginBlock()
    
    local success = false

    if move_edit_cursor then r.SetEditCurPos(cursor_pos, true, false) end
  
    local ai_idx = r.InsertAutomationItem(selected_env, -1, cursor_pos, item_data.srclen or 1.0)
    if ai_idx >= 0 then
        success = true

    end
    
    if success then
        r.UpdateArrange()
        r.Undo_EndBlock("Insert automation item: " .. (item_data.name or "Unknown"), -1)
        SetFooterMessage("Basic automation item created; for full source data use 'Load as Envelope Points'")
        return true
    else
        r.Undo_EndBlock()
        SetFooterMessage("Automation item loading via API is limited; use 'Load as Envelope Points' or load from: " .. (item_data.path or ""))
        return false
    end
end

function ConvertSelectedEnvelopePointsToAutomationItem()
    local env = r.GetSelectedEnvelope(0)
    if not env then 
    SetFooterMessage("Please select an envelope first")
        return false
    end
    
    if r.CountEnvelopePoints(env) == 0 then 
    SetFooterMessage("No envelope points found")
        return false
    end
    
    local position, endpos = math.huge, 0
    local selected_count = 0
    
    for ptidx = 1, r.CountEnvelopePoints(env) do
        local retval, time, value, shape, tension, selected = r.GetEnvelopePointEx(env, -1, ptidx-1)
        if selected == true then 
            position = math.min(position, time)
            endpos = math.max(endpos, time)
            selected_count = selected_count + 1
        end
    end
    
    if selected_count == 0 then
        SetFooterMessage("Please select envelope points first")
        return false
    end
    
    if endpos - position > 0 and math.abs(endpos - position) > 0.1 then 
        r.InsertAutomationItem(env, -1, position, endpos - position)
        
        ScanAutomationItems()
        SetFooterMessage("Automation item created from " .. selected_count .. " envelope points")
        return true
    else
        SetFooterMessage("Selected points span is too small (< 0.1s)")
        return false
    end
end

---------------------------------------------------
-- Export envelope points to .ReaperAutoItem
---------------------------------------------------

function ExportEnvelopePointsToFile()
    local env = r.GetSelectedEnvelope(0)
    if not env then
        SetFooterMessage("Select an envelope first")
        return false
    end

    local point_count = r.CountEnvelopePoints(env)
    if point_count == 0 then
        SetFooterMessage("No envelope points found")
        return false
    end

    local env_info = GetEnvelopeInfo(env)

    local offset = EnvelopeOffset(env)
    local sel_start, sel_end = math.huge, -math.huge
    local has_selection = false
    local points = {}

    for i = 0, point_count - 1 do
        local ok, time, value, shape, tension, selected = r.GetEnvelopePointEx(env, -1, i)
        if ok then
            time = time + offset
            if selected then
                has_selection = true
                sel_start = math.min(sel_start, time)
                sel_end = math.max(sel_end, time)
            end
            table.insert(points, {time = time, value = value, shape = shape, tension = tension, selected = selected})
        end
    end

    local export_points = {}
    local time_offset = 0

    if has_selection and sel_end > sel_start then
        time_offset = sel_start
        for _, p in ipairs(points) do
            if p.selected then
                local norm_value = FromEnvValue(p.value, env_info.conv, env_info.lo, env_info.hi, env_info.mode)
                table.insert(export_points, {
                    time = ProjectToFileTime(env, time_offset, p.time),
                    value = norm_value,
                    shape = p.shape,
                    tension = p.tension
                })
            end
        end
    else
        local ts_s, ts_e = r.GetSet_LoopTimeRange2(0, false, false, 0, 0, false)
        local use_ts = (ts_e - ts_s) >= 0.01
        if use_ts then
            time_offset = ts_s
            for _, p in ipairs(points) do
                if p.time >= ts_s and p.time <= ts_e then
                    local norm_value = FromEnvValue(p.value, env_info.conv, env_info.lo, env_info.hi, env_info.mode)
                    table.insert(export_points, {
                        time = ProjectToFileTime(env, time_offset, p.time),
                        value = norm_value,
                        shape = p.shape,
                        tension = p.tension
                    })
                end
            end
        else
            if #points > 0 then time_offset = points[1].time end
            for _, p in ipairs(points) do
                local norm_value = FromEnvValue(p.value, env_info.conv, env_info.lo, env_info.hi, env_info.mode)
                table.insert(export_points, {
                    time = ProjectToFileTime(env, time_offset, p.time),
                    value = norm_value,
                    shape = p.shape,
                    tension = p.tension
                })
            end
        end
    end

    if #export_points < 2 then
        SetFooterMessage("At least two envelope points are needed")
        return false
    end

    if not EnsureAutomationFolderExists() then return false end

    local total_time = export_points[#export_points].time

    local retval, name = r.GetUserInputs("Export as .ReaperAutoItem", 1, "Name:", "Exported_" .. os.date("%Y%m%d_%H%M%S"))
    if not retval or not name or name == "" then return false end

    local filename = name .. ".ReaperAutoItem"
    local filepath = automation_folder .. dir_sep .. filename

    local file_check = io.open(filepath, "r")
    if file_check then
        file_check:close()
        local overwrite = r.ShowMessageBox("File already exists:\n" .. filename .. "\n\nOverwrite?", script_name, 4)
        if overwrite ~= 6 then return false end
    end

    local file = io.open(filepath, "w")
    if not file then
        SetFooterMessage("Could not create file: " .. filepath)
        return false
    end

    file:write("SRCLEN " .. string.format("%.10f", total_time) .. "\n")
    for _, p in ipairs(export_points) do
        file:write(string.format("PPT %.10f %.10f %d %.10f\n", p.time, p.value, p.shape, p.tension))
    end
    file:close()

    ScanAutomationItems()
    SetFooterMessage("Exported: " .. filename .. " (" .. #export_points .. " points)")
    return true
end

---------------------------------------------------
-- ReaCurve MORPH bridge (selected envelope points)
---------------------------------------------------

local morph_cleanup = nil

function MorphCleanupPoll()
    if not morph_cleanup then return end
    local env = morph_cleanup.env
    if not r.ValidatePtr(env, "TrackEnvelope*") then
        morph_cleanup = nil
        return
    end

    morph_cleanup.frames = morph_cleanup.frames + 1

    local any_found = false
    for _, t in ipairs(morph_cleanup.times) do
        for ptidx = 0, r.CountEnvelopePoints(env) - 1 do
            local ok, time, value, shape, tension, selected = r.GetEnvelopePointEx(env, -1, ptidx)
            if ok and math.abs(time - t) < 0.0001 then
                any_found = true
                if not selected then
                    r.SetEnvelopePointEx(env, -1, ptidx, time, value, shape, tension, true, true)
                end
                break
            end
        end
    end

    if any_found and morph_cleanup.frames <= 100 then
        r.defer(MorphCleanupPoll)
        return
    end

    r.Undo_BeginBlock()
    r.PreventUIRefresh(1)
    for i = #morph_cleanup.times, 1, -1 do
        local target_t = morph_cleanup.times[i]
        for ptidx = r.CountEnvelopePoints(env) - 1, 0, -1 do
            local ok, time = r.GetEnvelopePointEx(env, -1, ptidx)
            if ok and math.abs(time - target_t) < 0.0001 then
                r.DeleteEnvelopePointEx(env, -1, ptidx)
                break
            end
        end
    end
    r.Envelope_SortPoints(env)
    r.PreventUIRefresh(-1)
    r.UpdateArrange()
    r.Undo_EndBlock("TK AIM: MORPH cleanup", -1)

    if morph_cleanup.frames > 100 then
        SetFooterMessage("MORPH timeout — points removed. Click Capture in ReaCurve first!")
    else
        SetFooterMessage("MORPH capture complete — temporary points removed")
    end
    morph_cleanup = nil
end

function SendToMorphSlot(item_data, slot)
    if not item_data or not item_data.points or #item_data.points == 0 then
        SetFooterMessage("No valid data for MORPH slot")
        return false
    end

    local env = ResolveTargetEnvelope()
    if not env then
        SetFooterMessage("Select an envelope lane for MORPH")
        return false
    end

    local env_info = GetEnvelopeInfo(env)
    local insert_start = r.GetCursorPosition()

    r.Undo_BeginBlock()
    r.PreventUIRefresh(1)

    for ptidx = 0, r.CountEnvelopePoints(env) - 1 do
        local ok, time, value, shape, tension = r.GetEnvelopePointEx(env, -1, ptidx)
        if ok then
            r.SetEnvelopePointEx(env, -1, ptidx, time, value, shape, tension, false, false)
        end
    end

    local inserted_times = {}
    local points_added = 0
    for _, point in ipairs(item_data.points) do
        local absolute_time = FileTimeToProject(env, insert_start, point.time)
        local norm_value = NormalizeSourceValue(point.value, item_data.source_envelope_type)
        local final_value = ToEnvValue(norm_value, env_info.conv, env_info.lo, env_info.hi, env_info.mode)

        local ok = r.InsertEnvelopePoint(env, absolute_time, final_value, point.shape or 0, point.tension or 0, true, true)
        if ok then
            points_added = points_added + 1
            table.insert(inserted_times, absolute_time)
        end
    end

    r.Envelope_SortPoints(env)
    r.PreventUIRefresh(-1)
    r.UpdateArrange()
    r.Undo_EndBlock("TK AIM: MORPH prep (" .. points_added .. " pts)", -1)

    morph_cleanup = { env = env, times = inserted_times, frames = 0 }
    r.defer(MorphCleanupPoll)

    SetFooterMessage("MORPH " .. slot .. ": " .. points_added .. " points — waiting for ReaCurve capture...")
    return true
end

---------------------------------------------------
-- Select for SCULPT helper
---------------------------------------------------

function SelectInsertedPoints(env, start_time, end_time)
    if not env then return end
    for ptidx = 0, r.CountEnvelopePoints(env) - 1 do
        local ok, time, value, shape, tension, selected = r.GetEnvelopePointEx(env, -1, ptidx)
        if ok and time >= start_time - 0.001 and time <= end_time + 0.001 then
            r.SetEnvelopePointEx(env, -1, ptidx, time, value, shape, tension, true, false)
        end
    end
    r.Envelope_SortPoints(env)
    r.UpdateArrange()
end

---------------------------------------------------
-- GUI
---------------------------------------------------

UI.PAD = 12
UI.TOP_H = 40
UI.CARD_INFO_H = 38

UI.ACTIONS = {
    { label = "New", tip = "Insert a new empty automation item on the selected envelope", command = 42082, done = "Automation item inserted" },
    { label = "Save", accent = true, tip = "Save the selected automation item to your library", run = function() SaveSelectedItem() end },
    { label = "Convert", tip = "Turn the selected envelope points into an automation item", run = function()
        if not ConvertSelectedEnvelopePointsToAutomationItem() then
            SetFooterMessage("Conversion failed: select an envelope and at least two points")
        end
    end },
    { label = "Export", tip = "Save envelope points straight to your library", run = function() ExportEnvelopePointsToFile() end },
    { label = "Edges", tip = "Add edge points at the automation item boundaries", command = 42209, done = "Edge points added" },
    { label = "Pool", tip = "Duplicate the selected automation item as a pooled copy", command = 42085, done = "Pooled duplicate created" },
    { label = "Unpool", tip = "Make the selected automation item independent", command = 42084, done = "Selected items unpooled" },
}

-- A placed item is not left selected; the buttons still find it when nothing else is selected
function UI.SelectPlacedItem()
    local placed = UI.placed
    local env = r.GetSelectedEnvelope(0)
    if not placed or env ~= placed.env or #SelectedAutomationItems(env) > 0 then return end
    for index = 0, r.CountAutomationItems(env) - 1 do
        if r.GetSetAutomationItemInfo(env, index, "D_POOL_ID", 0, false) == placed.pool
            and math.abs(r.GetSetAutomationItemInfo(env, index, "D_POSITION", 0, false) - placed.position) < 0.001 then
            r.GetSetAutomationItemInfo(env, index, "D_UISEL", 1, true)
            return
        end
    end
end

-- The save action opens REAPER's own file dialog and returns when that is closed
function SaveSelectedItem()
    UI.SelectPlacedItem()
    local before = #automation_items
    r.Main_OnCommand(42092, 0)
    ScanAutomationItems()
    if #automation_items > before then
        SetFooterMessage("Saved to your library")
    end
end

function UI.Version()
    if not UI.version then
        local f = io.open(debug.getinfo(1, "S").source:sub(2), "r")
        local head = f and f:read(400) or ""
        if f then f:close() end
        UI.version = head:match("@version%s+(%S+)") or ""
    end
    return UI.version
end

function UI.DrawTopBar(x, y, w)
    local C = UI.colors
    local H, size = UI.TOP_H, 26
    UI.Rect(x, y, x + w, y + H, C.bar, 8, docked and r.ImGui_DrawFlags_RoundCornersNone() or r.ImGui_DrawFlags_RoundCornersTop())
    UI.Rect(x, y + H - 1, x + w, y + H, C.card_border)

    local by = y + (H - size) / 2
    local bx = x + w - 8 - size
    if UI.IconButton("##close", bx, by, size, "close", false, "Close") then UI.want_close = true end
    bx = bx - 5
    UI.Rect(bx, y + 13, bx + 1, y + H - 13, C.border)
    bx = bx - 4 - size
    if UI.IconButton("##settings", bx, by, size, "sliders", false, "Settings") then r.ImGui_OpenPopup(ctx, "settings_menu") end
    UI.DrawSettings(bx + size, y + H)
    if not docked then
        bx = bx - size
        if UI.IconButton("##pin", bx, by, size, "pin", always_on_top, always_on_top and "Stays on top" or "Keep this window on top") then
            always_on_top = not always_on_top
            SaveSettings()
        end
    end
    bx = bx - size
    if UI.IconButton("##folder", bx, by, size, "folder", false, "Open the AutomationItems folder") then
        if EnsureAutomationFolderExists() then OpenPathInExplorer(automation_folder) end
    end
    bx = bx - size
    if UI.IconButton("##refresh", bx, by, size, "refresh", false, "Read the AutomationItems folder again") then
        ScanAutomationItems()
        SetFooterMessage("Refreshed: " .. #automation_items .. " items found")
    end

    local left = x + UI.PAD
    left = left + UI.Text("logo", left, y, H, C.danger, "TK", bx - left) + 5
    left = left + UI.Text("logo", left, y, H, C.bright, "AIM", bx - left) + 8
    if #automation_items > 0 then UI.Text("small", left, y + 1, H, C.text_faint, tostring(#automation_items), bx - left) end
end

function UI.Caption(text)
    r.ImGui_Spacing(ctx)
    r.ImGui_TextColored(ctx, UI.colors.text_faint, text)
end

function UI.Setting(label, value, tip)
    local changed, new_value = r.ImGui_Checkbox(ctx, label, value)
    UI.Tip(tip)
    if changed then UI.settings_changed = true end
    return new_value
end

function UI.DrawSettings(right, top)
    r.ImGui_SetNextWindowPos(ctx, right, top, r.ImGui_Cond_Appearing(), 1, 0)
    r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowPadding(), 14, 10)
    r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FramePadding(), 4, 1)
    if r.ImGui_BeginPopup(ctx, "settings_menu") then
        UI.Caption("Placing items")
        enable_loop = UI.Setting("Loop", enable_loop, "Loop the automation item when it is made longer")
        move_edit_cursor = UI.Setting("Move edit cursor", move_edit_cursor, "Move the edit cursor to the end of the placed item,\nhandy for placing items in a row")
        use_time_selection = UI.Setting("Fit to time selection", use_time_selection, "Stretch the item to the time selection, if there is one")

        replace_selected = UI.Setting("Replace selected item", replace_selected, "When an automation item is selected, a click puts the pattern in that item.\nIts place and length stay. Dragging always places a new item")

        UI.Caption("View")
        show_item_info = UI.Setting("Item info", show_item_info, "Show name, folder, length and points below each item")
        show_lines_only = not UI.Setting("Points", not show_lines_only, "Show the envelope points as dots")
        show_tooltips = UI.Setting("Tooltips", show_tooltips)
        r.ImGui_Text(ctx, "Item size")
        r.ImGui_SameLine(ctx)
        r.ImGui_TextColored(ctx, UI.colors.text_dim, item_size .. " px")
        r.ImGui_SetNextItemWidth(ctx, 170)
        local changed, size = r.ImGui_SliderInt(ctx, "##item_size", item_size, ITEM_SIZE_MIN, ITEM_SIZE_MAX, "")
        UI.Tip("Minimum item width. Items grow to fill the window until another column fits")
        if changed then item_size, UI.settings_changed = ClampItemSize(size), true end

        UI.Caption("Look")
        local follow = UI.Setting("Follow TK Theme", follow_tk_theme, "Use the colours of TK Theme, also when you change them there")
        if follow ~= follow_tk_theme then follow_tk_theme, UI.theme_rev = follow, nil end
        own_colors = UI.Setting("Own curve colours", own_colors)
        if own_colors then
            local flags = r.ImGui_ColorEditFlags_NoInputs()
            local line_changed, line = r.ImGui_ColorEdit4(ctx, "Line", curve_color, flags)
            r.ImGui_SameLine(ctx)
            local dots_changed, dots = r.ImGui_ColorEdit4(ctx, "Points##color", points_color, flags)
            if line_changed then curve_color, UI.settings_changed = line, true end
            if dots_changed then points_color, UI.settings_changed = dots, true end
        end
        local want_dock = UI.Setting("Docked", docked, "Put the window in a REAPER docker")
        if want_dock ~= docked then UI.set_dock = want_dock and (dock_id or -1) or 0 end

        r.ImGui_Spacing(ctx)
        r.ImGui_TextColored(ctx, UI.colors.text_faint, "Version " .. UI.Version())
        r.ImGui_EndPopup(ctx)
    end
    r.ImGui_PopStyleVar(ctx, 2)
    if UI.settings_changed then
        UI.settings_changed = false
        SaveSettings()
    end
end

function UI.Folders()
    local list, seen = {}, {}
    for _, item in ipairs(automation_items) do
        local folder = item.display_folder or "Home"
        if not seen[folder] then
            seen[folder] = 0
            list[#list + 1] = folder
        end
        seen[folder] = seen[folder] + 1
    end
    return list, seen
end

function UI.DrawFilterRow(x, y, w)
    local C = UI.colors
    local H, gap = 28, 6
    local folders, counts = UI.Folders()
    if UI.folder and not counts[UI.folder] then UI.folder = nil end

    local drop_w = #folders > 1 and math.floor(math.min(150, (w - gap) * 0.42)) or 0
    local search_w = w - (drop_w > 0 and drop_w + gap or 0)

    -- The button that empties the field stands beside it: ImGui keeps the text of a field that has the keyboard
    local clear_w = UI.search ~= "" and 24 or 0
    UI.Rect(x, y, x + search_w, y + H, C.well, 6)
    r.ImGui_SetCursorScreenPos(ctx, x, y)
    r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FramePadding(), 28, math.max(0, (H - UI.LineHeight("body")) / 2))
    r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FrameBorderSize(), 0)
    r.ImGui_SetNextItemWidth(ctx, math.max(1, search_w - clear_w))
    local _, text = r.ImGui_InputTextWithHint(ctx, "##search", "Find an item", UI.search)
    UI.search = text
    local active = r.ImGui_IsItemActive(ctx)
    r.ImGui_PopStyleVar(ctx, 2)
    UI.Frame(x, y, x + search_w, y + H, active and C.accent or C.border, 6)
    UI.Icon("search", x + 8, y + 7, 14, active and C.accent or C.text_faint)
    if clear_w > 0 and UI.IconButton("##clear_search", x + search_w - 24, y + 3, 22, "close", false, "Clear") then
        UI.search = ""
    end

    if drop_w > 0 then
        local dx = x + search_w + gap
        local clicked, hovered = UI.Hit("##folder_drop", dx, y, drop_w, H)
        UI.Rect(dx, y, dx + drop_w, y + H, UI.folder and C.accent_dim or (hovered and C.frame_hover or C.frame_bg), 6)
        UI.Frame(dx, y, dx + drop_w, y + H, UI.folder and C.accent or C.border, 6)
        UI.Text("body", dx + 9, y, H, UI.folder and C.accent or C.text, UI.folder or "All folders", drop_w - 30)
        UI.Icon("caret", dx + drop_w - 19, y + (H - 12) / 2, 12, UI.folder and C.accent or C.text_dim)
        UI.Tip("Show the items of one folder")
        if clicked then r.ImGui_OpenPopup(ctx, "folder_list") end
        r.ImGui_SetNextWindowPos(ctx, dx + drop_w, y + H + 4, r.ImGui_Cond_Appearing(), 1, 0)
        r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowPadding(), 8, 8)
        if r.ImGui_BeginPopup(ctx, "folder_list") then
            if r.ImGui_MenuItem(ctx, "All folders", tostring(#automation_items), UI.folder == nil) then UI.folder = nil end
            for index, folder in ipairs(folders) do
                if r.ImGui_MenuItem(ctx, folder .. " ##folder" .. index, tostring(counts[folder]), UI.folder == folder) then UI.folder = folder end
            end
            r.ImGui_EndPopup(ctx)
        end
        r.ImGui_PopStyleVar(ctx, 1)
    end
    return H
end

-- The items that match the search and the folder, as positions in automation_items
function UI.VisibleItems()
    local list = {}
    local words = {}
    for word in UI.search:lower():gmatch("%S+") do words[#words + 1] = word end
    for index, item in ipairs(automation_items) do
        local folder = item.display_folder or "Home"
        local match = not UI.folder or UI.folder == folder
        if match and #words > 0 then
            local text = ((item.name or "") .. " " .. folder):lower()
            for _, word in ipairs(words) do
                if not text:find(word, 1, true) then match = false break end
            end
        end
        if match then list[#list + 1] = index end
    end
    return list
end

-- Fit as many columns of at least item_size as possible, then widen the items to fill the row.
-- The scrollbar stands in the margin of the window and never takes width from the items: they also
-- get taller when they get wider, so otherwise it could switch itself on and off every frame.
function GetGridLayout(item_count)
    local info_height = show_item_info and UI.CARD_INFO_H or 0

    local width = r.ImGui_GetWindowWidth(ctx) - UI.PAD
    local cols = math.max(1, math.floor((width + GRID_GAP) / (item_size + GRID_GAP)))
    local item_width = math.max(1, math.floor((width - GRID_GAP * (cols - 1)) / cols))
    local item_height = math.floor(item_width * preview_height / preview_width + 0.5)
    local total_height = math.ceil(item_count / cols) * (item_height + info_height + GRID_GAP) - GRID_GAP
    return cols, item_width, item_height, total_height
end

-- The length an item will have on the target envelope, at the tempo of the edit cursor
function UI.ItemLength(item)
    return (item.srclen or 0) * UI.Target().unit
end

function UI.DrawItemMenu(item, index)
    r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowPadding(), 8, 8)
    if r.ImGui_BeginPopup(ctx, "context_menu") then
        if r.ImGui_MenuItem(ctx, "Insert as points") then ApplyParsedDataAsEnvelopePoints(item, nil, false) end
        UI.Tip("Insert the curve as envelope points on the selected envelope")
        r.ImGui_Separator(ctx)
        if r.ImGui_MenuItem(ctx, "ReaCurve MORPH slot A") then SendToMorphSlot(item, "A") end
        if r.ImGui_MenuItem(ctx, "ReaCurve MORPH slot B") then SendToMorphSlot(item, "B") end
        r.ImGui_Separator(ctx)
        if r.ImGui_MenuItem(ctx, "Rename...") then UI.after_grid = function() RenameAutomationItem(item, index) end end
        if r.ImGui_MenuItem(ctx, "Show in file browser") then ShowItemInExplorer(item) end
        if r.ImGui_MenuItem(ctx, "Copy path") then CopyItemPath(item) end
        if r.ImGui_BeginMenu(ctx, "Delete") then
            if r.ImGui_MenuItem(ctx, "Yes, delete this file") then UI.after_grid = function() DeleteAutomationItem(item, index) end end
            r.ImGui_EndMenu(ctx)
        end
        r.ImGui_EndPopup(ctx)
    end
    r.ImGui_PopStyleVar(ctx, 1)
end

function UI.PlaceItem(item)
    local env = replace_selected and ResolveTargetEnvelope()
    local selected = env and SelectedAutomationItems(env) or {}
    if #selected > 0 then
        if FillAutomationItems(item, env, selected) then UI.flash[item] = r.time_precise() end
        return
    end
    if ApplyAndCreateAutomationItem(item) then
        UI.flash[item] = r.time_precise()
        SetFooterMessage("Placed: " .. (item.name or "Unknown"))
    end
end

function UI.DrawCard(item, index, x, y, w, preview_h)
    local C = UI.colors
    local h = preview_h + (show_item_info and UI.CARD_INFO_H or 0)
    r.ImGui_PushID(ctx, index)

    local clicked, hovered = UI.Hit("##item", x, y, w, h)
    if r.ImGui_IsItemActive(ctx) and r.ImGui_IsMouseDragging(ctx, r.ImGui_MouseButton_Left(), 5.0) then
        is_dragging = true
        drag_item = item
    end
    if clicked and not is_dragging then UI.PlaceItem(item) end
    if r.ImGui_IsItemClicked(ctx, r.ImGui_MouseButton_Right()) then r.ImGui_OpenPopup(ctx, "context_menu") end

    if hovered and show_tooltips and not is_dragging then
        UI.BeginTip()
        r.ImGui_Text(ctx, item.name or "Unknown")
        r.ImGui_TextColored(ctx, C.text_dim, string.format("%s, %.1f s, %d points", item.display_folder or "Home", UI.ItemLength(item), item.point_count or 0))
        r.ImGui_Spacing(ctx)
        r.ImGui_TextColored(ctx, C.text_dim, (UI.Target().replaces and "Click: replace the pattern of the selected item" or "Click: place on the selected envelope") .. "\nDrag: drop on an envelope in the arrange view\nRight-click: more")
        UI.EndTip()
    end

    local flash = 0
    if UI.flash[item] then
        flash = 1 - (r.time_precise() - UI.flash[item]) / 0.6
        if flash <= 0 then flash, UI.flash[item] = 0, nil end
    end
    local border = hovered and UI.mix(C.card_border, C.text, 0.35) or C.card_border
    if is_dragging and drag_item == item then border = C.accent
    elseif flash > 0 then border = UI.mix(border, C.accent, flash) end

    UI.Rect(x, y, x + w, y + h, C.card_bg, 6)
    UI.Rect(x, y, x + w, y + preview_h, hovered and UI.mix(C.well, C.text, 0.05) or C.well, 6,
        show_item_info and r.ImGui_DrawFlags_RoundCornersTop() or r.ImGui_DrawFlags_RoundCornersAll())
    DrawPreview(item.preview, x, y, w, preview_h)
    if show_item_info then
        UI.Rect(x, y + preview_h, x + w, y + preview_h + 1, C.card_border)
        UI.Text("bold", x + 8, y + preview_h + 4, 16, hovered and C.bright or C.text, item.name or "Unknown", w - 16)
        local length = string.format("%.1f s", UI.ItemLength(item))
        local length_w = UI.TextWidth("tiny", length)
        UI.Text("tiny", x + w - 8 - length_w, y + preview_h + 19, 15, C.text_dim, length, w - 16)
        UI.Text("tiny", x + 8, y + preview_h + 19, 15, C.text_faint, item.display_folder or "Home", w - 24 - length_w)
    end
    UI.Frame(x, y, x + w, y + h, border, 6, flash > 0 and 2 or 1)

    UI.DrawItemMenu(item, index)
    r.ImGui_PopID(ctx)
end

-- What to do when there is nothing to show yet
function UI.DrawEmpty(x, y, w)
    local C = UI.colors
    if #automation_items > 0 then
        UI.Centre("bold", x, y + 20, w, 20, C.text, "Nothing found")
        if UI.Pill("##clear", x + (w - 100) / 2, y + 48, 100, 26, "Show all items") then UI.search, UI.folder = "", nil end
        return
    end
    local top = y + 12
    UI.Text("logo", x, top, 24, C.text, "Your library is empty", w)
    top = top + 32
    for number, step in ipairs({
        "Select an automation item in REAPER, or make one with New.",
        "Press Save below and give it a name.",
        "It appears here. Click it to place it on the selected envelope, or drag it there.",
    }) do
        r.ImGui_DrawList_AddCircleFilled(UI.dl, x + 9, top + 9, 9, C.accent_dim)
        UI.Centre("small", x, top, 18, 18, C.accent, tostring(number))
        for _, line in ipairs(UI.Wrap("body", step, w - 30)) do
            UI.Text("body", x + 28, top, 18, C.text_dim, line)
            top = top + 18
        end
        top = top + 8
    end
end

function DrawItemsGrid()
    UI.dl = r.ImGui_GetWindowDrawList(ctx)
    local x, y = r.ImGui_GetCursorScreenPos(ctx)
    local list = UI.VisibleItems()
    local cols, item_width, item_height, total_height = GetGridLayout(#list)
    local card_height = item_height + (show_item_info and UI.CARD_INFO_H or 0)

    if #list == 0 then
        UI.DrawEmpty(x, y, r.ImGui_GetWindowWidth(ctx) - UI.PAD)
        total_height = 1
    end
    for position, index in ipairs(list) do
        local col, row = (position - 1) % cols, (position - 1) // cols
        local card_x = x + col * (item_width + GRID_GAP)
        local card_y = y + row * (card_height + GRID_GAP)
        if r.ImGui_IsRectVisibleEx(ctx, card_x, card_y, card_x + item_width, card_y + card_height)
            or r.ImGui_IsPopupOpen(ctx, "", r.ImGui_PopupFlags_AnyPopupId()) then
            UI.DrawCard(automation_items[index], index, card_x, card_y, item_width, item_height)
        end
    end

    -- Tells the child how tall its contents are
    r.ImGui_SetCursorScreenPos(ctx, x, y)
    r.ImGui_Dummy(ctx, 1, math.max(1, total_height))

    if is_dragging and drag_item then
        UI.BeginTip()
        r.ImGui_Text(ctx, drag_item.name or "Unknown")
        r.ImGui_TextColored(ctx, UI.colors.text_dim, drag_hover_name and ("Drop on " .. drag_hover_name) or "Drop on an envelope in the arrange view")
        UI.EndTip()
    end

    -- The list must not change while it is being drawn
    if UI.after_grid then
        local run = UI.after_grid
        UI.after_grid = nil
        run()
    end
end

-- Where a click will place the item. Looked up a few times a second: a take envelope is found through its state chunk.
function UI.Target()
    local now = r.time_precise()
    if not UI.target or now - UI.target.time > 0.2 then
        UI.target = { time = now }
        local env = ResolveTargetEnvelope()
        local cursor = r.GetCursorPosition()
        UI.target.unit = FileTimeToProject(env, cursor, 1) - cursor
        if env then
            if replace_selected then
                local count = #SelectedAutomationItems(env)
                UI.target.replaces = count > 0 and count or nil
            end
            local _, name = r.GetEnvelopeName(env)
            UI.target.name = (name and name ~= "") and name or "Envelope"
            local track = r.Envelope_GetParentTrack(env)
            if track then
                local _, track_name = r.GetTrackName(track)
                UI.target.track = track_name
            end
        end
        if use_time_selection then
            local from, to = r.GetSet_LoopTimeRange2(0, false, false, 0, 0, false)
            if to - from >= 0.01 then UI.target.selection = to - from end
        end
    end
    return UI.target
end

function UI.DrawTarget(x, y, w, h)
    local C = UI.colors
    if footer_message ~= "" and r.time_precise() - footer_message_time < footer_message_duration then
        local lines = UI.Wrap("small", footer_message, w)
        if #lines == 1 then
            UI.Text("small", x, y, h, C.accent, lines[1], w)
        else
            UI.Text("small", x, y, h / 2, C.accent, lines[1], w)
            UI.Text("small", x, y + h / 2, h / 2, C.accent, table.concat(lines, " ", 2), w)
        end
        return
    end
    local target = UI.Target()
    r.ImGui_DrawList_AddCircleFilled(UI.dl, x + 4, y + h / 2, 3.5, target.name and C.success or C.text_faint)
    local left, right = x + 15, x + w
    if not target.name then
        UI.Text("small", left, y, h, C.text_dim, "Select an envelope to place items on", right - left)
        return
    end
    if target.replaces then
        left = left + UI.Text("bold", left, y, h, C.text, target.name, (right - left) * 0.45) + 8
        UI.Text("small", left, y, h, C.accent, target.replaces > 1 and "Click replaces " .. target.replaces .. " items" or "Click replaces selected item", right - left)
        return
    end
    if target.selection and w > 230 then
        local text = string.format("fits %.1f s selection", target.selection)
        right = right - UI.TextWidth("small", text)
        UI.Text("small", right, y, h, C.text_faint, text)
        right = right - 10
    end
    left = left + UI.Text("bold", left, y, h, C.text, target.name, right - left) + 8
    if target.track and right - left > 30 then UI.Text("small", left, y, h, C.text_dim, target.track, right - left) end
end

function UI.FooterLayout(w)
    local cols = w >= #UI.ACTIONS * 70 and #UI.ACTIONS or 4
    local rows = math.ceil(#UI.ACTIONS / cols)
    return cols, rows, 34 + rows * 32 + 6
end

function UI.DrawFooter(x, y, w)
    local C = UI.colors
    local inner = w - UI.PAD * 2
    local cols, rows, height = UI.FooterLayout(inner)
    UI.Rect(x, y, x + w, y + height, C.bar, 8, docked and r.ImGui_DrawFlags_RoundCornersNone() or r.ImGui_DrawFlags_RoundCornersBottom())
    UI.Rect(x, y, x + w, y + 1, C.card_border)
    UI.DrawTarget(x + UI.PAD, y + 1, inner, 33)
    local gap = 6
    for row = 0, rows - 1 do
        local first = row * cols + 1
        local count = math.min(cols, #UI.ACTIONS - row * cols)
        local width = (inner - gap * (count - 1)) / count
        for n = 0, count - 1 do
            local action = UI.ACTIONS[first + n]
            local bx = x + UI.PAD + n * (width + gap)
            if UI.Pill("##action" .. first + n, bx, y + 34 + row * 32, width, 26, action.label, action.accent, action.tip) then
                if action.run then
                    action.run()
                else
                    if action.command ~= 42082 then UI.SelectPlacedItem() end
                    r.Main_OnCommand(action.command, 0)
                    SetFooterMessage(action.done)
                end
            end
        end
    end
end

function DrawMainWindow()
    ValidateContext()
    UI.LoadFonts()
    UI.UpdateColors()

    local flags = r.ImGui_WindowFlags_NoScrollbar() | r.ImGui_WindowFlags_NoScrollWithMouse() |
        r.ImGui_WindowFlags_NoTitleBar() | r.ImGui_WindowFlags_NoCollapse()
    if not docked then
        if always_on_top then flags = flags | r.ImGui_WindowFlags_TopMost() end
        -- Only the setting docks the window, dragging it past a docker does not
        if not UI.set_dock then flags = flags | r.ImGui_WindowFlags_NoDocking() end
    end
    r.ImGui_SetNextWindowSize(ctx, 420, 560, r.ImGui_Cond_FirstUseEver())
    r.ImGui_SetNextWindowSizeConstraints(ctx, 250, 260, 10000, 10000)
    if UI.set_dock then
        r.ImGui_SetNextWindowDockID(ctx, UI.set_dock, r.ImGui_Cond_Always())
    end

    UI.PushStyle()
    local visible, open = r.ImGui_Begin(ctx, script_name, true, flags)
    if visible then
        local now_docked = r.ImGui_IsWindowDocked(ctx)
        if UI.set_dock then
            -- It takes ImGui a few frames to move a window in or out of a docker
            UI.dock_frames = (UI.dock_frames or 0) + 1
            if now_docked == (UI.set_dock ~= 0) or UI.dock_frames > 10 then UI.set_dock, UI.dock_frames = nil, nil end
        end
        if not UI.set_dock and now_docked ~= docked then
            docked = now_docked
            if docked then dock_id = r.ImGui_GetWindowDockID(ctx) end
            SaveSettings()
        end

        UI.dl = r.ImGui_GetWindowDrawList(ctx)
        local x, y = r.ImGui_GetCursorScreenPos(ctx)
        local w, h = r.ImGui_GetContentRegionAvail(ctx)
        local pad = UI.PAD
        local _, _, footer_h = UI.FooterLayout(w - pad * 2)

        UI.DrawTopBar(x, y, w)
        UI.DrawFooter(x, y + h - footer_h, w)

        local top = y + UI.TOP_H + 10
        if #automation_items > 0 then top = top + UI.DrawFilterRow(x + pad, top, w - pad * 2) + 10 end

        r.ImGui_SetCursorScreenPos(ctx, x + pad, top)
        if r.ImGui_BeginChild(ctx, "ItemsScroll", math.max(1, w - pad), math.max(1, y + h - footer_h - top - 1)) then
            DrawItemsGrid()
            r.ImGui_EndChild(ctx)
        end
        -- ImGui wants an item after a cursor move; the child is none when it is clipped
        r.ImGui_SetCursorScreenPos(ctx, x, y)
        r.ImGui_Dummy(ctx, 1, 1)
        r.ImGui_End(ctx)
    end
    UI.PopStyle()

    return open and not UI.want_close
end

---------------------------------------------------
-- Context Menu functies
---------------------------------------------------

function DeleteAutomationItem(item, index)
    if not item or not item.path then
        SetFooterMessage("Cannot delete: invalid item data")
        return
    end
    local ok, err = os.remove(item.path)
    if ok then
        table.remove(automation_items, index)
        SaveCache()
        SetFooterMessage("Deleted: " .. (item.filename or ""))
    else
        SetFooterMessage("Failed to delete: " .. (item.path or ""))
    end
end

function ShowItemInExplorer(item)
    if not item or not item.path then
    SetFooterMessage("Cannot show: invalid item path")
        return
    end
    local osn = r.GetOS()
    if osn:match('^Win') then
        os.execute('explorer /select,"' .. item.path .. '"')
    elseif osn:match('^OSX') then
        os.execute('open -R "' .. item.path .. '"')
    else
        local dir = dirname(item.path)
        if dir == '' then dir = '.' end
        os.execute('xdg-open "' .. dir .. '"')
    end
end

function CopyItemPath(item)
    if not item or not item.path then
        SetFooterMessage("Cannot copy: invalid item path")
        return
    end
    r.ImGui_SetClipboardText(ctx, item.path)
    SetFooterMessage("Path copied to clipboard")
end

function RenameAutomationItem(item, index)
    if not item or not item.path then
    SetFooterMessage("Cannot rename: invalid item data")
        return
    end
    
    local old_filename = item.filename or "Unknown"
    local old_name = old_filename:gsub("%.ReaperAutoItem$", "")
    local retval, new_name = r.GetUserInputs("Rename Automation Item", 1, "New name:", old_name)
    
    if retval and new_name and new_name ~= "" and new_name ~= old_name then
        local new_filename = new_name .. ".ReaperAutoItem"
        local folder_path = item.path:match("^(.+[/\\])")
        local new_path = folder_path .. new_filename

        local file = io.open(new_path, "r")
        if file then
            file:close()
            SetFooterMessage("File already exists: " .. new_filename)
            return
        end
        
        local ok, err = os.rename(item.path, new_path)
        if ok then
            automation_items[index].name = new_name
            automation_items[index].filename = new_filename
            automation_items[index].path = new_path
            table.sort(automation_items, function(a, b)
                local folder_a = (a.display_folder or "Home"):lower()
                local folder_b = (b.display_folder or "Home"):lower()
                if folder_a ~= folder_b then
                    if folder_a == "home" then return true end
                    if folder_b == "home" then return false end
                    return folder_a < folder_b
                end
                local name_a = (a.name or ""):lower()
                local name_b = (b.name or ""):lower()
                return name_a < name_b
            end)
            SaveCache()
            SetFooterMessage("Successfully renamed to: " .. new_filename)
        else
            SetFooterMessage("Failed to rename file: " .. old_filename)
        end
    end
end

---------------------------------------------------
-- Main
---------------------------------------------------

function Main()
    local open = DrawMainWindow()
    HandleDragAndDrop()
    
    if open then
        r.defer(Main)
    end
end
LoadSettings()

if not json_ok then
    footer_message = "json_aim.lua not found — cache disabled; scanning filesystem each time"
    footer_message_time = r.time_precise()
end

automation_folder_exists = AutomationFolderExists()

if not LoadCache() then
    if automation_folder_exists then
        ScanAutomationItems()
    else
        SetFooterMessage("AutomationItems folder not found at: " .. automation_folder .. " — save an automation item first or create this folder")
    end
end

-- Cleanup function for when script exits
function cleanup()
    ctx = nil
end

r.atexit(cleanup)

Main()
