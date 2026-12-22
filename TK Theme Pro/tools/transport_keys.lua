-- @noindex
-- Written by tk_pro_gen.py: the transport's keys that can have another action (name, what it is, REAPER's
-- action), in the order of the bits of proOwn; the ones that are lit, in the order of proState; the icons
return {
  keys = {
    { "Menu", "Track manager", 40906 },
    { "Info", "Project settings", 40021 },
    { "Undo", "Undo", 40029 },
    { "Redo", "Redo", 40030 },
    { "Keys", "Virtual MIDI keyboard", 40377 },
    { "Sync", "External timecode sync", 40620 },
    { "PreR", "Pre-roll when recording", 41819 },
    { "Punch", "Auto-punch: record inside the time selection only", 40076 },
    { "Xfade", "Auto-crossfade", 40041 },
    { "PreP", "Pre-roll when playing", 41818 },
    { "Set", "Metronome and pre-roll settings", 40363 },
    { "Prev", "Previous marker", 40172 },
    { "Back", "Rewind a little", 40084 },
    { "Ahead", "Forward a little", 40085 },
    { "Next", "Next marker", 40173 },
    { "Metro", "Metronome", 40364 },
    { "Mono", "Master in mono", 40917 },
    { "Midi", "MIDI editor", 40153 },
    { "Chan", "FX chain of the last touched track", 40291 },
    { "Mixer", "Mixer", 40078 },
    { "Media", "Media Explorer", 50124 },
  },
  lit = { "Mixer", "Media", "Midi", "Chan", "Metro", "Sync", "Punch", "PreR", "PreP", "Xfade", "Mono" },
  icons = { "star", "bolt", "flag", "disk", "export", "camera", "lens", "eye", "lock", "note", "wave", "grid", "list", "phones", "trash", "plus" },
  most = 3,
}
