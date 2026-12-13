-- The groove pickers. What they pick from is core/seq/grooves.lua.

local r = reaper
local GRV = require("core.seq.grooves")

local M = {}

-- The groove list as a menu: a folder on disk is a submenu you open, not a
-- name with a slash through it.
--
-- Flattened, a pack of thirty grooves put thirty near-identical lines in one
-- scrolling list -- "TR707 / TR707 16 swing 02", over and over, with the part
-- that differs at the far end of each one. The folder is the useful division,
-- so it is the one the menu is built on.
--
-- What is stored is still the full name. The tree carries both, so the menu can
-- draw "Swing 62" while the lane keeps "MPC60 / Swing 62" -- a saved pattern has
-- to be able to find the same file again.
--
-- Returns the chosen groove's full name, or nil if nothing was picked.
function M.draw_tree(ctx, node, chosen, id, depth)
  local picked = nil
  depth = depth or 0

  for _, folder in ipairs(node.folders or {}) do
    -- Depth in the id, so two folders of the same name at different levels do
    -- not share one open/closed state.
    if r.ImGui_BeginMenu(ctx, folder.name .. "##grvdir_" .. id .. "_" .. depth .. "_" .. folder.name) then
      local got = M.draw_tree(ctx, folder, chosen, id, depth + 1)
      if got then picked = got end
      r.ImGui_EndMenu(ctx)
    end
  end

  for _, f in ipairs(node.files or {}) do
    if r.ImGui_MenuItem(ctx, f.name .. "##grvfile_" .. id .. "_" .. f.label,
        nil, chosen == f.label) then
      picked = f.label
    end
  end

  return picked
end

-- The built-ins, which are not files and so are not in the tree. They lead, in
-- their own order -- 54, 58, 62, 66 is a scale of increasing swing.
function M.draw_builtins(ctx, chosen, id)
  local picked = nil
  for _, n in ipairs(GRV.lib.builtin_names()) do
    -- Skipped when a file of the same name has taken its place, or the list
    -- would offer the same name twice and mean different things by it.
    if not GRV.path_of(n) then
      if r.ImGui_MenuItem(ctx, n .. "##grvbuiltin_" .. id .. "_" .. n, nil, chosen == n) then
        picked = n
      end
    end
  end
  return picked
end

-- The two entries at the foot of every groove combo.
--
-- The list is read once and cached, so a groove dropped in while Kit Maker is
-- open would not show up until the script was restarted -- and the moment you
-- want a new groove is precisely when you are sitting in this menu. Opening the
-- folder is next to it because that is the other half of the same errand.
function M.draw_footer(ctx, id)
  r.ImGui_Separator(ctx)
  if r.ImGui_Selectable(ctx, "Rescan grooves##grv_rescan_" .. id, false) then
    GRV.rescan()
  end
  if r.ImGui_IsItemHovered(ctx) then
    r.ImGui_SetTooltip(ctx, "Re-read the grooves folder, including its subfolders.\nUse this after dropping new .mid files in.")
  end
  if r.CF_ShellExecute and r.ImGui_Selectable(ctx, "Open grooves folder##grv_open_" .. id, false) then
    r.CF_ShellExecute(GRV.folder())
  end
  if r.ImGui_IsItemHovered(ctx) then
    r.ImGui_SetTooltip(ctx, GRV.folder())
  end
end

return M
