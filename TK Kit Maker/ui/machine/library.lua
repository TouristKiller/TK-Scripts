-- The pads beside the Library, so a sample can go from there onto one of them.

local Pads = require("ui.machine.pads")

local M = {}

local GAP, WIDTH, RAIL = 12, 312, Pads.RAIL
local LEAST = 560 -- what the Library itself cannot do without

-- Draws them when there is a kit and room for it. Returns where the Library
-- starts and how wide it may be.
function M.pads(app, D, kit, parent, x, y, w, h)
  if not parent or not kit then return x, w end
  Pads.new_frame()
  if app.library_pads_hidden or w - WIDTH - GAP < LEAST then
    if w - RAIL - GAP < LEAST then return x, w end
    Pads.rail(app, kit, x, y, h, Pads.LIBRARY,
      app.library_pads_hidden and "Show the pads, to drag samples onto" or "Make the window wider to see the pads here")
    return x + RAIL + GAP, w - RAIL - GAP
  end
  Pads.draw(app, D, kit, parent, x, y, WIDTH, h, false, Pads.LIBRARY)
  return x + WIDTH + GAP, w - WIDTH - GAP
end

return M
