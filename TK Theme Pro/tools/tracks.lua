-- @noindex
-- TK Theme Pro: which tracks are shown (the list key of the strip above the tracks). Show only the tracks of
-- one kind, go back to how it was, and views of your own. The views and how it was are kept in the project,
-- by the tracks themselves: renaming or moving a track changes nothing.
local r = reaper
local V = { EXT = "TK Theme Pro views" }
local GLOBAL = "TK Theme Pro Toolbar"          -- (the tool bar's: Mixer follows)

local function num(tr, key) return math.floor(r.GetMediaTrackInfo_Value(tr, key)) end
local function id_of(tr) return (r.GetTrackGUID(tr):gsub("[{}%-]", "")) end
local function get(key)
  local ok, v = r.GetProjExtState(0, V.EXT, key)
  return ok ~= 0 and v or ""
end
local function set(key, v) r.SetProjExtState(0, V.EXT, key, v or "") end

-- ---------------------------------------------------------------- how it is now

-- every track: { tr, id, tcp and mix (shown there: 1 or 0), fold (0 open, 1 small, 2 closed), folder }
local function now()
  local list = {}
  for i = 0, r.CountTracks(0) - 1 do
    local tr = r.GetTrack(0, i)
    list[#list + 1] = { tr = tr, id = id_of(tr), tcp = num(tr, "B_SHOWINTCP"), mix = num(tr, "B_SHOWINMIXER"),
      fold = num(tr, "I_FOLDERCOMPACT"), folder = num(tr, "I_FOLDERDEPTH") == 1 }
  end
  return list
end
local function encode(list)
  local t = {}
  for _, k in ipairs(list) do t[#t + 1] = ("%s%d%d%d"):format(k.id, k.tcp, k.mix, k.fold) end
  return table.concat(t, ",")
end
local function decode(text)
  local map = {}
  for one in text:gmatch("[^,]+") do
    local id, a, b, c = one:match("^(%x+)(%d)(%d)(%d)$")
    if id then map[id] = { tcp = tonumber(a), mix = tonumber(b), fold = tonumber(c) } end
  end
  return map
end
local function all_shown(list)
  for _, k in ipairs(list) do if k.tcp == 0 then return false end end
  return true
end
-- a number for what is shown and where, whatever the order of the tracks; and how many the arrange view hides
local function mark()
  local h, n = 0, 0
  for i = 0, r.CountTracks(0) - 1 do
    local tr = r.GetTrack(0, i)
    local tcp, mix = num(tr, "B_SHOWINTCP"), num(tr, "B_SHOWINMIXER")
    if tcp == 0 then n = n + 1 end
    h = h + (tonumber(r.GetTrackGUID(tr):sub(2, 9), 16) * 4 + tcp * 2 + mix) * 0x5851F42D4C957F2D
  end
  return ("%x"):format(h), n
end
-- REAPER's undo changes the tracks but not what is kept here, so that follows the tracks: "now" is the choice
-- that is on ("" none), "last" the last one, "was" and "shown" the marks before and after it.
-- Gives how many tracks are hidden, and whether the choice is there just as it was made.
function V.hidden()
  local h, n = mark()
  local shown = h == get("shown")
  if get("now") ~= "" then
    if h == get("was") then set("now", "") end
  elseif shown and h ~= get("was") then set("now", get("last")) end
  return n, shown
end
function V.follows() return r.GetExtState(GLOBAL, "views_mixer") ~= "0" end
function V.active()                            -- the choice that is on, by its name
  local _, shown = V.hidden()
  return shown and get("now") or ""
end
function V.can_back() V.hidden() return get("now") ~= "" end

-- What a choice starts from: how it was before the first one. When everything is shown (Show all tracks, or
-- the track manager), that is how it is now.
local function base(list)
  if not V.can_back() or all_shown(list) then return nil end
  return decode(get("before"))
end

-- ---------------------------------------------------------------- changing it

local function change(text, act)
  r.Undo_BeginBlock2(0)
  r.PreventUIRefresh(1)
  act()
  r.PreventUIRefresh(-1)
  r.TrackList_AdjustWindows(false)
  r.UpdateArrange()
  r.Undo_EndBlock2(0, text, 1 | 8)
end
local function put(k, tcp, mix, fold)
  if tcp ~= k.tcp then r.SetMediaTrackInfo_Value(k.tr, "B_SHOWINTCP", tcp) end
  if mix ~= k.mix then r.SetMediaTrackInfo_Value(k.tr, "B_SHOWINMIXER", mix) end
  if k.folder and fold ~= k.fold then r.SetMediaTrackInfo_Value(k.tr, "I_FOLDERCOMPACT", fold) end
end
local function choice(list, name, text, act)  -- (list: how it was before it)
  if not base(list) then set("before", encode(list)) set("was", (mark())) end
  change(text, act)
  set("shown", (mark()))
  set("now", name)
  set("last", name)
end

-- ---------------------------------------------------------------- the kinds

local function content(tr)                     -- which kinds of items: midi, audio
  local midi, audio = false, false
  for i = 0, r.CountTrackMediaItems(tr) - 1 do
    local take = r.GetActiveTake(r.GetTrackMediaItem(tr, i))
    if take then
      if r.TakeIsMIDI(take) then midi = true else audio = true end
      if midi and audio then break end
    end
  end
  return midi, audio
end
local function kinds(k)                        -- by its items; an empty track by its instrument or its input
  if k.midi == nil then
    k.midi, k.audio = content(k.tr)
    if not k.midi and not k.audio then
      local input = num(k.tr, "I_RECINPUT")
      k.midi = r.TrackFX_GetInstrument(k.tr) >= 0 or input >= 0 and input & 4096 ~= 0
      k.audio = not k.midi and not k.folder
    end
  end
  return k
end
V.KINDS = {
  { "Selected tracks", function(k) return r.IsTrackSelected(k.tr) end },
  { "Tracks with items", function(k) return r.CountTrackMediaItems(k.tr) > 0 end },
  { "Record-armed tracks", function(k) return num(k.tr, "I_RECARM") == 1 end },
  { "MIDI tracks", function(k) return kinds(k).midi end },
  { "Audio tracks", function(k) return kinds(k).audio end },
  { "Folders", function(k) return k.folder end },
}
-- the tracks of each kind, of those that were shown: { name, how many, a function that shows them }
function V.kinds()
  local list = now()
  local was = base(list)
  local function there(k)
    if not was then return k.tcp == 1 end
    return not was[k.id] or was[k.id].tcp == 1
  end
  local out = {}
  for i, kind in ipairs(V.KINDS) do
    local n = 0
    for _, k in ipairs(list) do if there(k) and kind[2](k) then n = n + 1 end end
    out[i] = { kind[1], n, function() V.only(i) end }
  end
  return out
end
function V.only(i)
  local kind, list = V.KINDS[i], now()
  local was = base(list)
  local by, want, unfold = {}, {}, {}
  for _, k in ipairs(list) do
    by[k.id] = k
    local w = was and was[k.id]
    if w then k.was = w else k.was = { tcp = was and 1 or k.tcp, mix = was and 1 or k.mix, fold = k.fold } end
  end
  local any
  for _, k in ipairs(list) do
    if k.was.tcp == 1 and kind[2](k) then
      want[k.id], any = true, true
      local up = r.GetParentTrack(k.tr)        -- its folders stay with it, open
      while up do
        local id = id_of(up)
        if by[id].was.tcp == 1 then want[id] = true end
        unfold[id] = true
        up = r.GetParentTrack(up)
      end
    end
  end
  if not any then return end
  local follow = V.follows()
  choice(list, "kind " .. kind[1], "Show only: " .. kind[1], function()
    for _, k in ipairs(list) do
      local mix = k.mix
      if follow then mix = want[k.id] and k.was.mix or 0 end
      put(k, want[k.id] and 1 or 0, mix, unfold[k.id] and 0 or k.was.fold)
    end
  end)
end

-- ---------------------------------------------------------------- back, and all

function V.back()
  local was, follow = decode(get("before")), V.follows()
  change("Tracks shown as before", function()
    for _, k in ipairs(now()) do
      local w = was[k.id] or { tcp = 1, mix = 1, fold = k.fold }       -- a new track is shown
      put(k, w.tcp, follow and w.mix or k.mix, w.fold)
    end
  end)
  set("now", "")
end
function V.all()
  local list = now()
  choice(list, "all", "Show all tracks", function()
    for _, k in ipairs(list) do put(k, 1, V.follows() and 1 or k.mix, k.fold) end
  end)
end
function V.set_follow(yes)
  r.SetExtState(GLOBAL, "views_mixer", yes and "1" or "0", true)
  local list = now()
  local was = base(list)
  if not was then return end
  change("Mixer follows: " .. (yes and "on" or "off"), function()
    for _, k in ipairs(list) do              -- off: the mixer as it was; on: only what the arrange view shows
      local w = was[k.id]
      local mix = w and w.mix or 1
      if yes and k.tcp == 0 then mix = 0 end
      put(k, k.tcp, mix, k.fold)
    end
  end)
  set("shown", (mark()))
end

-- ---------------------------------------------------------------- views of your own

function V.views()                             -- { key, name, how many tracks it shows, map }
  local list, there = {}, {}
  for i = 0, r.CountTracks(0) - 1 do there[id_of(r.GetTrack(0, i))] = true end
  local i = 0
  while true do
    local ok, key = r.EnumProjExtState(0, V.EXT, i)
    if not ok then break end
    key = key:lower()
    local tracks, name = get(key):match("^([^;]*);(.+)$")       -- (the list itself cuts off a long value)
    if key:match("^v%d+$") and name then
      local map, n = decode(tracks), 0
      for id, w in pairs(map) do if w.tcp == 1 and there[id] then n = n + 1 end end
      list[#list + 1] = { key = key, name = name, n = n, map = map }
    end
    i = i + 1
  end
  table.sort(list, function(a, b) return a.key < b.key end)
  return list
end
function V.show(view)
  local list, follow = now(), V.follows()
  choice(list, "view " .. view.name, "Track view: " .. view.name, function()
    for _, k in ipairs(list) do
      local w = view.map[k.id] or { tcp = 0, mix = 0, fold = k.fold }
      put(k, w.tcp, follow and w.mix or k.mix, w.fold)
    end
  end)
end
function V.clean(name) return (name:gsub("[%c;]", " "):match("^%s*(.-)%s*$")) end
function V.save(name)                          -- under a name that is there already: that one anew
  name = V.clean(name)
  if name == "" then return end
  local key, last = nil, 0
  for _, v in ipairs(V.views()) do
    if v.name == name then key = v.key end
    last = math.max(last, tonumber(v.key:match("%d+")) or 0)
  end
  set(key or ("v%04d"):format(last + 1), encode(now()) .. ";" .. name)
  if V.can_back() then
    set("now", "view " .. name)
    set("last", "view " .. name)
    set("shown", (mark()))
  end
  r.MarkProjectDirty(0)
end
function V.remove(view)
  set(view.key, "")
  for _, key in ipairs({ "now", "last" }) do if get(key) == "view " .. view.name then set(key, "own") end end
  r.MarkProjectDirty(0)
end

-- ---------------------------------------------------------------- the menu (rows as in the strips)

function V.rows()
  local on = V.active()
  local rows = { { "Show only", head = true } }
  for _, k in ipairs(V.kinds()) do
    rows[#rows + 1] = { ("%s  (%d)"):format(k[1], k[2]), k[3], on == "kind " .. k[1], k[2] == 0 }
  end
  rows[#rows + 1] = false
  rows[#rows + 1] = { "Back to how it was", V.back, false, not V.can_back() }
  rows[#rows + 1] = { "Show all tracks", V.all, false, (V.hidden()) == 0 }
  rows[#rows + 1] = false
  local views, gone = V.views(), {}
  rows[#rows + 1] = { "My views", head = true }
  for _, v in ipairs(views) do
    rows[#rows + 1] = { ("%s  (%d)"):format(v.name, v.n), function() V.show(v) end, on == "view " .. v.name, v.n == 0 }
    gone[#gone + 1] = { v.name, function()     -- (REAPER's undo doesn't bring it back)
      if r.ShowMessageBox('Delete the view "' .. v.name .. '"? The tracks stay as they are.', "TK Theme Pro", 1) == 1 then V.remove(v) end
    end }
  end
  rows[#rows + 1] = { "Save this view...", function()
    local ok, name = r.GetUserInputs("Save this view", 1, "Name,extrawidth=80", on:match("^view (.+)$") or "")
    if not ok then return end
    for _, v in ipairs(views) do
      if v.name == V.clean(name) and r.ShowMessageBox('Replace the view "' .. v.name .. '" by what is shown now?', "TK Theme Pro", 1) ~= 1 then return end
    end
    V.save(name)
  end, false, r.CountTracks(0) == 0 }
  if #gone > 0 then rows[#rows + 1] = { "Delete a view", sub = gone } end
  rows[#rows + 1] = false
  rows[#rows + 1] = { "Mixer follows", function() V.set_follow(not V.follows()) end, V.follows() }
  rows[#rows + 1] = { "Track manager...", 40906 }
  return rows
end
return V
