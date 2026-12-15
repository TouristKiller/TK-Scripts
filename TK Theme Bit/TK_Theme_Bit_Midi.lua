-- TK Theme Bit - which MIDI editor opens (library for the view keys, the launcher, the
-- inspector, Clip Edit and Settings > Transport). REAPER's own, or any action you choose: a
-- script or an extension with its own piano roll.
--
--   ExtState midi_choice   "" = REAPER's, "other" = your action
--   ExtState midi_action   the action (a command id, or a named one like _RS...)
--
-- What an action can do differs, and its toggle state tells: 1 = open, 0 = closed, -1 = it
-- does not say. An editor that is open is not run again for another clip (that would close
-- it): it is expected to follow the selected item.

local r = reaper
local M = {}
local EXT = "TK Theme Bit"
local BUILT_IN = 40153             -- Item: Open in built-in MIDI editor

function M.action() return r.GetExtState(EXT, "midi_action") end
function M.resolve(id)
  if not id or id == "" then return nil end
  local cmd = math.floor(tonumber(id) or r.NamedCommandLookup(id) or 0)
  return cmd > 0 and cmd or nil
end
function M.name(cmd) return cmd and r.kbd_getTextFromCmd(cmd, 0) or "" end
-- this theme's own keys open the chosen editor: choosing one of them would go round in circles
function M.circular(cmd) return M.name(cmd):find("TK_Theme_Bit_", 1, true) ~= nil end
-- the chosen action's command, or nil for REAPER's editor (also when REAPER doesn't know it)
function M.command()
  if r.GetExtState(EXT, "midi_choice") ~= "other" then return nil end
  local cmd = M.resolve(M.action())
  if not cmd or cmd == BUILT_IN or M.circular(cmd) then return nil end
  return cmd
end
function M.set_choice(c)
  if c == "other" then r.SetExtState(EXT, "midi_choice", c, true) else r.DeleteExtState(EXT, "midi_choice", true) end
end
function M.set_action(id)
  if type(id) == "number" then                     -- from REAPER's action list
    local named = r.ReverseNamedCommandLookup(id)
    id = named and "_" .. named or tostring(math.floor(id))
  end
  if id == "" then r.DeleteExtState(EXT, "midi_action", true) else r.SetExtState(EXT, "midi_action", id, true) end
end

-- 1 open, 0 closed, -1 the chosen editor does not say
function M.state()
  local cmd = M.command()
  if not cmd then return r.MIDIEditor_GetActive() and 1 or 0 end
  return r.GetToggleCommandState(cmd)
end
-- any MIDI editor open: the chosen one, or REAPER's
function M.is_open() return r.MIDIEditor_GetActive() ~= nil or M.state() == 1 end

-- opens the selected MIDI item
function M.open()
  local cmd = M.command()
  if not cmd then r.Main_OnCommand(BUILT_IN, 0)
  elseif r.GetToggleCommandState(cmd) ~= 1 then r.Main_OnCommand(cmd, 0) end
end
function M.close()
  local ed = r.MIDIEditor_GetActive()
  if ed then r.MIDIEditor_OnCommand(ed, 2) end     -- File: Close window
  local cmd = M.command()
  if cmd and r.GetToggleCommandState(cmd) == 1 then r.Main_OnCommand(cmd, 0) end
end

function M.selected_midi()
  for i = 0, r.CountSelectedMediaItems(0) - 1 do
    local take = r.GetActiveTake(r.GetSelectedMediaItem(0, i))
    if take and r.TakeIsMIDI(take) then return true end
  end
  return false
end

-- REAPER's editor <> your own; an open one makes way for the other. Returns what is chosen
-- now as text, or nil when no action was chosen yet.
function M.switch()
  local to_own = M.command() == nil
  local own = M.resolve(M.action())
  if to_own and (not own or own == BUILT_IN or M.circular(own)) then return nil end
  local open = M.is_open()
  if open then M.close() end
  M.set_choice(to_own and "other" or "")
  if open and M.selected_midi() then M.open() end
  return to_own and M.name(own) or "REAPER's MIDI editor"
end

return M
