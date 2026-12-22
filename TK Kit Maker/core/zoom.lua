-- The size of everything in the window: 75% up to 200%.
--
-- Every view draws with sizes of its own, in pixels, and none of them knows
-- about this. It sits between them and ReaImGui: what goes in is multiplied and
-- what comes back is divided, so a view that asks for a button of 24 gets one of
-- 48 at 200% and is told that it is 24. That works because every call in this
-- program is made as r.ImGui_Something(...), looked up when it is made.
--
-- At 100% nothing is in between: the functions are ReaImGui's own.
--
-- A function that is new here and takes or gives pixels has to be in the list
-- below. tests/test_zoom.lua fails for one that is in neither of its lists.
local r = reaper
local M = {}

M.STEPS = { 75, 90, 100, 110, 125, 150, 175, 200 }
M.percent = 100

-- One letter for each argument, and after the colon for each value it returns:
--   p  a place or a letter, on whole pixels, which keeps it sharp
--   f  as it is, multiplied
--   w  a size; 0 and below 1 have a meaning of their own to ImGui
--   o  only above 0; ImGui reads the rest as "the usual"
--   t  the thickness of a line, never less than a pixel
--   v  the value of a style variable, when that one is in pixels
--   .  something else
M.CALLS = {
  BeginChild = "..ww", BeginTable = "....www", Button = "..ww", InvisibleButton = "..ww", Selectable = "....ww",
  Dummy = ".ww", Image = "..ww", ProgressBar = "..ww", SameLine = ".oo", Indent = ".w", Unindent = ".w",
  SetNextItemWidth = ".w", PushTextWrapPos = ".o", TableSetupColumn = "...o", TableNextRow = "..w",
  SetCursorPos = ".pp", SetCursorPosX = ".p", SetCursorPosY = ".p", SetCursorScreenPos = ".pp",
  SetNextWindowPos = ".pp", SetNextWindowSize = ".ww", SetNextWindowSizeConstraints = ".wwww", SetScrollY = ".p",
  ListClipper_Begin = "..o", IsMouseDragging = "..o", PushStyleVar = "..vv", GetStyleVar = "..:vv", PushFont = "..p",
  CalcTextSize = "..:ff",
  GetContentRegionAvail = ".:ff", GetCursorPos = ".:ff", GetCursorPosX = ".:f", GetCursorPosY = ".:f",
  GetCursorScreenPos = ".:ff", GetFrameHeight = ".:f", GetFrameHeightWithSpacing = ".:f",
  GetTextLineHeightWithSpacing = ".:f", GetItemRectMin = ".:ff", GetItemRectMax = ".:ff", GetItemRectSize = ".:ff",
  GetMousePos = ".:ff", GetMouseDelta = ".:ff", GetScrollY = ".:f", GetScrollMaxY = ".:f",
  GetWindowPos = ".:ff", GetWindowSize = ".:ff", GetWindowWidth = ".:f", GetWindowHeight = ".:f",
  Viewport_GetWorkPos = ".:ff", Viewport_GetWorkSize = ".:ff",
  DrawList_AddLine = ".pppp.t", DrawList_AddRect = ".pppp.f.t", DrawList_AddRectFilled = ".pppp.f",
  DrawList_AddCircle = ".fff..t", DrawList_AddCircleFilled = ".fff", DrawList_AddTriangleFilled = ".ffffff",
  DrawList_AddText = ".pp", DrawList_AddTextEx = "..ppp..opppp", DrawList_PathArcTo = ".fff", DrawList_PathStroke = "...t",
  DrawList_PushClipRect = ".pppp",
}

-- Style variables that are a share or an angle and not a number of pixels.
local SHARES = { "Alpha", "DisabledAlpha", "ButtonTextAlign", "SelectableTextAlign", "WindowTitleAlign",
  "SeparatorTextAlign", "TableAngledHeadersAngle", "TableAngledHeadersTextAlign" }

local own = {} -- ReaImGui's functions, while others are in their place
local shares

local TEMPLATE = [[
local own, z, floor, shares = ...
local function p(v) return v and floor(v * z + 0.5) end
local function w(v) return v and ((v > -1 and v < 1) and v or floor(v * z + 0.5)) end
local function o(v) return v and (v > 0 and floor(v * z + 0.5) or v) end
local function t(v) return math.max(1, floor((v or 1) * z + 0.5)) end
local function f(v) return v and v * z end
return function(%s)
  %s
end
]]

local function build(name, spec, z)
  local takes, gives = spec:match("^([^:]*):?(.*)$")
  local args, pass = {}, {}
  for i = 1, #takes do
    local kind, a = takes:sub(i, i), "a" .. i
    args[i] = a
    if kind == "." then pass[i] = a
    elseif kind == "v" then pass[i] = ("(shares[a2] and %s or p(%s))"):format(a, a)
    else pass[i] = ("%s(%s)"):format(kind, a) end
  end
  args[#args + 1], pass[#pass + 1] = "...", "..."
  local call = ("own(%s)"):format(table.concat(pass, ", "))
  local code
  if gives == "" then
    code = "return " .. call
  else
    local got, back = {}, {}
    for i = 1, #gives do
      got[i] = "b" .. i
      local over = ("b%d and b%d / z"):format(i, i)
      back[i] = gives:sub(i, i) == "v" and ("shares[a2] and b%d or %s"):format(i, over) or over
    end
    code = ("local %s = %s return %s"):format(table.concat(got, ", "), call, table.concat(back, ", "))
  end
  return assert(load(TEMPLATE:format(table.concat(args, ", "), code), "=zoom " .. name))(own[name], z, math.floor, shares)
end

-- Screen to window goes back divided; window to screen goes in multiplied.
local function convert(z)
  local call = own.PointConvertNative
  return function(ctx, x, y, to_native)
    if to_native then return call(ctx, x * z, y * z, true) end
    local a, b = call(ctx, x, y, to_native)
    return a and a / z, b and b / z
  end
end

-- Fonts have had a size of their own choosing since ReaImGui 0.10.
function M.can() return r.ImGui_CreateFontFromFile ~= nil end

function M.known(percent)
  for _, p in ipairs(M.STEPS) do if p == percent then return true end end
  return false
end

-- Between two frames, never inside one.
function M.set(percent)
  if not M.known(percent) or not M.can() then percent = 100 end
  for name, call in pairs(own) do r["ImGui_" .. name] = call end
  own = {}
  M.percent = percent
  if percent == 100 then return end
  if not shares then
    shares = {}
    for _, name in ipairs(SHARES) do
      local var = r["ImGui_StyleVar_" .. name]
      if var then shares[var()] = true end
    end
  end
  local z = percent / 100
  for name, spec in pairs(M.CALLS) do
    own[name] = r["ImGui_" .. name]
    if own[name] then r["ImGui_" .. name] = build(name, spec, z) end
  end
  own.PointConvertNative = r.ImGui_PointConvertNative
  if own.PointConvertNative then r.ImGui_PointConvertNative = convert(z) end
end

return M
