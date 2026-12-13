-- "Move to the drum engine...": says what will happen to this kit before it does.

local r = reaper
local Theme = require("core.theme")
local Convert = require("core.convert")
local Player = require("core.seq.player")
local Kit = require("ui.machine.kit")

local M = {}
local TITLE = "Move to the drum engine##convert"

M.can = Convert.can

function M.open(app, track)
  app.convert = { plan = Convert.plan(track), open = true }
end

local function stays(ctx, list)
  for i, s in ipairs(list) do
    if i > 8 then
      r.ImGui_Text(ctx, "  and " .. (#list - 8) .. " more")
      break
    end
    r.ImGui_Text(ctx, "  " .. s.name .. ": " .. tostring(s.why))
  end
end

local function words(plan)
  local n = #plan.move
  if n == 1 then return "One pad moves" end
  return n .. " pads move"
end

function M.draw(app)
  local ctx, d = app.ctx, app.convert
  if not d then return end
  if d.open then r.ImGui_OpenPopup(ctx, TITLE) end
  if not r.ImGui_BeginPopupModal(ctx, TITLE, nil, r.ImGui_WindowFlags_AlwaysAutoResize()) then
    if not d.open then app.convert = nil end
    d.open = false
    return
  end
  d.open = false
  local plan = d.plan
  r.ImGui_PushTextWrapPos(ctx, 440)
  if d.failed then
    r.ImGui_Text(ctx, "That did not work: " .. d.failed .. ". The kit is as it was.")
  elseif plan.refuse then
    r.ImGui_Text(ctx, plan.refuse)
    stays(ctx, plan.stay)
  else
    r.ImGui_Text(ctx, words(plan) .. " from RS5k to the drum engine, with sample and settings. You get a filter, drive, "
      .. "reverse and choke groups for each, and every hit keeps its own pitch, pan and volume.")
    if #plan.items > 0 and plan.style ~= "container" then
      r.ImGui_Spacing(ctx)
      r.ImGui_Text(ctx, "The notes on the pad tracks move to one item on the kit's Drum engine track.")
    end
    if #plan.stay > 0 then
      r.ImGui_Spacing(ctx)
      r.ImGui_Text(ctx, "These keep their RS5k and go on playing along:")
      stays(ctx, plan.stay)
    end
    r.ImGui_Spacing(ctx)
    r.ImGui_TextDisabled(ctx, "One undo in REAPER puts everything back.")
  end
  r.ImGui_PopTextWrapPos(ctx)
  r.ImGui_Spacing(ctx)

  local close = false
  if not plan.refuse and not d.failed then
    if Theme.primary_button(ctx, "Move##convert_ok", 90, 0) then
      local state = app.sequencer
      Player.stop_playback(state, plan.track)
      local ok, why = Convert.run(plan)
      state.engine_setup_id = nil
      Kit.touch(app)
      if ok then close = true else d.failed = tostring(why) end
    end
    r.ImGui_SameLine(ctx)
  end
  local label = (plan.refuse or d.failed) and "Close##convert_cancel" or "Cancel##convert_cancel"
  if Theme.ghost_button(ctx, label, 90, 0) or r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_Escape()) then
    app.escape_used = true
    close = true
  end
  if close then
    app.convert = nil
    r.ImGui_CloseCurrentPopup(ctx)
  end
  r.ImGui_EndPopup(ctx)
end

return M
