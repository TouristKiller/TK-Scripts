-- @noindex
-- Part of TK Slot Machine: the window of TK_Slot_Machine_Replace_Focused and TK_Slot_Machine_Replace_Slot.
-- Not an action itself.

local r = reaper
local M = {}

-- { label = , add = } for everything REAPER has installed
local function installed_fx()
  local list, i = {}, 0
  while true do
    local ok, name, ident = r.EnumInstalledFX(i)
    if not ok then break end
    -- several JSFX can have the same name; the file is what tells them apart
    list[#list + 1] = { label = name, add = name:find("^JS:") and ident or name, find = name:lower() }
    i = i + 1
  end
  table.sort(list, function(a, b)
    if a.find ~= b.find then return a.find < b.find end
    return a.add < b.add
  end)
  return list
end

-- slot counts from 0. The new FX comes first: when it is not found the old one stays.
function M.replace(tracks, slot, fx)
  local done = 0
  r.Undo_BeginBlock()
  r.PreventUIRefresh(1)
  for _, track in ipairs(tracks) do
    local new = r.TrackFX_AddByName(track, fx.add, false, -1)
    if new >= 0 then
      if slot < new then
        r.TrackFX_Delete(track, slot)
        if slot < new - 1 then r.TrackFX_CopyToTrack(track, new - 1, track, slot, true) end
      end
      done = done + 1
    end
  end
  r.PreventUIRefresh(-1)
  r.Undo_EndBlock(string.format("Replace FX slot %d on %d track(s) with %s", slot + 1, done, fx.label), -1)
  return done
end

local function tracks(all)
  local list = {}
  for i = 0, (all and r.CountTracks(0) or r.CountSelectedTracks(0)) - 1 do
    list[#list + 1] = all and r.GetTrack(0, i) or r.GetSelectedTrack(0, i)
  end
  return list
end

-- The slot of the track FX that has the focus, and a text about it
local function focused_slot()
  local kind, number, _, fx = r.GetFocusedFX()
  -- from 0x1000000 on: input FX, monitoring FX and FX inside containers
  if kind ~= 1 or fx < 0 or fx >= 0x1000000 then return nil end
  local track = number == 0 and r.GetMasterTrack(0) or r.GetTrack(0, number - 1)
  if not track then return nil end
  local _, fx_name = r.TrackFX_GetFXName(track, fx)
  local _, track_name = r.GetTrackName(track)
  return fx, string.format("Slot %d: %s, on %s", fx + 1, fx_name, track_name)
end

-- mode "focused": the slot of the focused FX, one choice and the window closes; "slot": choose the slot yourself
function M.run(mode)
  local title = mode == "focused" and "TK Slot Machine: replace focused slot" or "TK Slot Machine: replace slot"
  if not r.ImGui_CreateContext then
    r.MB("This needs ReaImGui. Install it with ReaPack: Extensions > ReaPack > Browse packages.", title, 0)
    return
  end
  if not r.EnumInstalledFX then
    r.MB("This needs REAPER 6.37 or newer.", title, 0)
    return
  end
  local slot, about = 0, nil
  if mode == "focused" then
    slot, about = focused_slot()
    if not slot then
      r.MB("Click in the window of an FX on a track first.", title, 0)
      return
    end
  end
  if r.set_action_options then r.set_action_options(1 | 2) end

  local ctx = r.ImGui_CreateContext(title)
  local clipper = r.ImGui_CreateListClipper(ctx)
  r.ImGui_Attach(ctx, clipper) -- one for the life of the window
  local all, shown, filter, chosen, message, first = installed_fx(), nil, "", nil, nil, true
  local COLORS = {
    { r.ImGui_Col_WindowBg, 0x1A1A1AFF }, { r.ImGui_Col_ChildBg, 0x141414FF }, { r.ImGui_Col_TitleBgActive, 0x242424FF },
    { r.ImGui_Col_Button, 0x242424FF }, { r.ImGui_Col_ButtonHovered, 0x383838FF }, { r.ImGui_Col_ButtonActive, 0x1A1A1AFF },
    { r.ImGui_Col_FrameBg, 0x1F1F1FFF }, { r.ImGui_Col_FrameBgHovered, 0x2E2E2EFF }, { r.ImGui_Col_FrameBgActive, 0x292929FF },
    { r.ImGui_Col_Header, 0x38669EFF }, { r.ImGui_Col_HeaderHovered, 0x2B4C73FF }, { r.ImGui_Col_HeaderActive, 0x2E578AFF },
  }

  local function apply(to_all)
    local list = tracks(to_all)
    if #list == 0 then
      message = to_all and "There are no tracks in this project." or "Select one or more tracks first."
      return false
    end
    local done = M.replace(list, slot, chosen)
    message = done == 0 and "REAPER could not load " .. chosen.label .. ". Nothing was changed."
      or string.format("Slot %d is now %s on %d track(s).", slot + 1, chosen.label, done)
    return done > 0
  end

  local function draw()
    local close = false
    if mode == "focused" then
      local now, text = focused_slot()
      if now then slot, about = now, text end
      r.ImGui_Text(ctx, about)
    else
      r.ImGui_SetNextItemWidth(ctx, 110)
      local changed, value = r.ImGui_InputInt(ctx, "Slot", slot + 1)
      if changed then slot = math.max(1, value) - 1 end
    end
    r.ImGui_SetNextItemWidth(ctx, -1)
    if first then r.ImGui_SetKeyboardFocusHere(ctx) first = false end
    local changed, text = r.ImGui_InputTextWithHint(ctx, "##filter", "Search FX", filter)
    if changed or not shown then
      filter, shown = text, {}
      for _, fx in ipairs(all) do
        local hit = true
        for word in filter:lower():gmatch("%S+") do hit = hit and fx.find:find(word, 1, true) ~= nil end
        if hit then shown[#shown + 1] = fx end
      end
    end
    local below = r.ImGui_GetFrameHeightWithSpacing(ctx) + r.ImGui_GetTextLineHeightWithSpacing(ctx) + 4
    if r.ImGui_BeginChild(ctx, "list", -1, -below) then
      r.ImGui_ListClipper_Begin(clipper, #shown)
      while r.ImGui_ListClipper_Step(clipper) do
        local from, to = r.ImGui_ListClipper_GetDisplayRange(clipper)
        for i = from + 1, to do
          local fx = shown[i]
          if r.ImGui_Selectable(ctx, fx.label .. "##" .. i, chosen == fx, r.ImGui_SelectableFlags_AllowDoubleClick()) then
            chosen, message = fx, nil
            if mode == "focused" and r.ImGui_IsMouseDoubleClicked(ctx, 0) then close = apply(false) end
          end
        end
      end
      r.ImGui_EndChild(ctx)
    end
    r.ImGui_TextDisabled(ctx, message or "Tracks without this slot get the FX at the end of the chain.")
    r.ImGui_BeginDisabled(ctx, not chosen)
    if r.ImGui_Button(ctx, "Apply to selected tracks") then close = apply(false) and mode == "focused" end
    r.ImGui_SameLine(ctx)
    if r.ImGui_Button(ctx, "Apply to all tracks") then close = apply(true) and mode == "focused" end
    r.ImGui_EndDisabled(ctx)
    r.ImGui_SameLine(ctx)
    return r.ImGui_Button(ctx, mode == "focused" and "Cancel" or "Close") or close
  end

  local function loop()
    r.ImGui_SetNextWindowSize(ctx, 560, 520, r.ImGui_Cond_FirstUseEver())
    for _, color in ipairs(COLORS) do r.ImGui_PushStyleColor(ctx, color[1](), color[2]) end
    r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FrameRounding(), 4)
    r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_ChildRounding(), 4)
    local visible, open = r.ImGui_Begin(ctx, title, true, r.ImGui_WindowFlags_NoCollapse())
    if visible then
      if draw() then open = false end
      if r.ImGui_IsWindowFocused(ctx, r.ImGui_FocusedFlags_RootAndChildWindows()) and r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_Escape()) then open = false end
      r.ImGui_End(ctx)
    end
    r.ImGui_PopStyleVar(ctx, 2)
    r.ImGui_PopStyleColor(ctx, #COLORS)
    if open then r.defer(loop) end
  end
  loop()
end

return M
