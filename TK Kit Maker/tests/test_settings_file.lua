-- Long settings go to files; a value that REAPER's settings mangled is read back
-- as its first complete value, once, and then taken out of REAPER's settings.

local KIT = assert(TEST_DIR, "run these through tests/run_all.py") .. "/../"
package.path = KIT .. "?.lua;" .. package.path

local TMP = (os.getenv("TEMP") or "."):gsub("\\", "/") .. "/tkkm_settingsfile"
os.execute('rmdir /s /q "' .. TMP:gsub("/", "\\") .. '" 2>nul')
os.execute('mkdir "' .. TMP:gsub("/", "\\") .. '" 2>nul')
local ext, deleted = {}, {}
local writable = true
reaper = {
  GetResourcePath = function() return writable and TMP or "Q:/no/such/place" end,
  RecursiveCreateDirectory = function(d) os.execute('mkdir "' .. d:gsub("/", "\\") .. '" 2>nul') end,
  GetExtState = function(s, k) return ext[s .. "/" .. k] or "" end,
  SetExtState = function(s, k, v) ext[s .. "/" .. k] = v end,
  HasExtState = function(s, k) return ext[s .. "/" .. k] ~= nil end,
  DeleteExtState = function(s, k, p) ext[s .. "/" .. k] = nil deleted[#deleted + 1] = k .. (p and "!" or "") end,
}
local json = require("core.json")
local F = require("core.settings_file")
local Store = require("core.browser_store")

local n, fail = 0, 0
local function check(label, ok, got)
  n = n + 1
  if not ok then fail = fail + 1 print("FAIL: " .. label .. "  (got " .. tostring(got) .. ")") end
end
local function file(name) local f = io.open(F.path(name), "rb") if not f then return nil end local s = f:read("a") f:close() return s end

-- What REAPER made of it: the new value with the tail of a longer old one.
local cols = {}
for i = 1, 300 do cols[i] = { id = "col_" .. i, name = "Pack " .. i, path = "D:/Samples/Pack number " .. i, recursive = true } end
local new = json.encode({ collections = cols, sort_mode = "length" })
local mangled = new .. string.rep('"x":[1,2,3],', 3000) .. "}"
check("the new value is long", #new > 15000, #new)
check("json alone gives up", not pcall(json.decode, mangled))
ext["TK_Kit_Maker/browser_state"] = mangled

local st = Store.load()
check("the folders are back", #st.collections == 300, #st.collections)
check("and the rest", st.sort_mode == "length", st.sort_mode)
check("now in a file", file("library") ~= nil)
check("out of REAPER's settings", ext["TK_Kit_Maker/browser_state"] == nil and deleted[1] == "browser_state!", deleted[1])

st.collections[301] = { id = "col_301", name = "New", path = "D:/Samples/New" }
Store.save(st)
check("saved to the file", #Store.load().collections == 301, #Store.load().collections)
check("not to REAPER's settings", ext["TK_Kit_Maker/browser_state"] == nil)

-- A whole file wins over anything left in REAPER's settings.
ext["TK_Kit_Maker/browser_state"] = json.encode({ collections = {} })
check("the file first", #Store.load().collections == 301)

-- A file cut off halfway (a full disk) is not read as empty without trying.
local f = io.open(F.path("library"), "wb") f:write(new .. "garbage") f:close()
check("a damaged file", #Store.load().collections == 300)

-- Nowhere to write: short values stay in REAPER's settings, long ones do not.
writable = false
ext = {}
check("short value without a file", F.write("library", { a = 1 }, { "TK_Kit_Maker", "browser_state" }) and ext["TK_Kit_Maker/browser_state"] == '{"a":1}')
check("long value is refused", not F.write("library", { s = string.rep("a", 70000) }, { "TK_Kit_Maker", "browser_state" }) and ext["TK_Kit_Maker/browser_state"] == '{"a":1}')
writable = true

-- Patterns and Euclid presets do the same.
local Patterns = require("core.seq.patterns")
ext["TK_KIT_MAKER_SEQ/GLOBAL_PATTERNS"] = json.encode({ presets = { { name = "Mine", patterns = {} } } }) .. "step\":6}]}"
local lib = Patterns.load_global_patterns()
check("pattern presets are back", #lib == 1 and lib[1].name == "Mine", #lib)
check("in their own file", file("pattern_presets") ~= nil and ext["TK_KIT_MAKER_SEQ/GLOBAL_PATTERNS"] == nil)
local Euclid = require("core.seq.euclid")
ext["TK_KIT_MAKER_SEQ/EUCLID_PRESETS"] = json.encode({ presets = { { name = "Ring" } } }) .. ",0,0]}]}"
local eu = Euclid.euclid_load_library()
check("euclid presets are back", #eu >= 1, #eu)
check("euclid file", file("euclid_presets") ~= nil and ext["TK_KIT_MAKER_SEQ/EUCLID_PRESETS"] == nil)

print(("settings_file: %d checks, %d failed"):format(n, fail))
print(fail == 0 and "ALL CHECKS PASSED" or (fail .. " FAILED"))

TEST_FAILED = fail
