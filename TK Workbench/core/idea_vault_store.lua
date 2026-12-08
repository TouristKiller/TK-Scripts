local r = reaper

local json = require("core.json")

-- Every idea in the vault is three files that share one basename:
--
--   <name>.RTrackTemplate   the track chunk, items and envelopes included
--   <name>.<ext>            a rendered preview, whatever format the render made
--   <name>.tkidea           JSON: description, tempo, key, what the pair is
--
-- The sidecar is the authoritative record, not the audio file's own metadata.
-- Whether a given format carries a readable tempo tag varies per format and per
-- REAPER build, and a preview that plays back at the wrong rate is worse than
-- no preview at all, so the tempo that matters is written where it cannot be
-- lost. Anything reading this vault gets its play rate from the sidecar.
--
-- No ImGui, no Workbench app table: this is the half of Idea Vault that a
-- standalone action script can require and use without opening a window.
local Store = {}

local sep = package.config:sub(1, 1)
local EXT_SECTION = "TK_IDEA_VAULT"
local CONFIG_KEY = "config"
local SIDECAR_EXT = ".tkidea"
local TEMPLATE_EXT = ".RTrackTemplate"
local SCHEMA = 1

-- "File: Render project, using the most recent render settings, auto-close
-- render window" - the only render action that does not need a click.
local RENDER_COMMAND = 42230

local RENDER_STRINGS = { "RENDER_FILE", "RENDER_PATTERN", "RENDER_FORMAT" }
local RENDER_NUMBERS = {
  "RENDER_SETTINGS", "RENDER_BOUNDSFLAG", "RENDER_CHANNELS", "RENDER_SRATE",
  "RENDER_STARTPOS", "RENDER_ENDPOS", "RENDER_TAILFLAG", "RENDER_TAILMS",
  "RENDER_ADDTOPROJ", "RENDER_DITHER"
}

-- REAPER stores the sink type as a little-endian fourcc, so a decoded render
-- format config starts with the code spelled backwards. Only used to label the
-- configured format in a UI: the actual extension of a preview is discovered by
-- looking at what the render put on disk.
local FORMAT_NAMES = {
  evaw = "WAV", ffia = "AIFF", l3pm = "MP3", calf = "FLAC",
  vggo = "OGG", supO = "Opus", supo = "Opus", kpvw = "WavPack"
}

-- Every captured item is stamped "Beats (auto-stretch at tempo changes)", which
-- REAPER writes as BEAT 1 with IMPLIEDWARP beside it. Read off REAPER rather
-- than guessed, and not offered as a choice: the loading side already fits an
-- idea to whatever project it lands in, so this only governs what happens on
-- tempo changes afterwards - and there auto-stretch is simply what you want.
-- The alternatives are the behaviours that made a saved idea land wrong in the
-- first place, so there is nothing to gain by keeping them reachable.
local TIMEBASE = { beat = 1, warp = true }

local defaults = {
  root = "",
  render_format = "",
  channels = 2,
  samplerate = 0,
  tail_ms = 1200,
  include_folder_children = true,
  bounds = "auto"
}

local config = nil

--------------------------------------------------------------------------------
-- paths and small helpers
--------------------------------------------------------------------------------

local function with_slash(path)
  path = tostring(path or "")
  if path == "" then return path end
  if path:sub(-1) ~= sep and path:sub(-1) ~= "/" and path:sub(-1) ~= "\\" then
    path = path .. sep
  end
  return path
end

local function split_path(path)
  local dir, file = tostring(path or ""):match("^(.*[\\/])([^\\/]+)$")
  if not dir then return "", tostring(path or "") end
  return dir, file
end

local function split_ext(filename)
  local stem, ext = tostring(filename or ""):match("^(.*)%.([^%.]+)$")
  if not stem then return tostring(filename or ""), "" end
  return stem, ext
end

-- Windows, macOS and Linux disagree about what is legal in a filename, so this
-- takes the strictest set. Names come from a text field the user types in a
-- hurry, and a capture that fails on a colon is a lost idea.
local function sanitize(name)
  name = tostring(name or ""):gsub("[%c]", " ")
  name = name:gsub('[<>:"/\\|%?%*]', "-")
  name = name:gsub("%s+", " "):gsub("^%s+", ""):gsub("%s+$", "")
  name = name:gsub("%.+$", "")
  if name == "" then name = "Idea" end
  return name:sub(1, 120)
end

-- Ratings are stored as a plain number 0-5. Anything else - a hand-edited
-- sidecar, an older one with no rating at all - reads as unrated rather than
-- as an error, because a vault that refuses to list an idea over a typo in one
-- field is worse than one that shows it with no stars.
local function clamp_rating(value)
  local rating = math.floor(tonumber(value) or 0)
  if rating < 0 then rating = 0 end
  if rating > 5 then rating = 5 end
  return rating
end

local function read_file(path)
  local file = io.open(path, "rb")
  if not file then return nil end
  local body = file:read("*a")
  file:close()
  return body
end

local function write_file(path, body)
  local file = io.open(path, "wb")
  if not file then return false end
  file:write(body)
  file:close()
  return true
end

--------------------------------------------------------------------------------
-- config
--------------------------------------------------------------------------------

local function default_root()
  return with_slash(r.GetResourcePath() .. sep .. "TrackTemplates" .. sep .. "Idea Vault")
end

-- The vault lives under REAPER's own TrackTemplates tree by default, which
-- means the FX Browser's template panel lists these ideas with no extra work.
function Store.get_config()
  if config then return config end
  config = {}
  for key, value in pairs(defaults) do config[key] = value end
  local raw = r.GetExtState(EXT_SECTION, CONFIG_KEY)
  if raw and raw ~= "" then
    local ok, decoded = pcall(json.decode, raw)
    if ok and type(decoded) == "table" then
      for key in pairs(defaults) do
        if decoded[key] ~= nil and type(decoded[key]) == type(defaults[key]) then
          config[key] = decoded[key]
        end
      end
    end
  end
  return config
end

function Store.save_config()
  local ok, encoded = pcall(json.encode, Store.get_config())
  if not ok then return false end
  r.SetExtState(EXT_SECTION, CONFIG_KEY, encoded, true)
  return true
end

function Store.set(key, value)
  local cfg = Store.get_config()
  if defaults[key] == nil then return false end
  cfg[key] = value
  return Store.save_config()
end

function Store.root()
  local cfg = Store.get_config()
  local root = cfg.root
  if not root or root == "" then root = default_root() end
  return with_slash(root)
end

-- RecursiveCreateDirectory is idempotent, and there is no reliable "does this
-- directory exist" call in the API: EnumerateFiles with -1 clears the cache
-- rather than reporting anything, and an empty folder looks exactly like a
-- missing one. So the vault creates unconditionally and lets the first real
-- write be the thing that reports a bad path.
function Store.ensure_root()
  local root = Store.root()
  r.RecursiveCreateDirectory(root, 0)
  return root
end

--------------------------------------------------------------------------------
-- format label
--------------------------------------------------------------------------------

local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"

local function b64_head(data, bytes)
  data = tostring(data or ""):gsub("[^%w%+/=]", "")
  local out, bits, count = {}, 0, 0
  for i = 1, #data do
    local index = B64:find(data:sub(i, i), 1, true)
    if index then
      bits = bits * 64 + (index - 1)
      count = count + 1
      if count == 4 then
        out[#out + 1] = string.char(math.floor(bits / 65536) % 256,
                                    math.floor(bits / 256) % 256,
                                    bits % 256)
        bits, count = 0, 0
        if #out * 3 >= bytes then break end
      end
    end
  end
  return table.concat(out):sub(1, bytes)
end

local function format_label(blob)
  if not blob or blob == "" then return nil end
  return FORMAT_NAMES[b64_head(blob, 4)] or "Custom"
end

-- Returns a human label for the pinned preview format, or nil when the vault is
-- set to simply follow the project's own render format.
function Store.format_name()
  return format_label(Store.get_config().render_format)
end

-- What a capture would render to right now if nothing is pinned. Shown next to
-- the pin button so the choice is not made blind.
function Store.project_format_name()
  if not r.GetSetProjectInfo_String then return nil end
  local ok, value = r.GetSetProjectInfo_String(0, "RENDER_FORMAT", "", false)
  if not ok then return nil end
  return format_label(value)
end

function Store.follow_project_format()
  return Store.set("render_format", "")
end

-- Picks up the render format the project is currently set to. Building a format
-- config blob by hand is guesswork per codec, so the vault never invents one:
-- the user dials the format in once in the render dialog or Render Hub and
-- stores it here.
function Store.capture_format_from_project()
  if not r.GetSetProjectInfo_String then return false, "This REAPER build has no GetSetProjectInfo_String" end
  local ok, value = r.GetSetProjectInfo_String(0, "RENDER_FORMAT", "", false)
  if not ok or not value or value == "" then return false, "The project has no render format set yet" end
  Store.set("render_format", value)
  return true
end

--------------------------------------------------------------------------------
-- track collection and template writing
--------------------------------------------------------------------------------

-- A folder track on its own is an empty shell: the instrument, the MIDI and the
-- FX all live on its children. Selecting the folder and getting only the folder
-- back is never what the user meant, so children come along by default.
function Store.collect_tracks(include_children)
  local tracks = {}
  local total = r.CountTracks(0)
  local i = 0
  while i < total do
    local track = r.GetTrack(0, i)
    if r.IsTrackSelected(track) then
      tracks[#tracks + 1] = track
      local depth = r.GetMediaTrackInfo_Value(track, "I_FOLDERDEPTH")
      if include_children and depth == 1 then
        local level, j = 1, i + 1
        while j < total and level > 0 do
          local child = r.GetTrack(0, j)
          tracks[#tracks + 1] = child
          level = level + r.GetMediaTrackInfo_Value(child, "I_FOLDERDEPTH")
          j = j + 1
        end
        i = j - 1
      end
    end
    i = i + 1
  end
  return tracks
end

-- Stamps every item in a track chunk with an explicit timebase, replacing
-- whatever it had. A freshly read chunk says BEAT -1, which means "ask the
-- project" - and that is exactly why a saved idea used to land differently
-- depending on where you loaded it. Only the item's own top level is touched:
-- the SOURCE and TAKE blocks nested inside it are left alone.
local function apply_item_timebase(chunk)
  local spec = TIMEBASE
  local out = {}
  local depth, item_depth = 0, nil
  for line in (chunk .. "\n"):gmatch("([^\n]*)\n") do
    local trimmed = line:match("^%s*(.-)%s*$")
    local opening = trimmed:sub(1, 1) == "<"
    local closing = trimmed == ">"
    local drop = false
    if item_depth and depth == item_depth and not opening and not closing then
      local key = trimmed:match("^(%u+)")
      drop = key == "BEAT" or key == "IMPLIEDWARP"
    end
    if not drop then out[#out + 1] = line end
    if opening then
      depth = depth + 1
      if not item_depth and trimmed:match("^<ITEM") then
        item_depth = depth
        local indent = line:match("^(%s*)") or ""
        out[#out + 1] = indent .. "BEAT " .. tostring(spec.beat)
        if spec.warp then out[#out + 1] = indent .. "IMPLIEDWARP 1" end
      end
    elseif closing then
      if item_depth and depth == item_depth then item_depth = nil end
      depth = depth - 1
    end
  end
  return table.concat(out, "\n")
end

-- An .RTrackTemplate is literally the track state chunk, one <TRACK ...> block
-- per track, so writing one is writing what GetTrackStateChunk already returns.
-- Items and envelopes are part of that chunk, which is the whole reason this
-- can carry a MIDI performance where an .RfxChain cannot.
function Store.write_template(tracks, path)
  if not tracks or #tracks == 0 then return false, "No tracks to save" end
  local chunks = {}
  for _, track in ipairs(tracks) do
    local ok, chunk = r.GetTrackStateChunk(track, "", false)
    if not ok then return false, "Could not read the track chunk" end
    chunks[#chunks + 1] = apply_item_timebase(chunk)
  end
  if not write_file(path, table.concat(chunks, "\n") .. "\n") then
    return false, "Could not write " .. path
  end
  return true
end

--------------------------------------------------------------------------------
-- render
--------------------------------------------------------------------------------

local function get_string(key)
  if not r.GetSetProjectInfo_String then return "" end
  local ok, value = r.GetSetProjectInfo_String(0, key, "", false)
  return ok and value or ""
end

local function set_string(key, value)
  if not r.GetSetProjectInfo_String then return end
  r.GetSetProjectInfo_String(0, key, tostring(value or ""), true)
end

local function get_number(key)
  return tonumber(r.GetSetProjectInfo(0, key, 0, false)) or 0
end

local function set_number(key, value)
  r.GetSetProjectInfo(0, key, tonumber(value) or 0, true)
end

local function snapshot_render()
  local snap = { strings = {}, numbers = {} }
  for _, key in ipairs(RENDER_STRINGS) do snap.strings[key] = get_string(key) end
  for _, key in ipairs(RENDER_NUMBERS) do snap.numbers[key] = get_number(key) end
  return snap
end

local function restore_render(snap)
  for _, key in ipairs(RENDER_STRINGS) do set_string(key, snap.strings[key]) end
  for _, key in ipairs(RENDER_NUMBERS) do set_number(key, snap.numbers[key]) end
end

local function snapshot_solo()
  local snap = {}
  for i = 0, r.CountTracks(0) - 1 do
    local track = r.GetTrack(0, i)
    snap[#snap + 1] = { track = track, solo = r.GetMediaTrackInfo_Value(track, "I_SOLO") }
  end
  return snap
end

local function restore_solo(snap)
  for _, entry in ipairs(snap) do
    if r.ValidatePtr2(0, entry.track, "MediaTrack*") then
      r.SetMediaTrackInfo_Value(entry.track, "I_SOLO", entry.solo)
    end
  end
end

local function items_extent(tracks)
  local first, last
  for _, track in ipairs(tracks) do
    for i = 0, r.CountTrackMediaItems(track) - 1 do
      local item = r.GetTrackMediaItem(track, i)
      local pos = r.GetMediaItemInfo_Value(item, "D_POSITION")
      local stop = pos + r.GetMediaItemInfo_Value(item, "D_LENGTH")
      if not first or pos < first then first = pos end
      if not last or stop > last then last = stop end
    end
  end
  return first, last
end

-- Where the idea actually sounds. A MIDI item often starts well before its
-- first note (recorded from bar 1, played in at bar 5), and the preview used to
-- start with that silence. For a MIDI take the span runs from the first to the
-- end of the last unmuted note, kept inside the item; the render tail covers
-- the release. A looped item keeps its own end, since its notes repeat past
-- the source. Audio items, and MIDI items without notes, count as a whole.
local function midi_span(item, pos, stop)
  local take = r.GetActiveTake(item)
  if not take or not r.TakeIsMIDI(take) then return nil end
  local _, notes = r.MIDI_CountEvts(take)
  local first, last
  for n = 0, (notes or 0) - 1 do
    local ok, _, muted, sppq, eppq = r.MIDI_GetNote(take, n)
    if ok and not muted then
      local s = r.MIDI_GetProjTimeFromPPQPos(take, sppq)
      local e = r.MIDI_GetProjTimeFromPPQPos(take, eppq)
      if e > pos and s < stop then
        if not first or s < first then first = s end
        if not last or e > last then last = e end
      end
    end
  end
  if not first then return nil end
  first = math.max(pos, first)
  last = math.min(stop, last)
  if r.GetMediaItemInfo_Value(item, "B_LOOPSRC") == 1 then last = stop end
  if last <= first then return nil end
  return first, last
end

local function sound_extent(tracks)
  local first, last
  for _, track in ipairs(tracks) do
    for i = 0, r.CountTrackMediaItems(track) - 1 do
      local item = r.GetTrackMediaItem(track, i)
      local pos = r.GetMediaItemInfo_Value(item, "D_POSITION")
      local stop = pos + r.GetMediaItemInfo_Value(item, "D_LENGTH")
      local s, e = midi_span(item, pos, stop)
      s, e = s or pos, e or stop
      if not first or s < first then first = s end
      if not last or e > last then last = e end
    end
  end
  return first, last
end

-- Rendering into an existing folder and then asking what appeared is more
-- reliable than predicting the extension: the extension follows from the render
-- format config, and that is a binary blob the vault deliberately does not parse.
local function find_rendered(dir, base)
  r.EnumerateFiles(dir, -1)
  local i = 0
  while true do
    local filename = r.EnumerateFiles(dir, i)
    if not filename then break end
    local stem, ext = split_ext(filename)
    local lower = ext:lower()
    if stem == base and lower ~= "rtracktemplate" and lower ~= "tkidea" then
      return dir .. filename
    end
    i = i + 1
  end
  return nil
end

-- Master mix with only these tracks audible, never stems. Stems mode writes one
-- file per selected track, which is right for a multitrack bounce and wrong
-- here: the point of the preview is that it plays the idea back as one thing,
-- and a sidecar that names one preview file cannot describe five of them.
local function apply_render_settings(base, dir, cfg, bounds)
  set_string("RENDER_FILE", dir)
  set_string("RENDER_PATTERN", base)
  if cfg.render_format and cfg.render_format ~= "" then
    set_string("RENDER_FORMAT", cfg.render_format)
  end
  set_number("RENDER_SETTINGS", 0)
  set_number("RENDER_CHANNELS", cfg.channels or 2)
  set_number("RENDER_SRATE", cfg.samplerate or 0)
  set_number("RENDER_ADDTOPROJ", 0)
  set_number("RENDER_DITHER", 0)
  set_number("RENDER_BOUNDSFLAG", bounds.flag)
  if bounds.flag == 0 then
    set_number("RENDER_STARTPOS", bounds.start_pos or 0)
    set_number("RENDER_ENDPOS", bounds.end_pos or 0)
  end
  local tail = tonumber(cfg.tail_ms) or 0
  set_number("RENDER_TAILMS", tail)
  -- The tail flag is a bitmask over bounds modes rather than a plain on/off,
  -- so every mode gets the tail and the bounds choice above stays free.
  set_number("RENDER_TAILFLAG", tail > 0 and 15 or 0)
end

local function range_label(prefix, start_pos, end_pos)
  if not start_pos or not end_pos then return prefix end
  return string.format("%s (%.1fs - %.1fs)", prefix, start_pos, end_pos)
end

-- A time selection shorter than this is a stray drag in the ruler, not a
-- decision about what to capture.
local MIN_TIMESEL = 0.25

-- What the preview covers. "auto" means the idea's own items: a capture is of a
-- phrase, and the song around it is not part of it.
--
-- A time selection is honoured only when it is genuinely sitting on that phrase.
-- One left behind somewhere else in the song used to win outright - and there is
-- nearly always one left behind somewhere - so the render was aimed at a stretch
-- of project with nothing on it and produced a preview of the right length, in
-- the right format, containing silence. Nothing said so: the file existed, its
-- duration was not zero, and every check passed. That is the failure this rule
-- and the peak scan further down exist to stop.
local function resolve_bounds(cfg, tracks)
  local mode = cfg.bounds or "auto"
  if mode == "project" then return { flag = 1, label = "the whole project" } end

  local sel_start, sel_end = r.GetSet_LoopTimeRange(false, false, 0, 0, false)
  local has_selection = sel_start and sel_end and sel_end > sel_start
  if mode == "timesel" then
    if has_selection then
      return { flag = 2, start_pos = sel_start, end_pos = sel_end,
               label = range_label("the time selection", sel_start, sel_end) }
    end
    return { flag = 1, label = "the whole project - there is no time selection" }
  end

  local first, last = sound_extent(tracks)
  local has_items = first and last and last > first
  local on_the_idea = (not has_items) or (sel_start < last and sel_end > first)
  if has_selection and (sel_end - sel_start) >= MIN_TIMESEL and on_the_idea then
    -- A selection may cut the idea down, but never pads it with the silence
    -- around the notes: a loop range over the whole item used to put the empty
    -- bars before the first note back into the preview.
    if has_items then
      local s, e = math.max(sel_start, first), math.min(sel_end, last)
      if e - s >= MIN_TIMESEL then
        return { flag = 0, start_pos = s, end_pos = e,
                 label = range_label("the time selection, trimmed to the notes", s, e) }
      end
    end
    return { flag = 2, start_pos = sel_start, end_pos = sel_end,
             label = range_label("the time selection", sel_start, sel_end) }
  end
  if has_items then
    return { flag = 0, start_pos = first, end_pos = last,
             label = range_label("the notes and items on these tracks", first, last) }
  end
  return { flag = 1, label = "the whole project - these tracks have no items" }
end

-- Solo is exclusive: everything that is not soloed goes quiet, and that
-- includes the buses the idea's own tracks route through. Master/parent send
-- off plus an explicit send into a sub-bus is a routing style REAPER is
-- perfectly happy with, but the solo cut the path and the render came out
-- silent. So follow the signal downstream from every track in the idea and
-- solo whatever it passes through on its way to the master.
local function routing_chain(tracks)
  local in_idea, seen, queue, buses = {}, {}, {}, {}
  local reaches_master = false
  for _, track in ipairs(tracks) do
    in_idea[track] = true
    if not seen[track] then seen[track] = true; queue[#queue + 1] = track end
  end
  local function push(dest)
    if not dest or seen[dest] then return end
    seen[dest] = true
    queue[#queue + 1] = dest
    if not in_idea[dest] then buses[#buses + 1] = dest end
  end
  local head = 1
  while head <= #queue do
    local track = queue[head]
    head = head + 1
    if r.GetMediaTrackInfo_Value(track, "B_MAINSEND") == 1 then
      -- No parent folder means this send lands on the master itself.
      local parent = r.GetParentTrack(track)
      if parent then push(parent) else reaches_master = true end
    end
    for i = 0, (r.GetTrackNumSends(track, 0) or 0) - 1 do
      local muted = r.GetTrackSendInfo_Value(track, 0, i, "B_MUTE")
      if muted == nil or muted == 0 then
        push(r.GetTrackSendInfo_Value(track, 0, i, "P_DESTTRACK"))
      end
    end
  end
  return buses, reaches_master
end

local function folder_children(track)
  local out = {}
  if r.GetMediaTrackInfo_Value(track, "I_FOLDERDEPTH") ~= 1 then return out end
  local total = r.CountTracks(0)
  -- IP_TRACKNUMBER is 1-based, so it is already the 0-based index of the track
  -- after this one - the first child.
  local level = 1
  local j = math.floor(r.GetMediaTrackInfo_Value(track, "IP_TRACKNUMBER"))
  while j < total and level > 0 do
    local child = r.GetTrack(0, j)
    out[#out + 1] = child
    level = level + r.GetMediaTrackInfo_Value(child, "I_FOLDERDEPTH")
    j = j + 1
  end
  return out
end

-- Soloing a folder track plays the whole folder, so a sub-bus that doubles as a
-- folder parent would drag its other children into the preview. Those get muted
-- for the length of the render - only the ones that are neither part of the
-- idea nor carrying its signal.
local function folder_bystanders(tracks, buses)
  local keep = {}
  for _, track in ipairs(tracks) do keep[track] = true end
  for _, track in ipairs(buses) do keep[track] = true end
  local out, added = {}, {}
  for _, bus in ipairs(buses) do
    for _, child in ipairs(folder_children(bus)) do
      if not keep[child] and not added[child] then
        added[child] = true
        out[#out + 1] = child
      end
    end
  end
  return out
end

local function snapshot_mute(tracks)
  local snap = {}
  for _, track in ipairs(tracks) do
    snap[#snap + 1] = { track = track, mute = r.GetMediaTrackInfo_Value(track, "B_MUTE") }
  end
  return snap
end

local function restore_mute(snap)
  for _, entry in ipairs(snap) do
    if r.ValidatePtr2(0, entry.track, "MediaTrack*") then
      r.SetMediaTrackInfo_Value(entry.track, "B_MUTE", entry.mute)
    end
  end
end

-- Anything under -80 dB is silence for this purpose: a render that produced
-- nothing but dither or a plugin's noise floor is still a preview of nothing.
local SILENCE_FLOOR = 0.0001
local PEAK_RATE = 40
local PEAK_MAX_POINTS = 4096

-- Whether a rendered preview actually carries signal. Duration cannot answer
-- that: a render aimed at an empty stretch of project comes back the right
-- length, in the right format, and silent - which is exactly what a wrong range,
-- a mute upstream or an instrument that never received its MIDI produces, and
-- the one failure the capture could not see.
--
-- Returns true, false, or nil for "cannot say". Nil matters: a build without
-- these functions, or a file whose peaks are not available, must never be
-- reported as a silent preview. Only a scan that really ran and really found
-- nothing says false.
local function preview_has_signal(path)
  if not r.PCM_Source_CreateFromFile or not r.PCM_Source_GetPeaks or not r.new_array then return nil end
  local source = r.PCM_Source_CreateFromFile(path)
  if not source then return nil end
  local answer = nil
  local ok = pcall(function()
    local length = tonumber((r.GetMediaSourceLength(source))) or 0
    local channels = math.floor(tonumber(r.GetMediaSourceNumChannels and r.GetMediaSourceNumChannels(source)) or 0)
    if length <= 0 or channels <= 0 then return end
    local rate, points = PEAK_RATE, math.ceil(length * PEAK_RATE)
    if points > PEAK_MAX_POINTS then
      points = PEAK_MAX_POINTS
      rate = points / length
    end
    if points < 1 then return end
    -- Peaks come back interleaved in blocks - maximums, then minimums, then the
    -- extra type, which is not asked for here. Three blocks are allocated so a
    -- build that writes one anyway cannot run past the end of the buffer.
    local buf = r.new_array(points * channels * 3)
    buf.clear()
    -- The low 20 bits of the return value are how many peak points came back.
    -- Zero means the peaks were not available, not that the file is quiet.
    local returned = r.PCM_Source_GetPeaks(source, rate, 0, channels, points, 0, buf) & 0xFFFFF
    if returned <= 0 then return end
    local peak = 0
    for i = 1, points * channels * 2 do
      local value = math.abs(buf[i] or 0)
      if value > peak then peak = value end
    end
    answer = peak > SILENCE_FLOOR
  end)
  if r.PCM_Source_Destroy then r.PCM_Source_Destroy(source) end
  if not ok then return nil end
  return answer
end

-- Renders the given tracks to one preview file and puts every project setting
-- it touched back the way it found it, including the solo states.
function Store.render_preview(tracks, base, dir, cfg)
  cfg = cfg or Store.get_config()
  if not tracks or #tracks == 0 then return nil, "No tracks to render" end
  if not r.GetSetProjectInfo_String then return nil, "This REAPER build has no GetSetProjectInfo_String" end

  local render_snapshot = snapshot_render()
  local solo_snapshot = snapshot_solo()
  local bounds = resolve_bounds(cfg, tracks)
  local buses, reaches_master = routing_chain(tracks)
  local mute_snapshot = snapshot_mute(folder_bystanders(tracks, buses))

  r.PreventUIRefresh(1)
  for _, entry in ipairs(solo_snapshot) do
    r.SetMediaTrackInfo_Value(entry.track, "I_SOLO", 0)
  end
  for _, track in ipairs(tracks) do
    r.SetMediaTrackInfo_Value(track, "I_SOLO", 1)
  end
  for _, track in ipairs(buses) do
    r.SetMediaTrackInfo_Value(track, "I_SOLO", 1)
  end
  for _, entry in ipairs(mute_snapshot) do
    r.SetMediaTrackInfo_Value(entry.track, "B_MUTE", 1)
  end
  apply_render_settings(base, dir, cfg, bounds)

  local ok, err = pcall(r.Main_OnCommand, RENDER_COMMAND, 0)

  restore_render(render_snapshot)
  restore_solo(solo_snapshot)
  restore_mute(mute_snapshot)
  r.PreventUIRefresh(-1)
  r.UpdateArrange()

  if not ok then return nil, tostring(err) end
  local path = find_rendered(dir, base)
  if not path then return nil, "The render produced no file - check the render format settings" end
  if not reaches_master then
    return path, "Nothing on these tracks reaches the master, so the preview is silent - check the master/parent send and the sends out of them"
  end
  -- Said with the range in it on purpose. "The preview is silent" sends someone
  -- looking at their routing; "it rendered 41.2s - 47.8s and found nothing
  -- there" tells them in one line that the render was pointed at the wrong part
  -- of the project, which is the likelier of the two by some way.
  if preview_has_signal(path) == false then
    return path, "The preview rendered silence. It covered " .. tostring(bounds.label or "the render range") ..
      " - check that the idea is inside that range and audible with the other tracks quiet"
  end
  return path
end

--------------------------------------------------------------------------------
-- sidecar
--------------------------------------------------------------------------------

local function media_length(path)
  if not path or not r.PCM_Source_CreateFromFile then return nil end
  local source = r.PCM_Source_CreateFromFile(path)
  if not source then return nil end
  local length = r.GetMediaSourceLength(source)
  r.PCM_Source_Destroy(source)
  return length
end

local function track_names(tracks)
  local names = {}
  for _, track in ipairs(tracks) do
    local _, name = r.GetTrackName(track)
    names[#names + 1] = name or ""
  end
  return names
end

-- Every file in the vault that belongs to one idea, found by basename instead
-- of by what the sidecar records. The sidecar names exactly one preview, but a
-- capture can leave more than one file behind: a project with a secondary
-- render format writes two audio files per render, and REAPER drops a
-- .reapeaks cache next to any preview it has drawn. Delete and rename work off
-- this list so nothing with the idea's name is left behind.
local function owned_files(root, base)
  local out = {}
  base = tostring(base or "")
  if base == "" then return out end
  local lower = base:lower()
  local prefix = lower .. "."
  r.EnumerateFiles(root, -1)
  local i = 0
  while true do
    local filename = r.EnumerateFiles(root, i)
    if not filename then break end
    local name = filename:lower()
    if name == lower or name:sub(1, #prefix) == prefix then
      out[#out + 1] = filename
    end
    i = i + 1
  end
  return out
end

-- Any file on the basename counts as taken, not just the template and the
-- sidecar: a stray preview left over from an older delete would otherwise let a
-- new capture reuse the name, and find_rendered would then hand the new idea
-- the old audio.
local function unique_base(root, base)
  local candidate, n = base, 2
  while #owned_files(root, candidate) > 0 do
    candidate = base .. " (" .. n .. ")"
    n = n + 1
    if n > 999 then break end
  end
  return candidate
end

-- Paths are rebuilt from the vault root on every read, so they are deliberately
-- not written out: a sidecar carrying absolute paths turns the whole vault into
-- something that breaks the moment the folder moves or lands on another machine.
local PERSISTED = {
  "schema", "name", "description", "tags", "bpm", "timesig_num", "timesig_den",
  "created", "tracks", "track_count", "template", "preview", "duration",
  "source_project", "rating", "preview_lead", "preview_range"
}

local function serialize(idea)
  local out = {}
  for _, key in ipairs(PERSISTED) do out[key] = idea[key] end
  return out
end

function Store.write_sidecar(idea)
  local ok, encoded = pcall(json.encode, serialize(idea))
  if not ok then return false, "Could not encode the sidecar" end
  if not write_file(idea.sidecar_path or "", encoded) then
    return false, "Could not write " .. tostring(idea.sidecar_path)
  end
  return true
end

function Store.read_sidecar(path)
  local body = read_file(path)
  if not body then return nil end
  local ok, decoded = pcall(json.decode, body)
  if not ok or type(decoded) ~= "table" then return nil end
  return decoded
end

--------------------------------------------------------------------------------
-- capture
--------------------------------------------------------------------------------

-- opts: name, description, tags (array), render (bool, default true)
--
-- Returns the idea table, or nil plus a message. A failed render is not a failed
-- capture: the template is on disk either way, and losing the performance
-- because a codec was misconfigured would defeat the point.
function Store.capture(opts)
  opts = opts or {}
  local cfg = Store.get_config()
  local tracks = Store.collect_tracks(cfg.include_folder_children)
  if #tracks == 0 then return nil, "Select the track you want to keep first" end

  local root = Store.ensure_root()
  local base = unique_base(root, sanitize(opts.name ~= "" and opts.name or nil))
  local template_path = root .. base .. TEMPLATE_EXT

  local ok, err = Store.write_template(tracks, template_path)
  if not ok then return nil, err end

  local position = r.GetCursorPosition()
  -- Returns num, denom, tempo - no leading retval, unlike most of the API.
  local timesig_num, timesig_den = r.TimeMap_GetTimeSigAtTime(0, position)
  local idea = {
    schema = SCHEMA,
    name = base,
    description = tostring(opts.description or ""),
    tags = type(opts.tags) == "table" and opts.tags or {},
    rating = clamp_rating(opts.rating),
    bpm = r.Master_GetTempo(),
    timesig_num = timesig_num,
    timesig_den = timesig_den,
    created = os.date("!%Y-%m-%dT%H:%M:%SZ"),
    tracks = track_names(tracks),
    track_count = #tracks,
    template = base .. TEMPLATE_EXT,
    preview = "",
    duration = 0,
    source_project = select(2, r.EnumProjects(-1, "")) or "",
    template_path = template_path,
    sidecar_path = root .. base .. SIDECAR_EXT
  }

  local warning = nil
  if opts.render ~= false then
    -- Read before the render, from the same state it will use: how far after
    -- the preview's first sample the idea's first item starts. Swapping an
    -- inserted preview for its tracks lines them up by this.
    local bounds = resolve_bounds(cfg, tracks)
    local first = items_extent(tracks)
    if first then idea.preview_lead = first - (bounds.start_pos or 0) end
    idea.preview_range = bounds.label
    local preview_path, render_note = Store.render_preview(tracks, base, root, cfg)
    warning = render_note
    if preview_path then
      idea.preview = select(2, split_path(preview_path))
      idea.preview_path = preview_path
      idea.duration = media_length(preview_path) or 0
      -- A file that carries no audio at all is worth saying out loud: the
      -- capture looks like it worked and the preview plays back nothing.
      if idea.duration <= 0 and not warning then
        warning = "The preview rendered empty - check the routing and the render settings"
      end
    end
  end

  local written, write_err = Store.write_sidecar(idea)
  if not written then return nil, write_err or "Could not write the sidecar" end
  return idea, warning
end

--------------------------------------------------------------------------------
-- reading the vault back
--------------------------------------------------------------------------------

local function hydrate(idea, root)
  idea.tags = type(idea.tags) == "table" and idea.tags or {}
  idea.rating = clamp_rating(idea.rating)
  idea.template_path = root .. (idea.template or "")
  idea.sidecar_path = root .. (idea.name or "") .. SIDECAR_EXT
  idea.preview_path = idea.preview ~= "" and (root .. idea.preview) or nil
  idea.has_template = idea.template_path ~= root and r.file_exists(idea.template_path)
  idea.has_preview = idea.preview_path ~= nil and r.file_exists(idea.preview_path)
  return idea
end

function Store.list()
  local root = Store.root()
  local ideas = {}
  r.EnumerateFiles(root, -1)
  local i = 0
  while true do
    local filename = r.EnumerateFiles(root, i)
    if not filename then break end
    if filename:sub(-#SIDECAR_EXT):lower() == SIDECAR_EXT then
      local idea = Store.read_sidecar(root .. filename)
      if idea then ideas[#ideas + 1] = hydrate(idea, root) end
    end
    i = i + 1
  end
  -- Newest first, name as tiebreaker: two ideas captured in the same second
  -- would otherwise shuffle between refreshes.
  table.sort(ideas, function(a, b)
    local a_time, b_time = tostring(a.created or ""), tostring(b.created or "")
    if a_time ~= b_time then return a_time > b_time end
    return tostring(a.name or "") < tostring(b.name or "")
  end)
  return ideas
end

-- The play rate that makes a preview sit in the current project's grid. The
-- tempo comes from the sidecar, so this works for any format the render made.
function Store.preview_rate(idea, project_bpm)
  local recorded = tonumber(idea and idea.bpm)
  project_bpm = tonumber(project_bpm) or r.Master_GetTempo()
  if not recorded or recorded <= 0 or not project_bpm or project_bpm <= 0 then return 1.0 end
  return project_bpm / recorded
end

function Store.tempo_differs(idea, project_bpm)
  local recorded = tonumber(idea and idea.bpm)
  project_bpm = tonumber(project_bpm) or r.Master_GetTempo()
  if not recorded or recorded <= 0 or not project_bpm or project_bpm <= 0 then return false end
  return math.abs(recorded - project_bpm) > 0.01
end

-- A track template carries no tempo of its own - there is not a single TEMPO
-- line in one. Item positions and lengths are stored in seconds and read
-- against whatever tempo map is in place when the tracks arrive, and the MIDI
-- inside follows that map too. So the tempo has to be set before the template
-- lands, not after, or the items sit at second-positions that no longer line up
-- with the phrase they were played as.
function Store.apply_tempo(idea)
  local bpm = tonumber(idea and idea.bpm)
  if not bpm or bpm <= 0 or not r.SetCurrentBPM then return false end
  r.SetCurrentBPM(0, bpm, false)
  return true
end

-- Commas separate tags, whitespace does not: "melodic, dark pad" is two tags,
-- one of which is two words. Splitting on spaces as well would make every
-- multi-word tag unwritable, and at a hundred ideas the tags that pay for
-- themselves are the ones specific enough to have a space in them.
function Store.parse_tags(text)
  if type(text) == "table" then
    local copy = {}
    for _, tag in ipairs(text) do copy[#copy + 1] = tostring(tag) end
    text = table.concat(copy, ",")
  end
  local tags, seen = {}, {}
  for part in tostring(text or ""):gmatch("[^,]+") do
    local tag = part:gsub("%s+", " "):gsub("^%s+", ""):gsub("%s+$", "")
    local key = tag:lower()
    if tag ~= "" and not seen[key] then
      seen[key] = true
      tags[#tags + 1] = tag
    end
  end
  return tags
end

function Store.tags_text(idea)
  return table.concat((idea and idea.tags) or {}, ", ")
end

-- Every tag in the vault with how often it is used, alphabetical. Alphabetical
-- rather than by count on purpose: a row of chips that reorders itself as you
-- tag is a row you cannot learn the shape of.
function Store.all_tags(ideas)
  local counts, order = {}, {}
  for _, idea in ipairs(ideas or {}) do
    for _, tag in ipairs(idea.tags or {}) do
      local key = tostring(tag):lower()
      if not counts[key] then
        counts[key] = { tag = tostring(tag), count = 0 }
        order[#order + 1] = counts[key]
      end
      counts[key].count = counts[key].count + 1
    end
  end
  table.sort(order, function(a, b) return a.tag:lower() < b.tag:lower() end)
  return order
end

local function tag_set(idea)
  local set = {}
  for _, tag in ipairs(idea.tags or {}) do set[tostring(tag):lower()] = true end
  return set
end

-- filters (all optional): tags and exclude_tags as arrays, min_rating a number.
-- Tags are ANDed - an idea has to carry every tag that is lit - because the
-- point of tagging one idea "melodic" and "pad" is to be able to ask for both
-- at once. One excluded tag is enough to drop it.
function Store.matches(idea, query, filters)
  filters = filters or {}
  if clamp_rating(idea.rating) < clamp_rating(filters.min_rating) then return false end
  -- "Untagged" is not a tag, so it cannot live in the tag list: it matches on
  -- the absence of every tag, which is the one thing a list of tags to look for
  -- can never express. It is the chip you need most while retagging a vault,
  -- because it is the pile of ideas that still wants doing.
  local untagged = #(idea.tags or {}) == 0
  if filters.untagged == "only" and not untagged then return false end
  if filters.untagged == "exclude" and untagged then return false end
  local wanted = filters.tags or {}
  local unwanted = filters.exclude_tags or {}
  if #wanted > 0 or #unwanted > 0 then
    local set = tag_set(idea)
    for _, tag in ipairs(wanted) do
      if not set[tostring(tag):lower()] then return false end
    end
    for _, tag in ipairs(unwanted) do
      if set[tostring(tag):lower()] then return false end
    end
  end
  query = tostring(query or ""):lower()
  if query == "" then return true end
  local haystack = table.concat({
    tostring(idea.name or ""),
    tostring(idea.description or ""),
    table.concat(idea.tags or {}, " "),
    table.concat(idea.tracks or {}, " ")
  }, " "):lower()
  for word in query:gmatch("%S+") do
    if not haystack:find(word, 1, true) then return false end
  end
  return true
end

-- Sorted in place. Name is the tiebreaker everywhere, so two ideas captured in
-- the same second or sitting on the same rating keep a fixed order between
-- refreshes instead of swapping places.
function Store.sort_ideas(ideas, by, ascending)
  local function name_of(idea) return tostring(idea.name or ""):lower() end
  -- Sorting by tag means sorting by the first one an idea carries, which is the
  -- one that was typed first and the only one that can lead when an idea has
  -- four. Untagged ideas go to the bottom in both directions: they are not a
  -- tag that sorts before "ambient", they are the ones this sort cannot place.
  if by == "tag" then
    table.sort(ideas, function(a, b)
      local ta, tb = (a.tags or {})[1], (b.tags or {})[1]
      if (ta == nil) ~= (tb == nil) then return tb == nil end
      if ta and tb then
        ta, tb = tostring(ta):lower(), tostring(tb):lower()
        if ta ~= tb then
          if ascending then return ta < tb end
          return ta > tb
        end
      end
      return name_of(a) < name_of(b)
    end)
    return ideas
  end
  local key
  if by == "name" then
    key = name_of
  elseif by == "rating" then
    key = function(idea) return clamp_rating(idea.rating) end
  elseif by == "duration" then
    key = function(idea) return tonumber(idea.duration) or 0 end
  else
    key = function(idea) return tostring(idea.created or "") end
  end
  table.sort(ideas, function(a, b)
    local ka, kb = key(a), key(b)
    if ka ~= kb then
      if ascending then return ka < kb end
      return ka > kb
    end
    return name_of(a) < name_of(b)
  end)
  return ideas
end

--------------------------------------------------------------------------------
-- acting on an idea
--------------------------------------------------------------------------------

-- A track's items, collected before any of them is moved. REAPER keeps a
-- track's item list sorted by position, so moving one item past another
-- renumbers them: walking the list by index while moving would then shift
-- some items twice and skip others. Exactly that scattered the MIDI items of
-- multi-item ideas on a swap whenever the audio sat later than the bar the
-- idea was captured at (a move earlier keeps the order, a single item has
-- nothing to pass). Reported by sridhar.
local function track_items(track)
  local items = {}
  for j = 0, r.CountTrackMediaItems(track) - 1 do
    items[#items + 1] = r.GetTrackMediaItem(track, j)
  end
  return items
end

local SCALED_ITEM_KEYS = { "D_POSITION", "D_LENGTH", "D_FADEINLEN", "D_FADEOUTLEN", "D_SNAPOFFSET" }

-- A track template records no tempo of its own - not one TEMPO line, no stretch
-- markers - so its items arrive as raw seconds and REAPER has nothing to
-- convert them from. The item timebase only governs what happens on tempo
-- changes after they are in; at the moment of import it can do nothing.
--
-- The sidecar is the only thing that knows, so the fitting happens here.
-- Positions and lengths scale by the tempo ratio, and audio takes get the
-- matching playrate so the sound still fills the new length - with the take's
-- preserve-pitch flag holding the pitch. Source offsets are deliberately left
-- alone: length times rate is unchanged, so the same piece of audio is used.
-- MIDI takes keep their rate, because their notes are ticks and already play at
-- the project tempo; only their item boundaries need moving.
local function fit_items_to_tempo(tracks, ratio)
  local count = 0
  for _, track in ipairs(tracks) do
    for _, item in ipairs(track_items(track)) do
      for _, key in ipairs(SCALED_ITEM_KEYS) do
        local value = r.GetMediaItemInfo_Value(item, key)
        if value and value ~= 0 then r.SetMediaItemInfo_Value(item, key, value * ratio) end
      end
      for k = 0, r.CountTakes(item) - 1 do
        local take = r.GetTake(item, k)
        if take and not r.TakeIsMIDI(take) then
          local rate = r.GetMediaItemTakeInfo_Value(take, "D_PLAYRATE")
          if rate and rate > 0 then
            r.SetMediaItemTakeInfo_Value(take, "D_PLAYRATE", rate / ratio)
          end
        end
      end
      count = count + 1
    end
  end
  return count
end

-- Track envelope points sit on the project timeline in plain seconds - the same
-- timeline the items were just moved along - so automation would otherwise stay
-- behind where the performance used to be. This covers FX parameter envelopes
-- too, since those are track envelopes as far as the API is concerned.
--
-- Take envelopes are deliberately not touched: their points live in take time,
-- and length times rate came out unchanged, so they still line up with the
-- audio they were drawn against.
local function fit_envelopes_to_tempo(tracks, ratio)
  local count = 0
  for _, track in ipairs(tracks) do
    for e = 0, r.CountTrackEnvelopes(track) - 1 do
      local env = r.GetTrackEnvelope(track, e)
      local points = r.CountEnvelopePoints(env)
      for p = 0, points - 1 do
        local ok, time, value, shape, tension, selected = r.GetEnvelopePoint(env, p)
        -- Sorting is held off until the whole lane is scaled, or a point moved
        -- past its neighbour would renumber the ones still to be read.
        if ok then
          r.SetEnvelopePoint(env, p, time * ratio, value, shape, tension, selected, true)
        end
      end
      if points > 0 then
        r.Envelope_SortPoints(env)
        count = count + 1
      end
    end
  end
  return count
end

-- opts.match_tempo sets the project tempo to the idea's before the tracks land,
-- inside the same undo block so one press of Ctrl+Z takes both back. Otherwise
-- the items are fitted to the project instead, unless opts.fit_tempo is false.
local function track_set()
  local set = {}
  for i = 0, r.CountTracks(0) - 1 do set[r.GetTrack(0, i)] = true end
  return set
end

-- The tracks a template just added, in project order. Found by difference
-- rather than by index: a template lands below the selected track, not
-- necessarily at the bottom of the project.
local function tracks_added_since(before)
  local added = {}
  for i = 0, r.CountTracks(0) - 1 do
    local track = r.GetTrack(0, i)
    if not before[track] then added[#added + 1] = track end
  end
  return added
end

-- The ratio that fits an idea recorded at one tempo into the project's, or
-- nil when they already agree (or either is unknown).
local function tempo_ratio(idea)
  local recorded = tonumber(idea and idea.bpm)
  local project_bpm = r.Master_GetTempo()
  if not recorded or recorded <= 0 or not project_bpm or project_bpm <= 0 then return nil end
  local ratio = recorded / project_bpm
  if math.abs(ratio - 1) < 0.0001 then return nil end
  return ratio
end

function Store.load(idea, opts)
  if not idea or not idea.template_path or not r.file_exists(idea.template_path) then
    return false, "The template file is missing"
  end
  local before = track_set()
  local matching = opts and opts.match_tempo
  local ratio = nil
  if not matching and (not opts or opts.fit_tempo ~= false) then ratio = tempo_ratio(idea) end

  r.PreventUIRefresh(1)
  r.Undo_BeginBlock()
  if matching then Store.apply_tempo(idea) end
  r.Main_openProject(idea.template_path)
  local added = tracks_added_since(before)
  if ratio then
    fit_items_to_tempo(added, ratio)
    fit_envelopes_to_tempo(added, ratio)
  end
  local first_new = added[1]
  if first_new then r.SetOnlyTrackSelected(first_new) end
  r.Undo_EndBlock("Load idea: " .. tostring(idea.name or ""), -1)
  r.PreventUIRefresh(-1)
  r.TrackList_AdjustWindows(false)
  r.UpdateArrange()
  return true
end

-- Marks on an inserted preview, so it can later be swapped for the tracks it
-- was rendered from. They live in the project file with the item, which means
-- a preview copied, pasted or saved with the song still knows its idea.
local EXT_IDEA_ID = "P_EXT:TK_IDEA_VAULT_ID"
local EXT_IDEA_NAME = "P_EXT:TK_IDEA_VAULT_NAME"
local EXT_OWN_TRACK = "P_EXT:TK_IDEA_VAULT_TRACK"

-- The preview on its own, as one audio item: the part as it was played,
-- without the instruments and FX that made it, so it costs no CPU. A new
-- track goes below the last selected one (REAPER's own habit for inserting
-- media), or at the bottom when nothing is selected or opts.at_end is set.
--
-- opts.track     put it on this track instead of a new one
-- opts.position  project time; the edit cursor when absent
-- opts.rate      play rate, from preview_rate() when the caller locks to the
--                project tempo; pitch is preserved, so a 96 BPM idea in a
--                120 BPM song lands in the grid without being transposed
-- opts.at_end    a new track goes to the bottom of the project
function Store.insert_preview(idea, opts)
  opts = opts or {}
  if not idea or not idea.preview_path or not r.file_exists(idea.preview_path) then
    return nil, "This idea has no preview file"
  end
  local rate = tonumber(opts.rate) or 1.0
  if rate <= 0 then rate = 1.0 end
  local position = tonumber(opts.position) or r.GetCursorPosition()
  if position < 0 then position = 0 end

  -- Peaks first, on a throwaway source: an item whose source has no peak file
  -- yet draws as an empty box until something makes REAPER look again.
  if r.PCM_Source_BuildPeaks then
    local probe = r.PCM_Source_CreateFromFile(idea.preview_path)
    if probe then
      r.PCM_Source_BuildPeaks(probe, 0)
      if r.PCM_Source_Destroy then r.PCM_Source_Destroy(probe) end
    end
  end

  r.PreventUIRefresh(1)
  r.Undo_BeginBlock()
  local track = opts.track
  local created = false
  if not track then
    local index = r.CountTracks(0)
    if not opts.at_end then
      for i = r.CountSelectedTracks(0) - 1, 0, -1 do
        local selected = r.GetSelectedTrack(0, i)
        if selected then
          index = math.floor(r.GetMediaTrackInfo_Value(selected, "IP_TRACKNUMBER"))
          break
        end
      end
    end
    r.InsertTrackAtIndex(index, true)
    track = r.GetTrack(0, index)
    if track then
      r.GetSetMediaTrackInfo_String(track, "P_NAME", tostring(idea.name or "Idea"), true)
      created = true
    end
  end

  local item = track and r.AddMediaItemToTrack(track) or nil
  local take = item and r.AddTakeToMediaItem(item) or nil
  local source = take and r.PCM_Source_CreateFromFile(idea.preview_path) or nil
  if not source then
    if item then r.DeleteTrackMediaItem(track, item) end
    if created then r.DeleteTrack(track) end
    r.Undo_EndBlock("Insert idea preview", -1)
    r.PreventUIRefresh(-1)
    return nil, "Could not open " .. tostring(idea.preview or idea.preview_path)
  end
  r.SetMediaItemTake_Source(take, source)
  r.GetSetMediaItemTakeInfo_String(take, "P_NAME", tostring(idea.name or ""), true)
  -- The tag swap_for_tracks reads back. "created" is the idea's stable id, as
  -- a rename changes the name; the name stays as the fallback for ideas that
  -- somehow have no timestamp.
  r.GetSetMediaItemTakeInfo_String(take, EXT_IDEA_ID, tostring(idea.created or ""), true)
  r.GetSetMediaItemTakeInfo_String(take, EXT_IDEA_NAME, tostring(idea.name or ""), true)
  if created then r.GetSetMediaTrackInfo_String(track, EXT_OWN_TRACK, "1", true) end
  if math.abs(rate - 1) > 0.0001 then
    r.SetMediaItemTakeInfo_Value(take, "D_PLAYRATE", rate)
    r.SetMediaItemTakeInfo_Value(take, "B_PPITCH", 1)
  end
  local length = (r.GetMediaSourceLength(source)) or tonumber(idea.duration) or 1
  r.SetMediaItemInfo_Value(item, "D_POSITION", position)
  r.SetMediaItemInfo_Value(item, "D_LENGTH", math.max(0.01, length / rate))
  r.SelectAllMediaItems(0, false)
  r.SetMediaItemSelected(item, true)
  r.SetOnlyTrackSelected(track)
  -- A nudge and back: the cheapest way found (in the Media Browser) to make
  -- the arrange draw the new item's waveform straight away.
  r.UpdateItemInProject(item)
  r.SetMediaItemInfo_Value(item, "D_POSITION", position + 0.0001)
  r.UpdateItemInProject(item)
  r.SetMediaItemInfo_Value(item, "D_POSITION", position)
  r.UpdateItemInProject(item)
  r.PreventUIRefresh(-1)
  -- The nudge alone is not enough: the item often stayed an empty box until it
  -- was inserted a few times over. The Media Browser ends every insert with
  -- these two actions and its waveforms appear at once, so this does the same,
  -- after the UI refresh is back on. The new item is the only one selected, so
  -- the rebuild touches nothing else.
  r.Main_OnCommand(40047, 0)  -- Peaks: Build any missing peaks
  r.Main_OnCommand(40441, 0)  -- Peaks: Rebuild peaks for selected items
  r.Undo_EndBlock("Insert idea preview: " .. tostring(idea.name or ""), -1)
  if r.UpdateTimeline then r.UpdateTimeline() end
  r.TrackList_AdjustWindows(false)
  r.UpdateArrange()
  return item, nil, created
end

--------------------------------------------------------------------------------
-- swapping an inserted preview for the real tracks
--------------------------------------------------------------------------------

local function take_ext(take, key)
  local ok, value = r.GetSetMediaItemTakeInfo_String(take, key, "", false)
  if ok and value and value ~= "" then return value end
  return nil
end

-- The selected items that are Idea Vault previews: { item, id, name } each.
-- Only the active take counts - a preview comped under another take is not
-- what the item is playing.
function Store.preview_items()
  local out = {}
  for i = 0, r.CountSelectedMediaItems(0) - 1 do
    local item = r.GetSelectedMediaItem(0, i)
    local take = item and r.GetActiveTake(item)
    if take then
      local id, name = take_ext(take, EXT_IDEA_ID), take_ext(take, EXT_IDEA_NAME)
      if id or name then out[#out + 1] = { item = item, id = id, name = name } end
    end
  end
  return out
end

local function find_idea(ideas, id, name)
  if id then
    for _, idea in ipairs(ideas) do
      if tostring(idea.created or "") == id then return idea end
    end
  end
  if name then
    for _, idea in ipairs(ideas) do
      if idea.name == name then return idea end
    end
  end
  return nil
end

local function earliest_item(tracks)
  local first = nil
  for _, track in ipairs(tracks) do
    for j = 0, r.CountTrackMediaItems(track) - 1 do
      local pos = r.GetMediaItemInfo_Value(r.GetTrackMediaItem(track, j), "D_POSITION")
      if not first or pos < first then first = pos end
    end
  end
  return first
end

-- Moves everything on these tracks along the timeline: items, track envelope
-- points (FX parameter lanes included) and automation items.
local function shift_tracks(tracks, offset)
  if math.abs(offset) < 1e-9 then return end
  for _, track in ipairs(tracks) do
    for _, item in ipairs(track_items(track)) do
      r.SetMediaItemInfo_Value(item, "D_POSITION", r.GetMediaItemInfo_Value(item, "D_POSITION") + offset)
    end
    for e = 0, r.CountTrackEnvelopes(track) - 1 do
      local env = r.GetTrackEnvelope(track, e)
      local points = r.CountEnvelopePoints(env)
      for p = 0, points - 1 do
        local ok, time, value, shape, tension, selected = r.GetEnvelopePoint(env, p)
        if ok then r.SetEnvelopePoint(env, p, time + offset, value, shape, tension, selected, true) end
      end
      if points > 0 then r.Envelope_SortPoints(env) end
      -- Automation items have no handle, only an index into a list REAPER
      -- also keeps sorted, so they are moved in the order that never lets one
      -- pass another: from the last one backwards when moving later.
      if r.CountAutomationItems then
        local count = r.CountAutomationItems(env)
        local first, last, step = 0, count - 1, 1
        if offset > 0 then first, last, step = count - 1, 0, -1 end
        for a = first, last, step do
          local pos = r.GetSetAutomationItemInfo(env, a, "D_POSITION", 0, false)
          r.GetSetAutomationItemInfo(env, a, "D_POSITION", pos + offset, true)
        end
      end
    end
  end
end

-- One preview item out, the tracks it was rendered from in, lined up so the
-- part plays where the audio did. Called inside the caller's undo block.
local function swap_one(entry, ideas)
  local item = entry.item
  if not r.ValidatePtr2(0, item, "MediaItem*") then return false, "gone" end
  local idea = find_idea(ideas, entry.id, entry.name)
  if not idea then return false, "missing", entry.name end
  if not idea.has_template then return false, "no_template", idea.name end

  -- Where the preview's first sample sits in the project. A trimmed start
  -- (D_STARTOFFS, in source seconds) moves that point left of the item edge.
  local take = r.GetActiveTake(item)
  local rate = take and r.GetMediaItemTakeInfo_Value(take, "D_PLAYRATE") or 1
  if not rate or rate <= 0 then rate = 1 end
  local startoffs = take and r.GetMediaItemTakeInfo_Value(take, "D_STARTOFFS") or 0
  local anchor = r.GetMediaItemInfo_Value(item, "D_POSITION") - startoffs / rate

  local host = r.GetMediaItem_Track(item)
  local _, own = r.GetSetMediaTrackInfo_String(host, EXT_OWN_TRACK, "", false)
  -- The template goes in below the preview's track, so the parts end up next
  -- to where the audio was rather than at the bottom of the song.
  r.SetOnlyTrackSelected(host)
  local before = track_set()
  r.Main_openProject(idea.template_path)
  local added = tracks_added_since(before)
  if #added == 0 then return false, "no_tracks", idea.name end

  local ratio = tempo_ratio(idea)
  if ratio then
    fit_items_to_tempo(added, ratio)
    fit_envelopes_to_tempo(added, ratio)
  end
  -- Measured from the first item wherever the template put it, not from an
  -- absolute time: depending on a preference, REAPER may offset a template's
  -- items to the edit cursor. preview_lead is how far after the preview's
  -- first sample that item started at capture; ideas from before it was
  -- recorded read 0, which is right unless the render used a time selection.
  local first = earliest_item(added)
  if first then
    local lead = (tonumber(idea.preview_lead) or 0) * (ratio or 1)
    shift_tracks(added, anchor + lead - first)
  end

  r.DeleteTrackMediaItem(host, item)
  -- The track Insert audio made for this preview goes too, once it is empty:
  -- it was only ever a holder for the audio. A track the user chose keeps
  -- everything else that is on it.
  if own == "1" and r.CountTrackMediaItems(host) == 0 then r.DeleteTrack(host) end
  r.SetOnlyTrackSelected(added[1])
  return true, nil, idea.name
end

-- Every selected preview item swapped for its idea's tracks, in one undo
-- step. Returns swapped count and a list of { name, why } for the ones that
-- could not be swapped.
function Store.swap_for_tracks(entries)
  entries = entries or Store.preview_items()
  if #entries == 0 then return 0, {} end
  local ideas = Store.list()
  local swapped, failed = 0, {}
  r.PreventUIRefresh(1)
  r.Undo_BeginBlock()
  for _, entry in ipairs(entries) do
    local ok, why, name = swap_one(entry, ideas)
    if ok then swapped = swapped + 1
    elseif why ~= "gone" then failed[#failed + 1] = { name = name or "?", why = why } end
  end
  r.Undo_EndBlock(swapped == 1 and "Swap idea preview for its tracks"
    or ("Swap " .. swapped .. " idea previews for their tracks"), -1)
  r.PreventUIRefresh(-1)
  r.TrackList_AdjustWindows(false)
  r.UpdateArrange()
  return swapped, failed
end

function Store.swap_failure_text(failed)
  local reasons = {
    missing = "is no longer in the vault",
    no_template = "has lost its track template",
    no_tracks = "has a template with no tracks in it"
  }
  local lines = {}
  for _, f in ipairs(failed or {}) do
    lines[#lines + 1] = tostring(f.name) .. " " .. (reasons[f.why] or "could not be swapped")
  end
  return table.concat(lines, "; ")
end

local function move_file(from, to)
  if not from or from == "" or from == to then return true end
  if not r.file_exists(from) then return true end
  os.rename(from, to)
  return not r.file_exists(from)
end

function Store.rename(idea, new_name)
  local root = Store.root()
  -- Settling on the wanted name before uniquifying, because unique_base sees
  -- this idea's own files: renaming something to the name it already has would
  -- otherwise silently turn it into "name (2)".
  local wanted = sanitize(new_name)
  if wanted == idea.name then return true end
  local base = unique_base(root, wanted)
  local _, preview_file = split_path(idea.preview_path or "")
  local _, preview_ext = split_ext(preview_file)

  -- The sidecar is not renamed with the rest: it is rewritten under the new
  -- name below, and the old one has to go or the vault lists the idea twice.
  local old_base = tostring(idea.name or "")
  for _, filename in ipairs(owned_files(root, old_base)) do
    local suffix = filename:sub(#old_base + 1)
    if suffix:lower() ~= SIDECAR_EXT then
      move_file(root .. filename, root .. base .. suffix)
    end
  end
  -- Fallbacks for a sidecar that points at files off the basename, which a
  -- hand-edited one can.
  if idea.has_template then move_file(idea.template_path, root .. base .. TEMPLATE_EXT) end
  if idea.has_preview and preview_ext ~= "" then
    move_file(idea.preview_path, root .. base .. "." .. preview_ext)
  end
  os.remove(idea.sidecar_path)

  idea.name = base
  idea.template = base .. TEMPLATE_EXT
  idea.preview = preview_ext ~= "" and (base .. "." .. preview_ext) or ""
  idea.sidecar_path = root .. base .. SIDECAR_EXT
  hydrate(idea, root)
  return Store.write_sidecar(idea)
end

function Store.update(idea)
  return Store.write_sidecar(idea)
end

-- Description, tags and rating live in the sidecar alone, so changing them
-- touches no template and no preview - which is why these are edits and
-- renaming is not.
function Store.set_meta(idea, description, tags)
  if not idea then return false, "No idea to edit" end
  idea.description = tostring(description or "")
  idea.tags = Store.parse_tags(tags)
  return Store.write_sidecar(idea)
end

-- Adds or removes tags across a whole list of ideas in one pass. Ideas that
-- already carry the tag (or already lack it) are left alone rather than
-- rewritten, so the count that comes back is the number of sidecars that
-- actually changed - which is what a status line should say.
--
-- Returns changed, failed.
function Store.tag_ideas(ideas, tags, mode)
  tags = Store.parse_tags(tags)
  if #tags == 0 then return 0, 0 end
  local removing = mode == "remove"
  local changed, failed = 0, 0
  for _, idea in ipairs(ideas or {}) do
    local current = idea.tags or {}
    local next_tags, present = {}, {}
    for _, tag in ipairs(current) do present[tostring(tag):lower()] = true end
    if removing then
      local drop = {}
      for _, tag in ipairs(tags) do drop[tostring(tag):lower()] = true end
      for _, tag in ipairs(current) do
        if not drop[tostring(tag):lower()] then next_tags[#next_tags + 1] = tag end
      end
    else
      for _, tag in ipairs(current) do next_tags[#next_tags + 1] = tag end
      for _, tag in ipairs(tags) do
        if not present[tostring(tag):lower()] then
          next_tags[#next_tags + 1] = tag
          present[tostring(tag):lower()] = true
        end
      end
    end
    if #next_tags ~= #current then
      idea.tags = next_tags
      local ok = Store.write_sidecar(idea)
      if ok then changed = changed + 1 else failed = failed + 1 end
    end
  end
  return changed, failed
end

-- Renames a tag everywhere it occurs, and renaming onto a tag that already
-- exists merges the two - which is the same operation from the user's side:
-- "melodic" and "melodics" were always meant to be one thing. An empty target
-- removes the tag from every idea instead.
--
-- Returns changed, failed.
function Store.rename_tag(ideas, from, to)
  from = tostring(from or "")
  if from == "" then return 0, 0 end
  local key = from:lower()
  local target = Store.parse_tags(to)[1]
  local changed, failed = 0, 0
  for _, idea in ipairs(ideas or {}) do
    local current = idea.tags or {}
    local carries = false
    for _, tag in ipairs(current) do
      if tostring(tag):lower() == key then carries = true; break end
    end
    if carries then
      local next_tags, seen = {}, {}
      for _, tag in ipairs(current) do
        -- Spelled out rather than written as "matched and target or tag": with
        -- an empty target that idiom quietly falls through to the old tag, and
        -- deleting a tag from the whole vault would rewrite every sidecar
        -- while changing nothing in any of them.
        local replacement = tag
        if tostring(tag):lower() == key then replacement = target end
        if replacement then
          local rkey = tostring(replacement):lower()
          if not seen[rkey] then
            seen[rkey] = true
            next_tags[#next_tags + 1] = replacement
          end
        end
      end
      idea.tags = next_tags
      local ok = Store.write_sidecar(idea)
      if ok then changed = changed + 1 else failed = failed + 1 end
    end
  end
  return changed, failed
end

function Store.set_rating(idea, rating)
  if not idea then return false, "No idea to rate" end
  idea.rating = clamp_rating(rating)
  return Store.write_sidecar(idea)
end

-- Returns ok, leftovers, message. Deleting only the three paths the sidecar
-- names left the extra files a capture can produce behind, so this clears
-- everything on the basename. os.remove is also allowed to fail quietly - a
-- preview REAPER still has open will not go on Windows - so what survives is
-- handed back rather than swallowed.
function Store.delete(idea)
  if not idea then return false, {}, "No idea to delete" end
  local root = Store.root()
  local targets, seen = {}, {}
  local function add(path)
    if not path or path == "" then return end
    local key = path:lower()
    if seen[key] then return end
    seen[key] = true
    targets[#targets + 1] = path
  end
  for _, filename in ipairs(owned_files(root, idea.name)) do add(root .. filename) end
  add(idea.template_path)
  add(idea.preview_path)
  add(idea.sidecar_path)

  local left = {}
  for _, path in ipairs(targets) do
    os.remove(path)
    if r.file_exists(path) then left[#left + 1] = path end
  end
  if #left > 0 then
    local _, filename = split_path(left[1])
    local message = "Could not delete " .. filename
    if #left > 1 then message = message .. " and " .. (#left - 1) .. " more file(s)" end
    return false, left, message
  end
  return true, left
end

return Store
