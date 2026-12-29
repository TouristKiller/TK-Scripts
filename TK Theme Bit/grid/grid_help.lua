-- the Help page of TK Grid: { title, lines }
return {
  { "What it is", { "Build your own synth (Poly Grid) or effect (FX Grid) from small modules and cables. What you build is one plug-in on the selected track: it saves with the project and its knobs can be automated." } },
  { "Start", {
    "Select a track. + Poly Grid gives a small synth, + FX Grid an effect with only its in and out. Empty synth and Empty effect have nothing in them at all: build from the first module, and end at Out. With a Grid on the track these are under the + key. Or take a ready-made one under Presets: Synths, by kind (bass, leads, keys, pads and so on), and Effects. The arrows beside it go to the one before and the next. Find a preset looks in all lists, also for a module (compressor) or a setting (303). Those under With your own sample want a sound file in the Sampler; it stays when you try the next one. The menu stays open, so you can try one after another; click beside it to close it.",
    "To play a synth: arm the track, choose your MIDI keyboard as its input and turn monitoring on. A MIDI item works too.",
    "Save keeps a Grid under a name, for any project. Yours are under Presets, My own, with Delete at the bottom while one is open." } },
  { "Build", {
    "The key with the magic wand, next to the dice. You choose card by card: a synth or an effect, what kind, what it is made of, its character, what moves, and the space around it. You hear every choice at once: play while you try them. Next goes on, Choose for me takes any card.",
    "Your choices make a sentence. Click a word in it to change only that. Click the card that is lit again for another one of the same sort. What you turned by hand in the other parts stays.",
    "You begin with only the sound itself, and every step puts something on it: character, motion, space. What you get is an ordinary Grid.",
    "Evolve is the last step: eight that look like your Grid. Every ring is a part, the bright rings are what is new. Click one to hear it, and Evolve again to go on from there.",
    "Evolve works for any Grid, a preset too: open it, click the wand and choose Evolve. Its modules and cables stay, its knobs turn: 1 is close to it, 8 far away. Volume and tuning are left alone. With the arrows beside Presets you go to another one." } },
  { "Dice", {
    "The die in the top row opens a tray with dice, in the place of the modules. Choose a mood (or Any) and press Roll the dice: a new synth, or a new effect, is built for you out of ordinary modules, to play, change and save like any other. On a track without a Grid you choose Synth or Effect on the right; with an instrument on the track it starts at Effect.",
    "Every die is one part: Sound, Colour, Shape, Motion and Space (an effect has no Sound). Click one die to throw only that one again. The others stay, with the knobs you turned in them; modules and cables you added yourself go.",
    "A closed lock under a die: it stays when you roll the rest. So keep the sound you like and throw everything around it, also in another mood.",
    "Back, on the right, or Ctrl+Z brings back the Grid from before a throw. The dice belong to the Grid: they are still there in a saved project.",
  } },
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
  { "Granular", {
    "Granular cuts a sound into short pieces, grains, and plays a cloud of them. Position says where they come from: click in the picture, or put an LFO on the knob.",
    "Speed 0 freezes the sound there; 1 goes through it as fast as it was made, whatever the note: a sample gets longer or higher without the other. Below 0 it goes back.",
    "Short grains (under 50 ms) buzz and stutter, long ones flow. Spray takes them from places further apart. EVEN with very short grains makes a tone of its own.",
    "The eight built-in sounds need no file: the arrows go through them. For a sound of your own: drop a file on it, or press File or From item. The part used is at most the same as in the Sampler.",
    "Jumps lets some of the grains sound an octave, or a fifth and an octave, higher. It sits well behind a long Reverb.",
    "Every grain costs CPU, for every note: Density 3 or 4 is usually full enough." } },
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
    "The ADSR can go round too: LOOP repeats its Attack and Decay while you hold the note.",
    "A cable on a point moves its level. Click Time in the row of that cable, below the module, and it moves the time instead: with loop, an LFO then opens and closes the attack.",
    "Speed makes the whole envelope faster or slower. With a cable to in it also sets the loudness, out is then the sound." } },
  { "Macros", {
    "The module Macros has four knobs that move others. Drag from one of its dots to a knob; the row under that knob sets how far. One macro can move as many knobs as you like.",
    "A handy start for a sound of your own: one macro on the cutoff, the fold and the reverb together. See One knob pad under Synths, Pads." } },
  { "Morph: four sounds in one", {
    "The module Morph is a square with a sound in every corner: A, B, C and D. Drag the spot, and every knob of the Grid goes smoothly from one sound to the other. It needs no cables.",
    "Turn knobs until you like what you hear and press Save A. Turn on and press Save B, and so on. A corner you have not saved is the sound as it was when you added the module.",
    "No idea where to start? Vary keeps your sound in A and makes three variations of it for the other corners. Pitch and volume stay as they are.",
    "A knob you turn later changes in all four corners, until you save a corner again.",
    "X and Y are knobs like any other: put an LFO, a macro or the modulation wheel on them, or automate them in REAPER." } },
  { "Held and smooth", {
    "Sample / Hold takes a value of what comes in at every gate and keeps it. Noise at in and a square LFO at gate give the classic random steps; the gate of Note In gives every note a value of its own.",
    "track follows while the gate is open and stands still when it closes. Without a cable at gate it runs at its own Rate.",
    "Lag makes jumps smooth. Put it behind Steps for sliding notes, or behind a square LFO for a soft chopper. Up and Down have their own time; line with a pitch moves at so many ms an octave." } },
  { "Share a Grid", {
    "Share copies the whole Grid as one line of text. Put it in a forum post, a message or a note.",
    "To load one: copy the line, from TKG1: up to and including the = at the end, and press Paste code under the +. You see what it is before you press Load.",
    "The modules, cables and knobs are in it, and wavetables you made yourself. Samples and tables of other synths are not: only their names go along.",
    "A code can only hold modules and settings this window knows. It cannot run anything on your computer." } },
  { "Draw a wavetable", {
    "Press Draw... on a Wavetable. Draw the wave with the mouse on the left, or its harmonics on the right. The synth plays what you draw, also in a note you hold.",
    "At the top are the waves in a row. Click one to work on it: Position goes along, so that is the one you hear. + Wave adds one.",
    "Make a row of it turns one wave into sixteen: Open, Sync, Squeeze, Fold or Drift. Then move Position with an envelope or LFO and the sound travels through them.",
    "From a sound takes 32 waves out of the audio item you selected, or out of a file. A voice, a guitar or a horn on one note works best.",
    "Save writes it as a .wav in My wavetables and puts it in the module. It never writes over another table. Back to the old one leaves everything as it was." } },
  { "Live Grains", {
    "Live Grains makes a cloud of the sound that comes in now. It keeps the last seconds and plays short pieces of them, spread in time and from left to right.",
    "Back is how long ago the pieces are taken, Spray how far apart. Small Size with little Density stutters, large Size with much Density is a haze.",
    "FREEZE holds what came in last. The cloud goes on for as long as you like while the track plays something else, or nothing. Automate it, or put a gate on freeze: with the gate of Note In a key holds the sound.",
    "Jumps lets part of the pieces sound an octave higher, or a fifth and an octave. With Feedback every round climbs further.",
    "In a Poly Grid it comes after the voices: put it before Out." } },
  { "Resonator", {
    "The Resonator is a body that rings along with what goes in: a string, a tube, wood, glass, a bell or a drum skin. Put drums, a voice or noise in it.",
    "In a Poly Grid it can also be the instrument: leave in empty, and every note strikes it.",
    "Tones makes it one body, two a fifth apart, a chord, or a whole scale like the open strings of a harp. chord and scale take their tones from the key below; PROJECT KEY follows the key at the top of TK Bit.",
    "In an effect KEYS is off: it is tuned to the root of the key. Turn KEYS on and the notes on the track play it.",
    "Decay is how long it rings, Damp lets the highs go sooner, Tone is how bright, Position is where it is struck, Stretch pulls the partials apart. Short and dull is a thud, long and bright a bowl." } },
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
    "Filter has five models. SEM goes from low-pass over notch to high-pass with Low - High, a knob you can put a cable on. 303 sings with Res high and an envelope on mod: the acid sound.",
    "Compressor takes off what is louder than Threshold: 4 Ratio leaves 1 dB of every 4. A slow Attack lets the hit through (punch), a long Release evens things out. The orange bar shows how much is taken off.",
    "Put Sidechain In on its key and another track decides, so a kick can make a pad pump. Set Gain of Sidechain In to 0 and turn Threshold until the bar moves.",
    "Compressor, Phaser and EQ run once for all notes in a synth: put them near Out.",
    "A Filter from before these models keeps the ones it had. Drag a new Filter onto it to swap it; cables and knobs stay." } },
  { "Modules of your own", {
    "Make one module out of several. Press the key with the two blocks, top right, and drag around the modules you want together, or click them one by one. Quicker: hold Shift and drag around them. Then press Make it one module.",
    "The list on the right says what is on the front: click knobs and sockets on or off, up to 12 knobs. Give it a name there. Edit... on the module brings the list back.",
    "Open shows the modules in it, Close puts them away again. While it is open you can change everything as always, and a module you drop in the frame joins it. Unpack makes them loose modules again.",
    "Keep it puts your module in the row with modules, under My modules, for every Grid. (Presets has whole Grids: those you keep with Save, in the top row.) The cross on it there deletes it; Grids that have it keep it.",
    "Nothing about the sound changes, and it costs nothing extra: inside are the same modules. They also go along in a saved Grid and in a code." } },
  { "Glide, mono and legato", {
    "Glide / Mono, in the list under the number of voices, adds the module Glide. It works for the whole synth and needs no cables.",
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
    "An effect behind a synth on the same track: turn on Pass notes in the synth, in the list under its number of voices." } },
  { "Other plug-ins", { "Modulator Out moves a knob of any plug-in on the same track. Drag from its dot to a knob in TK Bit's Devices panel, or turn the knob a little in the plug-in's own window and press the button on the module." } },
  { "Notes to other plug-ins", {
    "Note Out plays the plug-ins that come after this Grid on the track: a synth, a sampler, or another Grid. It sends notes, no sound.",
    "In a synth with KEYS on it follows what you play. A cable at gate gives it a rhythm: Rhythm, Steps, Chance, Repeat. A cable at pitch chooses the notes: Random through Pitch Quantize stays in the key.",
    "In an FX Grid it plays by itself, or with the sound: Follower, then Logic on over, then gate. gate: as long as the gate is open. time: always as long as Length. PLAY: only while REAPER plays, silent at stop.",
    "Many instruments replace the sound that comes in. To hear the Grid itself as well, put the instrument on a track of its own and send the notes there." } },
  { "Colours", {
    "The round key top right: Colours of my theme goes along with the REAPER theme you use, dark or light. Bit's own colours stay as they are. Same as TK Theme Bit does what you chose in its Settings for all its windows. The colours of modules and cables say what they are, so they stay." } },
  { "Good to know", {
    "The + at the top puts another Grid on this track or takes this one away. The key with the number of voices also has Glide / Mono and Pass notes; it is orange while one of those is on.",
    "The signs on the right: Fit, Tidy up, Scope, Map, Help and Over arrange. Point at one to see what it does.",
    "Over arrange lays this window on REAPER's track area (needs js_ReaScriptAPI).",
    "2x (2x quality) sounds cleaner with distortion and FM, and costs about twice the CPU.",
    "A project with a Grid, opened on another computer: start TK Grid once there, it makes the plug-in again from the project. Sample files have to be there too." } },
}
