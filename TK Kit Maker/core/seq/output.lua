-- Where the lanes play: the kit's own rack, or one external instrument track.

local Lane = require("core.lane")
local VSTi = require("core.vsti_output")
local Const = require("core.seq.const")
local Tracks = require("core.seq.tracks")

local M = {}

local GRID_SLOTS = Const.GRID_SLOTS
local collect_lane_tracks = Tracks.collect_lane_tracks

function M.output_config(state, parent, guid)
  state.vsti_output_by_guid = state.vsti_output_by_guid or {}
  local config = state.vsti_output_by_guid[guid]
  if not config then
    config = VSTi.load(parent)
    state.vsti_output_by_guid[guid] = config
  end
  return config
end

function M.output_lanes(parent, config, internal_lanes)
  local target = VSTi.target(config)
  if target then return Lane.external_rack(target, config, GRID_SLOTS) end
  return internal_lanes or collect_lane_tracks(parent)
end

return M
