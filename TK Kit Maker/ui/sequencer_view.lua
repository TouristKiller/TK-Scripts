-- The sequencer, as the rest of the program sees it: its state, and the beat
-- going on while the Machine page is not on screen.
--
-- The steps are drawn by ui/machine/lanes.lua and the rings by
-- ui/seq/euclid_page.lua. Everything that is not drawing lives in core/seq, and
-- what the buttons do in core/seq/deck.lua.

local Rack = require("core.rack")
local Player = require("core.seq.player")
local Transport = require("core.seq.transport")

local M = {}

function M.ensure_stopped(app)
  if not app or not app.sequencer then return end
  Player.stop_playback(app.sequencer, Rack.selected_host())
end

function M.init(app)
  app.sequencer = {
    cache = {},
    cache_guid = nil,
    playing = false,
    current_guid = nil,
    last_step = nil,
    lane_clocks = {},
    started_at = 0,
    active_notes = {},
    lane_play_steps = {},
    lane_applied_step = {},
    engine_setup_id = nil,
    engine_restart_pending = false,
    step_solo_by_guid = {},
    euclid_solo_by_guid = {},
    lane_params_open_by_guid = {},
    pattern_library = nil,
    selected_pattern_index = 0,
    pattern_name_edit = "",
    pattern_name_target = 0,
    pattern_name_popup_open = false,
    pattern_delete_target = 0,
    pattern_delete_name = "",
    pattern_delete_popup_open = false,
    pattern_slot_by_guid = {},
    working_patterns_by_guid = {},
    step_handle_drag = {},
    pending_events = {},
    preview_note_offs = {},
    song_mode = false,
    song_playhead = nil,
    repeat_enabled = true,
    velocity_ready_by_guid = {},
    selected_lane_by_guid = {},
    lane_auto_names_by_guid = {},
    last_trigger_at_by_guid = {},
    lane_clipboard = nil,
    page_clipboard = nil,
    step_cache = {},
    step_cache_guid = nil,
    euclid_cache = {},
    euclid_cache_guid = nil,
    euclid_seq_cache = {},
    euclid_library = nil,
    euclid_pattern_name_edit = "",
    euclid_pattern_name_target = 0,
    euclid_pattern_name_popup_open = false,
    euclid_pattern_delete_target = 0,
    euclid_pattern_delete_name = "",
    euclid_pattern_delete_popup_open = false,
    active_mode = nil,
    shown_guid = nil,
    host_track = nil,
    page_open = false,
    knob_drag = nil,
    display_group = nil,
    vsti_output_by_guid = {},
  }
end

-- For every frame in which the Machine page was not drawn.
function M.tick(app)
  if app and app.sequencer then Transport.tick(app.sequencer) end
end

return M
