-- @noindex
-- TK Theme Bit - PLAY button, left of the transport keys as in Bitwig: how REAPER records and
-- plays. A switch shows its state and leaves the menu open, so you can set several at once.
local dir = ({reaper.get_action_context()})[2]:match("^(.*)[\\/]")
local M = dofile(dir .. "/TK_Theme_Bit_Menu.lua")
M.show({
  { head = "RECORDING" },
  { 40252, "recnormal", "Record Normally" },                -- Record: Set record mode to normal
  { 40076, "punch", "Punch In/Out at Time Selection" },     -- Record: ... time selection auto-punch
  { 40253, "punchitem", "Punch In/Out at Selected Clips" }, -- Record: ... selected item auto-punch
  { 41186, "tape", "New Recording Trims Old Clips" },       -- Options: New recording trims existing items (tape mode)
  { 41819, "preroll", "Pre-roll Before Recording" },        -- Pre-roll: Toggle pre-roll on record
  0,
  { head = "PLAYBACK" },
  { 41818, "preroll", "Pre-roll Before Playback" },         -- Pre-roll: Toggle pre-roll on play
  { 40364, "metro", "Metronome" },                          -- Options: Toggle metronome
  { 1068, "loop", "Loop" },                                 -- Transport: Toggle repeat
  { 40036, "follow", "Follow Playhead" },                   -- View: Toggle auto-view-scroll during playback
  { 41817, "follow", "Keep Playhead in the Middle" },       -- View: Continuous scrolling during playback
  0,
  { head = "AUTOMATION" },
  { 40070, "envfollow", "Automation Follows Clips" },       -- Options: Move envelope points with media items
  0,
  { 40363, "prefs", "Metronome, Count-in and Pre-roll..." }, -- Options: Show metronome/pre-roll settings
})
