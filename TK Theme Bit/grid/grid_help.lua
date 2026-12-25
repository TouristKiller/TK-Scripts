-- the Help page of TK Grid: { title, lines }
return {
  { "What it is", { "Build your own synth (Poly Grid) or effect (FX Grid) from small modules and cables. What you build is one plug-in on the selected track: it saves with the project and its knobs can be automated." } },
  { "Start", {
    "Select a track. + Poly Grid gives a small synth, + FX Grid an empty effect. Or take a ready-made one from the menus Synths and Effects. Synths has them by kind: bass, leads, keys, pads and so on. Those under With your own sample want a sound file in the Sampler; it stays when you try the next one. The menu stays open, so you can try one after another; click beside it to close it.",
    "To play a synth: arm the track, choose your MIDI keyboard as its input and turn monitoring on. A MIDI item works too.",
    "Save keeps a Grid under a name, for any project. Yours are in the menu My own, with Delete at the bottom while one is open." } },
  { "Modules and cables", {
    "Click a module on the shelf to add it, or drag it to its place. Drop it on a cable to put it in between, or on a module to replace that one.",
    "Drag from a dot on the right of a module to a dot on the left of another. Click the end of a cable and drag it away to unplug.",
    "A cable can also go to a knob: that knob then moves. The row under the knobs sets how far, x takes the cable away.",
    "Mouse wheel: zoom. Drag the background: move around. Fit: everything in view. Map: the whole Grid small in the corner; drag in it to go somewhere, click a module there to zoom to it (it stays away while everything is in view). Delete: removes the chosen module." } },
  { "Wavetables", {
    "The Wavetable module plays a row of waves; Position goes through them. Put a cable from an envelope or LFO on Position and the sound moves.",
    "Tables opens the list: built-in ones, the folders of Serum, Surge XT and Vital if they are on this computer, and your own with Add folder. A click puts one in at once. The arrows take the next one.",
    "It reads .wav, .wt and Vital tables that were drawn. Vital tables made in another way: export them as .wav in Vital.",
    "3, 5 or 7 stacks that many copies, a little out of tune, for wide and thick sounds. Every copy costs CPU.",
    "Warp bends the wave while it plays. sync: starts over ever faster, for tearing leads. bend and pwm: pressed together on one side. mirror: there and back. Put an envelope or LFO on the knob Warp to hear it move.",
    "Oscillator has 3, 5 and 7 copies as well: a saw with 7 is a supersaw, and costs a third of a wavetable with 7." } },
  { "Steps", {
    "A row of values, one after the other, in time with the project. Draw them with the mouse; double-click puts a step back.",
    "Put a cable from out on any knob. For a melody: turn on SEMI, and + / - to go below the note as well, and put out on the pitch of an oscillator.",
    "gate opens an envelope with every step: put it on the gate of an ADSR and turn NOTE off there. A step all the way down is a rest.",
    "NOTE starts the row again with every note, ONCE plays it one time. fwd, back, ping and random set the order.",
    "< and > move all steps one place, Random and Flat fill them. A cable on a step itself moves that step." } },
  { "Envelope with your own points", {
    "The module Envelope has 2 to 8 points. Drag a point for its time and level, or the small ring on a line to bend it.",
    "Double-click on an empty spot adds a point, on a point takes it out, on a ring makes the line straight.",
    "hold: waits at the dashed line until you let the key go. loop: goes round up to that line while you hold. once: plays to the end by itself.",
    "Speed makes the whole envelope faster or slower. With a cable to in it also sets the loudness, out is then the sound." } },
  { "Macros", {
    "The module Macros has four knobs that move others. Drag from one of its dots to a knob; the row under that knob sets how far. One macro can move as many knobs as you like.",
    "A handy start for a sound of your own: one macro on the cutoff, the fold and the reverb together. See One knob pad under Synths, Pads." } },
  { "Held and smooth", {
    "Sample / Hold takes a value of what comes in at every gate and keeps it. Noise at in and a square LFO at gate give the classic random steps; the gate of Note In gives every note a value of its own.",
    "track follows while the gate is open and stands still when it closes. Without a cable at gate it runs at its own Rate.",
    "Lag makes jumps smooth. Put it behind Steps for sliding notes, or behind a square LFO for a soft chopper. Up and Down have their own time; line with a pitch moves at so many ms an octave." } },
  { "In the key", {
    "Pitch Quantize brings whatever comes in to the nearest tone of a scale: random values, an LFO or steps become a melody that fits. Put out on the pitch of an oscillator.",
    "PROJECT KEY follows the key at the top of TK Bit. For a scale of your own use the arrows, or click the keys on and off.",
    "KEYS on: in moves away from the note you play. Shift with nothing plugged in gives a second voice: about 3 or 4 semitones is a third that stays in the key.",
    "gate shuts for a moment at every new tone. Put it on the gate of a Pluck, or of an ADSR with NOTE off, and every tone is struck." } },
  { "Sidechain", {
    "Sidechain In listens to another track. Click its list and choose, for example, your kick. That track gets a send to channels 3 and 4 of this one; you will not hear it here, and undo takes it away again.",
    "duck goes down whenever that track is loud. Put it on the gain of a VCA and the sound dips with every kick. Duck: how deep. Release: how slowly it comes back.",
    "env goes up instead: good for the cutoff of a filter. gate opens above Level and can strike an ADSR with NOTE off, or a Sample / Hold.",
    "The send is taken before the fader, so it also works with the kick turned down, but not with it muted. A track that already gets this one's sound cannot be chosen." } },
  { "Gates", {
    "A gate is a signal that is open or shut: a note, a square LFO, a step. Put one on the gate of an ADSR with NOTE off, a Pluck or a Sample / Hold to strike it.",
    "Rhythm makes them in time: Hits spread evenly over Steps. out opens at the hits, rest at the steps between, so one module can play a bass and a hat.",
    "Chance sends every gate to yes or to no. In a chord every note tosses its own coin. Loop makes the choices come back, so they become a pattern.",
    "Repeat makes a roll of one gate. Logic puts two gates together, or makes a gate of any signal (over)." } },
  { "Filters and shapers", {
    "Wavefolder: more Fold, more harmonics. Put an envelope on mod. Best on a sine or triangle.",
    "Comb rings at a pitch: with Noise in it you get a flute or tube, with a short click a string.",
    "Formant speaks vowels: put an LFO or Steps on mod, and a saw in it.",
    "Ring Mod: ring and am for bells and robots; up and down with less than 1 Hz and Mix at half for an endless swirl.",
    "Phaser and EQ run once for all notes in a synth: put them near Out." } },
  { "Glide, mono and legato", {
    "Glide / Mono in the top line adds the module Glide. It works for the whole synth and needs no cables.",
    "poly: as many notes as Voices. mono: one note at a time, each starts again. legato: a note played while another is held goes on in the same sound. Let it go, and the one still held comes back.",
    "Glide is the time to the next note. TIED ONLY: it glides only when you play tied.",
    "Bend range sets how many semitones the pitch wheel goes, up to 48. Without this module it is 2." } },
  { "Pluck", {
    "A string that every note strikes. It dies away by itself, so it needs no ADSR.",
    "Hardness and Position set the attack, Damp and Decay how it goes on. Low notes ring longer than high ones.",
    "Stiffness moves the higher harmonics apart: a kalimba, a bar, a bell.",
    "RING lets it ring on after the key is let go. A square LFO on gate strikes it over and over.",
    "In the FX Grid with KEYS off, the sound of the track makes the string ring: drums become chords." } },
  { "Reverb and Chorus", {
    "Both are in Space, in the Poly Grid and in the FX Grid. They have their own Mix: put them in the line, right before Out.",
    "In a synth they run once for all notes together, so the tail goes on after a note has stopped, and more notes cost nothing extra.",
    "Reverb: long Decay with a little Shimmer for pads, short Decay and small Size for a room.",
    "Chorus: a Delay around 1 ms with much Feedback makes a flanger." } },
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
