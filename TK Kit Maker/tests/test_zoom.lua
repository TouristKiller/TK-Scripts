-- The size of everything in the window sits between the views and ReaImGui
-- (core/zoom.lua). Every function that counts in pixels has to be in its list.

local KIT = assert(TEST_DIR, "run these through tests/run_all.py") .. "/../"
package.path = KIT .. "?.lua;" .. package.path

local got
local function catch(...) got = table.pack(...) return table.unpack(got, 1, got.n) end
reaper = {
  ImGui_CreateFontFromFile = function() end,
  ImGui_StyleVar_Alpha = function() return 1 end,
  ImGui_StyleVar_FramePadding = function() return 2 end,
  ImGui_PushStyleVar = function(...) got = table.pack(...) end,
  ImGui_GetStyleVar = function() return 10, 5 end,
  ImGui_Button = function(...) got = table.pack(...) return true end,
  ImGui_SameLine = function(...) got = table.pack(...) end,
  ImGui_GetWindowPos = function() return 300, 150 end,
  ImGui_GetWindowWidth = function() return 600 end,
  ImGui_PushFont = function(...) got = table.pack(...) end,
  ImGui_PointConvertNative = function(_, x, y) return x, y end,
  ImGui_DrawList_AddRect = function(...) got = table.pack(...) end,
  ImGui_DrawList_AddTextEx = function(...) got = table.pack(...) end,
}
local r = reaper
local Zoom = require("core.zoom")

local n, fail = 0, 0
local function check(label, ok, was)
  n = n + 1
  if not ok then fail = fail + 1 print("FAIL: " .. label .. "  (got " .. tostring(was) .. ")") end
end
local function is(label, ...)
  local want = table.pack(...)
  local same = true
  for i = 1, math.max(want.n, got.n) do if want[i] ~= got[i] then same = false end end
  local out = {}
  for i = 1, got.n do out[i] = tostring(got[i]) end
  check(label, same, table.concat(out, " "))
end

local plain = r.ImGui_Button
Zoom.set(150)
r.ImGui_Button("ctx", "Go", 100, 24) is("a size", "ctx", "Go", 150, 36)
r.ImGui_Button("ctx", "Go", -1, 0) is("up to the edge, and as high as usual", "ctx", "Go", -1, 0)
r.ImGui_Button("ctx", "Go") check("nothing stays nothing", got[3] == nil and got[4] == nil)
check("the answer comes back", r.ImGui_Button("ctx", "Go") == true)
r.ImGui_SameLine("ctx", 0, -1) is("the usual distance", "ctx", 0, -1)
r.ImGui_SameLine("ctx", 0, 6) is("a distance", "ctx", 0, 9)
r.ImGui_PushStyleVar("ctx", 2, 9, 6) is("style in pixels", "ctx", 2, 14, 9)
r.ImGui_PushStyleVar("ctx", 1, 0.5) check("style as a share", got[3] == 0.5, got[3])
check("style read back", select(2, r.ImGui_GetStyleVar("ctx", 2)) == 5 / 1.5 and r.ImGui_GetStyleVar("ctx", 1) == 10)
local x, y = r.ImGui_GetWindowPos("ctx") check("a place read back", x == 200 and y == 100, x)
check("a width read back", r.ImGui_GetWindowWidth("ctx") == 400)
r.ImGui_PushFont("ctx", "font", 14) is("a font", "ctx", "font", 21)
r.ImGui_DrawList_AddRect("dl", 1, 1, 3, 3, 0xFF, 6, 0, 1) is("a frame, on whole pixels", "dl", 2, 2, 5, 5, 0xFF, 9, 0, 2)
r.ImGui_DrawList_AddTextEx("dl", "font", 14, 10, 20, 0xFF, "Hi") check("text", got[3] == 21 and got[4] == 15 and got[5] == 30 and got[7] == "Hi")
x = r.ImGui_PointConvertNative("ctx", 300, 30) check("from the screen", x == 200, x)
x = r.ImGui_PointConvertNative("ctx", 200, 20, true) check("to the screen", x == 300, x)
Zoom.set(75)
r.ImGui_DrawList_AddRect("dl", 0, 0, 100, 100, 0xFF, 6, 0, 1) check("a line stays a pixel", got[9] == 1, got[9])
r.ImGui_Button("ctx", "Go", 100, 24) is("once, not on top of 150%", "ctx", "Go", 75, 18)
Zoom.set(100)
check("nothing in between at 100%", r.ImGui_Button == plain)
Zoom.set(133) check("an unknown size", Zoom.percent == 100)

-- Every function the program uses is accounted for.
local OTHER = {}
for name in ([[
AcceptDragDropPayload AcceptDragDropPayloadFiles AlignTextToFramePadding Attach Begin BeginCombo BeginDisabled
BeginDragDropSource BeginDragDropTarget BeginGroup BeginMenu BeginPopup BeginPopupContextItem BeginPopupModal Bullet
Checkbox CloseCurrentPopup CollapsingHeader ColorEdit4 CreateContext CreateFont CreateFontFromFile CreateImage
CreateListClipper DrawList_PopClipRect End EndChild EndCombo EndDisabled EndDragDropSource EndDragDropTarget EndGroup
EndMenu EndPopup EndTable GetDragDropPayload GetDragDropPayloadFile GetKeyMods GetMainViewport GetMouseWheel
GetWindowDrawList Image_GetSize InputDouble InputInt InputText InputTextWithHint IsAnyItemActive IsItemActivated
IsItemActive IsItemClicked IsItemDeactivated IsItemHovered IsKeyDown IsKeyPressed IsKeyReleased IsMouseClicked
IsMouseDoubleClicked IsMouseDown IsMouseReleased IsPopupOpen IsWindowDocked IsWindowFocused IsWindowHovered
ListClipper ListClipper_End ListClipper_GetDisplayRange ListClipper_Step MenuItem OpenPopup PopFont PopID PopStyleColor
PopStyleVar PopTextWrapPos PushID PushStyleColor RadioButton Separator SetClipboardText SetDragDropPayload
SetItemDefaultFocus SetKeyboardFocusHere SetMouseCursor SetNextItemOpen SetScrollHereY SetTooltip SliderDouble SliderInt
SmallButton Spacing TableHeadersRow TableNextColumn TableSetupScrollFreeze Text TextColored TextDisabled TextWrapped
ValidatePtr PointConvertNative
]]):gmatch("%S+") do OTHER[name] = true end
local CONSTANT = { "Col_", "Cond_", "Key_", "Mod_", "StyleVar_", "MouseCursor_", "%w+Flags_" }
local files, seen = {}, 0
local list = io.popen('dir /b /s "' .. KIT:gsub("/", "\\") .. '*.lua"')
for path in list:lines() do
  if not path:find("\\tests\\") and not path:find("\\_dev\\") and not path:find("zoom%.lua$") then files[#files + 1] = path end
end
list:close()
check("the program was read", #files > 50, #files)
for _, path in ipairs(files) do
  local f = io.open(path, "rb")
  local text = f:read("a")
  f:close()
  for name in text:gmatch("ImGui_([%w_]+)") do
    local constant = false
    for _, c in ipairs(CONSTANT) do if name:match("^" .. c) then constant = true end end
    if not constant then
      seen = seen + 1
      if not Zoom.CALLS[name] and not OTHER[name] then
        OTHER[name] = true
        check("in a list of core/zoom.lua or of this test: " .. name .. " in " .. path:match("[^\\]+$"), false, "neither")
      end
    end
  end
  -- A function kept in a local would go past the size that is set later.
  local kept = text:match("local [%w_]+ *= *r%.ImGui_[%w_]+[ \r]*\n")
  if kept and not kept:find("Flags_") and not kept:find("Col_") then check("kept in a local in " .. path:match("[^\\]+$"), false, kept) end
end
check("calls were found", seen > 1000, seen)

print("zoom: " .. n .. " checks, " .. fail .. " failed")
print(fail == 0 and "ALL CHECKS PASSED" or (fail .. " FAILED"))

TEST_FAILED = fail
