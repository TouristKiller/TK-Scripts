-- the Help page of TK Grid: { title, lines }
return {
  { "What it is", { "Build your own synth (Poly Grid) or effect (FX Grid) from small modules and cables. What you build is one plug-in on the selected track: it saves with the project and its knobs can be automated." } },
  { "Start", {
    "Select a track. + Poly Grid gives a small synth, + FX Grid an empty effect. Or click one of the examples.",
    "To play a synth: arm the track, choose your MIDI keyboard as its input and turn monitoring on. A MIDI item works too.",
    "Save keeps a Grid under a name, for any project. Yours are in the row My own." } },
  { "Modules and cables", {
    "Click a module on the shelf to add it, or drag it to its place. Drop it on a cable to put it in between, or on a module to replace that one.",
    "Drag from a dot on the right of a module to a dot on the left of another. Click the end of a cable and drag it away to unplug.",
    "A cable can also go to a knob: that knob then moves. The row under the knobs sets how far, x takes the cable away.",
    "Mouse wheel: zoom. Drag the background: move around. Fit: everything in view. Delete: removes the chosen module." } },
  { "Knobs", { "Drag up and down, with Shift for small steps. Double-click: back to the start value. Ctrl+Z works for everything." } },
  { "Notes", {
    "In a synth most modules hear the notes by themselves: see the keys NOTE and KEYS on a module.",
    "An effect hears one note at a time, the last one played. LFO, Random, Filter and Sampler have a key for it. Note: at the top shows what comes in, a click lets go of a hanging note.",
    "An effect behind a synth on the same track: turn on Pass notes in the synth." } },
  { "Other plug-ins", { "Modulator Out moves a knob of any plug-in on the same track. Drag from its dot to a knob in TK Bit's Devices panel, or turn the knob a little in the plug-in's own window and press the button on the module." } },
  { "Good to know", {
    "Over arrange lays this window on REAPER's track area (needs js_ReaScriptAPI).",
    "2x quality sounds cleaner with distortion and FM, and costs about twice the CPU.",
    "A project with a Grid, opened on another computer: start TK Grid once there, it makes the plug-in again from the project. Sample files have to be there too." } },
}
