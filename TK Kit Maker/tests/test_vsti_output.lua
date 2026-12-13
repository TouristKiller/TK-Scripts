local KIT = assert(TEST_DIR, "run these through tests/run_all.py") .. "/../"
package.path = KIT .. "?.lua;" .. package.path

local tracks = {
  { guid = "{HOST}", name = "Kit" },
  { guid = "{VSTI}", name = "Superior Drummer" },
  { guid = "{VSTI-2}", name = "TR-808" },
}
local sends = {}

reaper = {
  CountTracks = function() return #tracks end,
  GetTrack = function(_, index) return tracks[index + 1] end,
  GetTrackGUID = function(track) return track.guid end,
  GetSetMediaTrackInfo_String = function(track, key)
    if key == "P_NAME" then return true, track.name end
    return true, ""
  end,
  GetMediaTrackInfo_Value = function(track, key)
    if key ~= "IP_TRACKNUMBER" then return 0 end
    for index, item in ipairs(tracks) do
      if item == track then return index end
    end
    return 0
  end,
  GetTrackNumSends = function() return #sends end,
  GetTrackSendInfo_Value = function(_, _, index, key)
    local send = sends[index + 1]
    return send and send[key] or 0
  end,
  SetTrackSendInfo_Value = function(_, _, index, key, value)
    sends[index + 1][key] = value
  end,
  CreateTrackSend = function(_, target)
    sends[#sends + 1] = { P_DESTTRACK = target }
    return #sends - 1
  end,
  RemoveTrackSend = function(_, _, index)
    table.remove(sends, index + 1)
  end,
}

local VSTi = require("core.vsti_output")
local SeqBus = require("core.seq_bus")
local fail = 0

local function check(label, ok, got)
  if not ok then
    fail = fail + 1
    print("FAIL: " .. label .. " (got " .. tostring(got) .. ")")
  end
end

local defaults = VSTi.default()
check("disabled by default", defaults.enabled == false, defaults.enabled)
check("lane 1 defaults to 36", VSTi.note(defaults, 1) == 36, VSTi.note(defaults, 1))
check("lane 16 defaults to 51", VSTi.note(defaults, 16) == 51, VSTi.note(defaults, 16))

local clean = VSTi.sanitize({ enabled = true, target_guid = "{VSTI}", notes = { [1] = -5, [2] = 200, [3] = 60.9 } })
check("enabled survives sanitize", clean.enabled == true, clean.enabled)
check("low note clamps", VSTi.note(clean, 1) == 0, VSTi.note(clean, 1))
check("high note clamps", VSTi.note(clean, 2) == 127, VSTi.note(clean, 2))
check("note floors", VSTi.note(clean, 3) == 60, VSTi.note(clean, 3))
check("target resolves by GUID", VSTi.target(clean) == tracks[2], VSTi.target(clean))
check("disabled target is inactive", VSTi.target(VSTi.default()) == nil, VSTi.target(VSTi.default()))
check("track name resolves", VSTi.track_name(tracks[2]) == "Superior Drummer", VSTi.track_name(tracks[2]))

local external_lanes = {}
for lane = 1, 16 do external_lanes[lane] = tracks[2] end
check("one target creates one send", SeqBus.ensure_bus_sends(tracks[1], external_lanes) == 1, #sends)
check("repeated target is not duplicated", #sends == 1, #sends)
check("send is MIDI only", sends[1].I_SRCCHAN == -1, sends[1].I_SRCCHAN)

local switched_lanes = {}
for lane = 1, 16 do switched_lanes[lane] = tracks[3] end
check("target switch keeps one send", SeqBus.ensure_bus_sends(tracks[1], switched_lanes) == 1, #sends)
check("old target is replaced", sends[1].P_DESTTRACK == tracks[3], sends[1].P_DESTTRACK)

print(fail == 0 and "ALL CHECKS PASSED" or (fail .. " CHECK(S) FAILED"))
TEST_FAILED = fail