-- The row that points the lanes at an external instrument.

local r = reaper
local Theme = require("core.theme")
local Naming = require("core.naming")
local SeqBus = require("core.seq_bus")
local VSTi = require("core.vsti_output")
local Util = require("core.seq.util")
local Output = require("core.seq.output")
local Widgets = require("ui.seq.widgets")

local M = {}

local clamp = Util.clamp
local lane_toggle_button = Widgets.lane_toggle_button

function M.draw_output_controls(ctx, state, parent, guid, selected_lane)
  local config = Output.output_config(state, parent, guid)
  local changed = false
  if lane_toggle_button(ctx, "tk_seq_external_output", "VSTi", 52, 22, config.enabled == true) then
    config.enabled = not config.enabled
    changed = true
  end
  if r.ImGui_IsItemHovered(ctx) then
    r.ImGui_SetTooltip(ctx, "Send all sequencer lanes to one external instrument track")
  end

  r.ImGui_SameLine(ctx, 0, 6)
  r.ImGui_SetNextItemWidth(ctx, 220)
  local target = VSTi.find_track(config.target_guid)
  local target_label = target and VSTi.track_name(target) or "Select instrument track"
  if r.ImGui_BeginCombo(ctx, "##tk_seq_vsti_target", target_label) then
    for index = 0, r.CountTracks(0) - 1 do
      local track = r.GetTrack(0, index)
      if track and track ~= parent and not SeqBus.track_is_seq_bus(track) then
        local track_guid_value = VSTi.track_guid(track)
        local selected = track_guid_value == config.target_guid
        if r.ImGui_Selectable(ctx, VSTi.track_name(track) .. "##tk_seq_vsti_track_" .. tostring(index), selected) then
          config.target_guid = track_guid_value
          config.enabled = true
          changed = true
        end
      end
    end
    r.ImGui_EndCombo(ctx)
  end

  r.ImGui_SameLine(ctx, 0, 6)
  r.ImGui_TextColored(ctx, Theme.colors.text_dim, string.format("Lane %02d", selected_lane))
  r.ImGui_SameLine(ctx, 0, 4)
  r.ImGui_SetNextItemWidth(ctx, 92)
  local note = VSTi.note(config, selected_lane)
  local note_changed, next_note = r.ImGui_SliderInt(ctx, "##tk_seq_vsti_note", note, 0, 127, Naming.note_name(note) .. "  %d")
  if note_changed then
    config.notes[selected_lane] = clamp(math.floor(tonumber(next_note) or note), 0, 127)
    changed = true
  end
  if r.ImGui_IsItemHovered(ctx) then
    r.ImGui_SetTooltip(ctx, "MIDI note sent by the selected lane")
  end

  if config.enabled and not target then
    r.ImGui_SameLine(ctx, 0, 8)
    r.ImGui_TextColored(ctx, Theme.colors.warning, "Choose a target track")
  end

  if changed then
    VSTi.save(parent, config)
    state.engine_setup_id = nil
    state.engine_restart_pending = true
  end
  return config
end

return M
