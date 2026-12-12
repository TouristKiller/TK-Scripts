-- @description Track Namer
-- @author TouristKiller
-- @version 1.0
-- @workbench_id tk.track_namer
-- @workbench_api 1
-- @workbench_icon TN
-- @workbench_about Example module: names and numbers the selected tracks.

-- The example module for TK Workbench. To make your own: copy this file, give
-- it another name and change all the tags above. @workbench_id becomes
-- yourname.something.
-- module_guide.md explains everything used here.

local r = reaper
local M = {}

-- The settings a new user starts with. Read and change them in wb.settings.
M.defaults = {
  name = "Vox",
  number = true,
  digits = 2
}

local function new_name(settings, index)
  if not settings.number then return settings.name end
  return settings.name .. " " .. string.format("%0" .. settings.digits .. "d", index)
end

local function rename(wb, tracks)
  wb.undo("Track Namer: rename tracks", function()
    for index, track in ipairs(tracks) do
      r.GetSetMediaTrackInfo_String(track, "P_NAME", new_name(wb.settings, index), true)
    end
  end)
  wb.status("Renamed " .. #tracks .. (#tracks == 1 and " track" or " tracks"))
end

-- Called every frame while the module is on screen.
function M.draw(wb)
  local ctx, settings = wb.ctx, wb.settings
  local changed

  r.ImGui_TextColored(ctx, wb.colors.accent, "Name")
  r.ImGui_SetNextItemWidth(ctx, -1)
  changed, settings.name = r.ImGui_InputText(ctx, "##name", settings.name)
  if changed then wb.save() end

  changed, settings.number = r.ImGui_Checkbox(ctx, "Add a number", settings.number)
  if changed then wb.save() end

  if settings.number then
    -- Beside the checkbox when there is room, below it in a narrow panel.
    wb.same_line(wb.px(110))
    r.ImGui_SetNextItemWidth(ctx, wb.px(110))
    changed, settings.digits = r.ImGui_SliderInt(ctx, "##digits", settings.digits, 1, 4, "%d digits",
      r.ImGui_SliderFlags_AlwaysClamp()) -- (also when a number is typed with Ctrl+click)
    if changed then wb.save() end
  end

  r.ImGui_Separator(ctx)

  local tracks = wb.tracks()
  if #tracks == 0 then
    r.ImGui_TextColored(ctx, wb.colors.text_dim, "Select the tracks to rename.")
    return
  end

  if r.ImGui_Button(ctx, "Rename " .. #tracks .. (#tracks == 1 and " track" or " tracks") .. "##rename", -1, wb.px(26)) then
    rename(wb, tracks)
  end

  -- Old and new name share the width. What does not fit is cut short, and the
  -- tooltip has the whole of it.
  local arrow = "->  "
  local half = wb.width() * 0.5
  for index, track in ipairs(tracks) do
    local _, old = r.GetTrackName(track)
    local new = new_name(settings, index)
    local old_text = wb.fit(old, half - wb.px(8))
    r.ImGui_TextColored(ctx, wb.colors.text_dim, old_text)
    local hovered = r.ImGui_IsItemHovered(ctx)
    r.ImGui_SameLine(ctx, half)
    local new_text = wb.fit(arrow .. new)
    r.ImGui_Text(ctx, new_text)
    hovered = hovered or r.ImGui_IsItemHovered(ctx)
    if hovered and (old_text ~= old or new_text ~= arrow .. new) then
      r.ImGui_SetTooltip(ctx, old .. "\n" .. arrow .. new)
    end
  end
end

return M
