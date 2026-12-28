-- @noindex
-- Part of TK Media Explorer Web Remote. Give it the space bar: it stops the preview of the Media Explorer,
-- also when that window has no focus, and then does Transport: Play/stop.

local r = reaper
local TITLE, STOP_PREVIEW = "Media Explorer", 1009

if r.JS_Window_Find then
  local window = r.JS_Window_Find(TITLE, true)
  if window then r.JS_Window_OnCommand(window, STOP_PREVIEW) end
elseif r.BR_Win32_FindWindowEx then
  local window = r.BR_Win32_FindWindowEx("0", "0", "0", TITLE, false, true)
  if window then r.BR_Win32_SendMessage(window, 0x0111, STOP_PREVIEW, 0) end
end

r.Main_OnCommand(40044, 0) -- Transport: Play/stop
