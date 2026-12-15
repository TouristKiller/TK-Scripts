-- @noindex
-- TK Theme Bit - show or hide REAPER's menu bar (Windows, with TK Native Helper 1.1.0 or newer).
-- The same switch as Settings > Window > Menu bar, and in the FILE menu. Bind a key to it in the
-- Actions list for one keystroke. Its on/off state is the menu bar's: shown = on.
local r = reaper
local _, _, sec, cmd = r.get_action_context()
if not r.GetOS():find("Win", 1, true) then
  r.ShowMessageBox("Hiding REAPER's menu bar works on Windows only.", "TK Theme Bit", 0)
  return
end
if not (r.TK_SetMainMenuVisible and r.TK_IsMainMenuVisible) then
  r.ShowMessageBox("Hiding REAPER's menu bar needs TK Native Helper 1.1.0 or newer.\n\n"
    .. "Install it with ReaPack, then restart REAPER.", "TK Theme Bit", 0)
  return
end
local shown = not r.TK_IsMainMenuVisible()
r.TK_SetMainMenuVisible(shown)
r.SetToggleCommandState(sec, cmd, shown and 1 or 0)
r.RefreshToolbar2(sec, cmd)
