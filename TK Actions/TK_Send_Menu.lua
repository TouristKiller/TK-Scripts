-- @noindex
-- TK Actions: a menu for the sends of the track under the mouse, or else of the first selected track:
-- new sends to any track, and mute, mode and removal of the sends that are there.

local r = reaper
local TITLE = "TK Actions: send menu"
local EXT = "TK_SEND_MENU"
local MODES = { { 0, "Post-Fader (Post-Pan)" }, { 1, "Pre-Fader (Post-FX)" }, { 3, "Pre-FX" } }
local lib = dofile(debug.getinfo(1, "S").source:match("@?(.*[/\\])") .. "TKActions.lua")

local function number_and_name(track)
  return string.format("%02d: %s", math.floor(r.GetMediaTrackInfo_Value(track, "IP_TRACKNUMBER")), lib.track_name(track))
end

local function new_mode()
  local mode = tonumber(r.GetExtState(EXT, "send_mode"))
  return (mode == 1 or mode == 3) and mode or 0
end

local source
if r.BR_GetMouseCursorContext then
  r.BR_GetMouseCursorContext()
  source = r.BR_GetMouseCursorContext_Track()
end
source = source or r.GetSelectedTrack(0, 0)
if not source then
  r.MB("Point at a track or select one first.", TITLE, 0)
  return
end

local function undoable(name, change)
  r.Undo_BeginBlock()
  change()
  r.Undo_EndBlock(name, -1)
end

local function set(send, key, value) r.SetTrackSendInfo_Value(source, 0, send, key, value) end

-- true from an action: show the menu again
local function build()
  local lines, sends = {}, {}
  local function add(text, before, action) lines[#lines + 1] = { text = text, before = before, action = action } end
  for i = 0, r.GetTrackNumSends(source, 0) - 1 do
    local to = r.GetTrackSendInfo_Value(source, 0, i, "P_DESTTRACK")
    if to and to ~= 0 then sends[#sends + 1] = { index = i, to = to } sends[to] = i end
  end

  add("Send from: " .. lib.track_name(source), "#")
  add("")
  add("Mode of new sends", ">")
  for _, mode in ipairs(MODES) do
    add(mode[2], new_mode() == mode[1] and "!" or "", function()
      r.SetExtState(EXT, "send_mode", tostring(mode[1]), true)
      return true
    end)
  end
  add("<")
  add("Create send to", ">")
  for i = 0, r.CountTracks(0) - 1 do
    local to = r.GetTrack(0, i)
    if to == source then
      add(number_and_name(to) .. "  (source)", "#")
    else
      add(number_and_name(to), sends[to] and "!" or "", function()
        undoable("Create send to " .. lib.track_name(to), function()
          local send = sends[to] or r.CreateTrackSend(source, to)
          if send >= 0 then set(send, "I_SENDMODE", new_mode()) end
        end)
      end)
    end
  end
  add("<")
  if #sends > 0 then
    add("Existing sends", ">")
    for _, send in ipairs(sends) do
      local muted = r.GetTrackSendInfo_Value(source, 0, send.index, "B_MUTE") == 1
      local current = r.GetTrackSendInfo_Value(source, 0, send.index, "I_SENDMODE")
      add(number_and_name(send.to), ">")
      add("Muted", muted and "!" or "", function()
        undoable("Toggle send mute", function() set(send.index, "B_MUTE", muted and 0 or 1) end)
        return true
      end)
      add("Mode", ">")
      for _, mode in ipairs(MODES) do
        add(mode[2], current == mode[1] and "!" or "", function()
          undoable("Set send mode", function() set(send.index, "I_SENDMODE", mode[1]) end)
          return true
        end)
      end
      add("<")
      add("Remove send", "", function()
        undoable("Remove send", function() r.RemoveTrackSend(source, 0, send.index) end)
        return true
      end)
      add("<")
    end
    add("<")
  end
  return lines
end

repeat
  local action = lib.menu("tk_actions_send_menu", build())
until not (action and action())
r.TrackList_AdjustWindows(false)
