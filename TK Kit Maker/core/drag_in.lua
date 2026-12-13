-- A sample dragged in from TK Workbench or TK Media Browser.
--
-- They tell about it in an ExtState: the path, and a heartbeat that is written
-- again every frame. When they stop telling, it was let go. No mouse button is
-- read here and nothing goes through Windows, so it does not matter whether
-- either window is docked. TK Theme Bit takes its samples in the same way.

local r = reaper

local M = {}

local SECTION, ALIVE = "TK_DRAG", 0.5

local held      -- { path, x, y, here, slot }: what is being dragged now
local claimed = false

local function told()
  local path = r.GetExtState(SECTION, "path")
  local beat = tonumber(r.GetExtState(SECTION, "heartbeat") or "")
  if path and path ~= "" and beat and r.time_precise() - beat < ALIVE then return path end
end

-- Once a frame, inside the window and before anything that takes a drop.
-- Returns the pad and the file when something was let go over a pad.
function M.update(ctx, window_name)
  local path = told()
  if path then
    held = held or {}
    held.path = path
    local sx, sy = r.GetMousePosition()
    held.x, held.y = sx, sy
    if r.ImGui_PointConvertNative then held.x, held.y = r.ImGui_PointConvertNative(ctx, sx, sy) end
    local wx, wy = r.ImGui_GetWindowPos(ctx)
    local ww, wh = r.ImGui_GetWindowSize(ctx)
    local here = held.x >= wx and held.x < wx + ww and held.y >= wy and held.y < wy + wh
    if here and r.JS_Window_FromPoint and r.JS_Window_GetTitle then
      -- The sender itself may lie over this window.
      local hwnd = r.JS_Window_FromPoint(sx, sy)
      local title = hwnd and r.JS_Window_GetTitle(hwnd) or ""
      if title ~= window_name and (title:match("^TK Workbench") or title:match("^TK Media Browser")) then here = false end
    end
    held.here, held.slot = here, nil
    -- Says that the drop is ours, or the sender would also put the sample on the
    -- track behind this window.
    if here then
      r.SetExtState(SECTION, "claim", tostring(r.time_precise()), false)
      claimed = true
    elseif claimed then
      r.DeleteExtState(SECTION, "claim", false)
      claimed = false
    end
    return
  end

  if not held then return end
  local slot, file = held.slot, held.path
  held, claimed = nil, false
  -- Still holding the button: the sender gave the drag to Windows.
  local down = r.JS_Mouse_GetState and (r.JS_Mouse_GetState(1) & 1) ~= 0
  if slot and not down then return slot, file end
end

-- Whether a sample from another script is held over this rectangle.
function M.over(slot, x, y, w, h)
  if not held or not held.here then return false end
  if held.x < x or held.x >= x + w or held.y < y or held.y >= y + h then return false end
  held.slot = slot
  return true
end

return M
