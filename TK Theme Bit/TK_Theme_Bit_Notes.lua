-- @noindex
-- A track's notes, for the Inspector and the Devices panel: which of the places where a track can have notes is
-- read and written. Nothing here needs another script or extension to be installed.
--   "tk"      the note TK Notes and TK Workbench share (on the track itself; notes/TK_Notes_Store.lua is a copy
--             of their own store, they agree on the format). One block of it is shown, the rest is left alone
--   "reaper"  REAPER's own track notes (P_NOTES, REAPER 7.58 and later)
--   "sws"     the SWS extension's, where Bit kept them before: still read, and written when there is nothing else
-- The choice (ExtState "TK Theme Bit" / "notes_in"): "" automatic, "reaper" or "tk".
local r = reaper
local N = { EXT = "TK Theme Bit", KEY = "notes_in", OWNER = "tk_bit" }
local MARK = "P_EXT:TK_BIT_NOTES"              -- (where Bit wrote this track's note: an emptied one stays empty)
local dir = debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or ""

local Store
do
  local ok, s = pcall(dofile, dir .. "notes/TK_Notes_Store.lua")
  if ok and type(s) == "table" and s.has_json and s.has_json() then Store = s end
end

function N.mode()
  local v = r.GetExtState(N.EXT, N.KEY)
  return (v == "reaper" or v == "tk") and v or "auto"
end
function N.set_mode(v)
  if v == "auto" then r.DeleteExtState(N.EXT, N.KEY, true) else r.SetExtState(N.EXT, N.KEY, v, true) end
  N.last = nil
end
local apps
function N.has_apps()                          -- (TK Notes or TK Workbench beside us)
  if apps == nil then
    apps = r.file_exists(dir .. "../FX/TK_NOTES.lua") or r.file_exists(dir .. "../TK Workbench/TK_Workbench.lua")
  end
  return apps
end

local function clean(s) return (tostring(s or ""):gsub("\r\n", "\n"):gsub("\r", "\n")) end
local function field(tr, key)
  local ok, v = r.GetSetMediaTrackInfo_String(tr, key, "", false)
  return ok and v or "", ok
end
local function context(tr) return { kind = "track", project = 0, guid = r.GetTrackGUID(tr), track = tr } end
-- the block that is shown: the first with text, else the first
local function shown(doc)
  for k, b in ipairs(doc.blocks) do if b.body:match("%S") then return b, k end end
  return doc.blocks[1], 1
end
local function filled(doc)
  for _, b in ipairs(doc.blocks) do if b.body:match("%S") or #b.images > 0 or #b.strokes > 0 then return true end end
  return false
end

-- the shared note: its document, or false when there is one that this version cannot read (then it is not touched)
local seen = {}
local function shared(tr)
  if not Store then return nil end
  local raw = field(tr, "P_EXT:" .. Store.TRACK_PEXT_KEY)
  if raw == "" then                             -- (not adopted yet: what the two kept before, only read)
    local ctx = context(tr)
    local ok, doc = pcall(function() return Store.read_legacy_tk(ctx, N.OWNER) or Store.read_legacy_wb(ctx, N.OWNER) end)
    return ok and doc and #doc.blocks > 0 and doc or nil
  end
  if seen.raw ~= raw then
    local ok, doc = pcall(Store.load, context(tr), N.OWNER)
    seen.raw, seen.doc = raw, ok and doc and doc.version <= Store.FORMAT_VERSION and doc or false
  end
  return seen.doc
end

-- where its note is, and where one that is written goes
local function find(tr)
  local mode, mark = N.mode(), field(tr, MARK)
  local own, own_ok = field(tr, "P_NOTES")
  local doc = nil
  if mode ~= "reaper" then doc = shared(tr) end
  local tk_ok = Store ~= nil and doc ~= false
  if doc and (filled(doc) or mark == "tk" or mode == "tk") and doc.blocks[1] then
    local b, k = shown(doc)
    return { where = "tk", to = "tk", id = b.id, text = clean(b.body), title = b.title, at = k, count = #doc.blocks }
  end
  local sws = r.NF_GetSWSTrackNotes and clean(r.NF_GetSWSTrackNotes(tr)) or ""
  local to
  if mode == "tk" then to = tk_ok and "tk"
  elseif mode == "reaper" then to = own_ok and "reaper"
  elseif own ~= "" or mark == "reaper" then to = own_ok and "reaper"
  elseif N.has_apps() then to = tk_ok and "tk" end
  to = to or own_ok and "reaper" or r.NF_SetSWSTrackNotes and "sws" or tk_ok and "tk" or nil
  if to == "reaper" and (own ~= "" or mark == "reaper") then return { where = "reaper", to = to, text = clean(own) } end
  if sws ~= "" and mark ~= to then return { where = "sws", to = to, text = sws } end
  return { where = to, to = to, text = "" }
end

-- a track's note, looked up once a second: { text, where, to, title, at, count }
function N.get(tr)
  local g, now = r.GetTrackGUID(tr), r.time_precise()
  local l = N.last
  if not l or l.guid ~= g or l.track ~= tr or now - l.t > 1 or now < l.t then
    l = find(tr)
    l.guid, l.track, l.t = g, tr, now
    N.last = l
  end
  return l
end
local NAMES = { tk = "TK Notes / TK Workbench", reaper = "REAPER's track notes", sws = "SWS's track notes" }
function N.tip(tr)
  local n = N.get(tr)
  if n.text == "" then return "Notes of this track: click to write" .. (n.to and "\nKept in " .. NAMES[n.to] or "") end
  local from = "From " .. NAMES[n.where] .. ((n.count or 1) > 1 and (": \"%s\" (%d of %d)"):format(n.title, n.at, n.count) or "")
  return n.text .. "\n\n" .. from
end

-- from: what N.get gave when the writing began. A shared note that was changed elsewhere in the meantime keeps
-- that text; this one then comes as a note beside it
local function write_shared(tr, text, from)
  local ctx = context(tr)
  local doc = Store.ensure(ctx, N.OWNER)
  local b
  for _, x in ipairs(doc.blocks) do if x.id == from.id then b = x end end
  if not b and from.where == "tk" then          -- (an old note gets its id when it is adopted: found by its text)
    for _, x in ipairs(doc.blocks) do if not b and clean(x.body) == from.text then b = x end end
  end
  if not b and #doc.blocks > 0 and not filled(doc) then b = doc.blocks[1] end
  if b and clean(b.body) ~= (from.where == "tk" and from.text or "") and clean(b.body) ~= text then b = nil end
  if b then
    b.body, b.updated_at = text, os.time()
  else
    b = Store.new_block("Notes", text, "bit")
    doc.blocks[#doc.blocks + 1] = b
  end
  return Store.save(ctx, doc, N.OWNER)
end
function N.set(tr, text, from)
  if not r.ValidatePtr2(0, tr, "MediaTrack*") then return false end
  from = from or N.get(tr)
  text = clean(text)
  if text == from.text or not from.to then return false end
  N.last = nil
  local ok = true
  if from.to == "tk" then
    local fine, done = pcall(write_shared, tr, text, from)
    ok = fine and done
  elseif from.to == "reaper" then r.GetSetMediaTrackInfo_String(tr, "P_NOTES", text, true)
  else r.NF_SetSWSTrackNotes(tr, text) end
  if not ok then return false end
  if from.to ~= "sws" then r.GetSetMediaTrackInfo_String(tr, MARK, from.to, true) end
  r.MarkProjectDirty(0)
  r.Undo_OnStateChangeEx2(0, "Track notes", 1, -1)
  return true
end

N.MODES = { { "auto", "Automatic", "A track's own note, wherever it is. A new one goes to TK Notes / TK Workbench\nwhen you have one of those, else to REAPER's track notes" },
  { "reaper", "REAPER's track notes" }, { "tk", "TK Notes / TK Workbench" } }
function N.menu(head, item, ctx)
  head("Track notes")
  for _, m in ipairs(N.MODES) do
    if item(m[2] .. "##notesin", nil, N.mode() == m[1]) then N.set_mode(m[1]) end
    if m[3] and r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, m[3]) end
  end
end
return N
