-- TK Theme Bit: the Help chapters of TK Bit Devices (the device row, the Bit devices, modulators,
-- containers, the Drum Machine). One file for two readers: the Settings window's HELP shows them
-- among its chapters, and the Devices panel shows them in its own Help window (Help in the "..." menu of its head), so they
-- can be read when the theme itself is not in use. Blocks as Settings' HELP:
--   { "h", "Heading" }  { "p", "Paragraph" }  { "k", "Key / mouse", "What" }  { "i", "Name", "What" }
return {
  { "Devices", {
    { "p", "TK Bit Devices is Bitwig's device panel: the selected track's plug-ins side by side in one row, "
      .. "each with its parameters, remote controls and modulators. Open it with the Devices icon or D "
      .. "(Bitwig shortcuts), and dock it at the bottom." },
    { "h", "The browser" },
    { "p", "Click a + (between the devices, inside a container, an empty pad) for the browser, as Bitwig's: "
      .. "right-click a + for the quick menu (paste, REAPER's own FX browser)." },
    { "i", "Left", "What to add: Everything, Bit (all of TK Theme Bit's own: devices, containers and modulators; a "
      .. "modulator picked here goes with the track's own, under the track strip's arrow), Instruments, Audio FX, Note FX "
      .. "(the Bit devices among them, Location "
      .. "Devices), Plug-ins (others' only), FX Chains, Track Templates (their tracks, after the selected one) and Recent "
      .. "(the last 40 picked). The kind shows big at the top of the second column." },
    { "i", "Location / File Kind / Category / Creator / Folder / Collection", "Filters: click a row, then a value "
      .. "below (with its count). A click picks that one only, as in a file explorer; Ctrl+click adds or removes one, so categories can be several at once; right-click a row clears it. Categories and creators are "
      .. "REAPER's own (its FX browser's tags), folders are yours from REAPER's FX browser, smart folders included. For plug-ins, Folder has two keys on top: REAPER (your folders from its FX browser) and Disk (the plug-ins' folders on disk as they are installed: VST, VST3, CLAP, REAPER's own and JS; read once, Rescan reads them again). REAPER does not tell which VST or CLAP is a MIDI effect: once Disk has been open, those in a folder called MIDI (MIDI FX, MIDI Effects, Note FX, ...) count as Note FX. At FX Chains and Track Templates, Folder is your folders on disk, with their subfolders (Disk too): the arrow before a folder (or a double-click on its name) opens or closes it, Shift does its subfolders too; at first only the top folders show." },
    { "i", "With a Bit panel", "The tile with a small orange curve shows the plug-ins you have that open with a panel of Bit's own in the row "
      .. "(ReaEQ, ReaComp, ReaDelay, ReaGate, ReaLimit, ReaXcomp, ReaVerbate, OTT, Diva, Vital, some of Kilohearts', Valhalla's Supermassive, VintageVerb, Room, Plate and Delay, FabFilter's Pro-Q 4, Pro-C 2, Pro-L 2, Pro-R 2, Pro-G and Pro-DS, and more). In the other lists the same mark stands behind their names." },
    { "i", "Use for this place", "As Bitwig's browser contexts: the browser can start differently for each place it opens from (a + before or after the instrument, an empty instrument or audio track, a drum pad, a container, Replace, the modulators' +, TK Bit Browser). Without a saved start it opens where it fits, as Bitwig: before the instrument Note FX, after it Audio FX, on an empty instrument track or a pad Instruments. The key under the filter rows saves the section, every filter, the open filter tab and the sort for the place you opened it from; it turns blue when they are saved. Switching sections keeps your filters, as in Bitwig." },
    { "i", "Reset", "Click the section you are in again: back to this place's saved filters (when they are for this section), else every filter and the search off." },
    { "k", "Search", "Type words: every one must match (name and creator). Up / Down choose, Enter or double-click adds, Esc closes." },
    { "i", "On its own", "The action TK Bit Browser opens the browser without the Devices panel (and without the "
      .. "theme): what you pick goes on the selected track, after the FX shown in its open FX window, else at the end. It "
      .. "stays open, so pick more; Esc or Cancel closes it. (No modulators and no dragging there: they need the panel.)" },
    { "k", "Drag from the list", "Drag a plug-in or device out of the list onto a + in the row, in a container or onto a "
      .. "pad: it goes exactly there (the place lights up)." },
    { "i", "Replace...", "Right-click a device > Replace...: the browser opens at its place; what you pick goes there "
      .. "and the old device goes (its modulation too)." },
    { "i", "Presets", "The Presets key (right) shows a plug-in's presets without loading it: your own and the programs "
      .. "REAPER knows of it. Pick one and it goes on with the plug-in. Esc, or Back to the list, returns." },
    { "i", "Preview / Live", "For instruments: Preview loads it on a hidden track and plays a chord; Live does that for every "
      .. "instrument or preset you stay on. The hidden track goes when the browser closes." },
    { "i", "FX chain preview", "For FX chains: play your project (or the track's input) and click Preview: the track's sound "
      .. "goes through that chain on a hidden track, and its own way out is off meanwhile. A chain with an instrument "
      .. "gets the track's MIDI notes instead (as the items play them), so put notes on the track. Live switches chains as you "
      .. "select them. Stop preview, picking something or closing the browser puts everything back. The hidden track "
      .. "goes to the master, so a folder's own FX above the track are not heard during the preview." },
    { "i", "Track template preview", "The line above the keys says what Preview plays for the template you select. "
      .. "With items (audio or MIDI): its own items, looped, through its own FX and instruments: its tracks go on hidden "
      .. "tracks and play soloed; the loop, cursor and solos come back when you stop. With an instrument but no items: a "
      .. "chord on it. With effects only: the key says Preview on track, and your selected track plays through its FX "
      .. "(press play), as an FX chain does. Without items or FX there is nothing to hear. Sends between its tracks are "
      .. "left out of the preview." },
    { "i", "A-Z / Most used", "At the right of the search: by name, or what you pick most on top." },
    { "i", "Write to REAPER's folders", "At Collection: your collections as folders of REAPER's own FX browser (Bit Favorites, "
      .. "Bit Red, ...). Your own folders stay as they are and a backup of the file is kept. Restart REAPER to see them." },
    { "i", "Right", "What the chosen one is: type, category, vendor, file kind, where it is, the folders it is in, its "
      .. "collections and, when there is one, its screenshot. Rescan reads REAPER's lists again (after installing "
      .. "plug-ins)." },
    { "i", "Delete", "Right-click a row: Delete... An FX chain (with its Bit data) or a track template goes to the bin; "
      .. "one of your own presets leaves its plug-in's preset file (a copy of that file goes to the bin). Factory "
      .. "presets cannot be deleted." },
    { "i", "Deleted (the bin)", "The bin at the bottom of the tiles on the left; a dot on it when something is in it. "
      .. "The list shows what is in it. Restore (or OK, double-click, Enter) puts the chosen one back where it came "
      .. "from; Delete... removes it for good; Empty the bin removes all. Right-click a row for the same. A preset "
      .. "file's copy can only be deleted." },
    { "i", "Collections", "The star (Favorites) and six coloured dots: click them on the right to put the chosen one in "
      .. "or take it out; the Collection filter shows one. In the list its dots show after the name. Give one your own name: pick it at Collection, then Rename... at the bottom (empty: its colour's name again); Write to REAPER's folders renames its REAPER folder too." },
    { "i", "Snapshots", "The magnifier in the search bar (as Bitwig): Save snapshot keeps the section, filters, open filter tab, search text and sort under a name; click a name to call it back, x deletes it. The device and the modulator browser each have their own." },
    { "i", "Smart collections", "In the magnifier's menu: Save smart collection, with a name and a colour. It becomes a source of its own in the left column (the section's tile with its colour dot). Its filters stay locked and it is worked out each time, so a new plug-in that fits is in it; the filter values offered are only those inside it. Delete it from the same menu while it is shown." },
    { "h", "The row" },
    { "k", "Shift+wheel, or drag with the middle mouse button", "Move the row sideways." },
    { "i", "Track strip", "First in the row: the track's colour, its kind (audio, instrument, group, master) and "
      .. "its name. Its arrow icon shows the track's own modulators (on the master: the project's), its knob icon the remotes." },
    { "i", "Channel panel", "The key with three small sliders, at the left of the panel's head: off, narrow or full (also in the \"...\" menu). "
      .. "Narrow: pan, volume, mute, solo, record, monitor and the fader with its meter. Full: input, output, width and notes too. "
      .. "Shift-drag: fine, double-click: reset. Width needs Stereo pan: right-click the pan knob for the kinds." },
    { "h", "Scenes: sounds of the whole chain, and a morph" },
    { "i", "What they are", "The four small squares in the track strip open them beside it. A scene keeps every knob of every device on the track, also inside containers, and of the modulators and remotes. Not kept: samples and wavetables." },
    { "i", "Save and call back", "Click an empty one to save the sound of now, its number to call it back, SAVE to save over it, x to clear it. Double-click: a name. 4 | 8 shows four or eight." },
    { "i", "Morph", "Choose A and B, switch MORPH on and drag the bar. Knobs glide, switches and lists change over halfway. Automated or modulated knobs stay out of it. Off: everything stays as it sounds then." },
    { "i", "Automate it", "The bar is a parameter: LANE gives it an automation lane (click again to hide or remove it), and a modulator can move it. It goes on with this window closed, and in a render." },
    { "i", "DEVICES", "Leave a device out: the scenes and the morph do not touch it then." },
    { "h", "Remotes: eight knobs per track, eight for the project" },
    { "i", "What they are", "The round knob icon in the track strip opens them beside it. Track: the eight knobs of this track. "
      .. "Project: the same eight on every track (they live on the master track). A remote can drive parameters of any device, "
      .. "also inside containers and on other tracks." },
    { "i", "Put a parameter on a knob", "Click an empty knob, then click a parameter: the knob takes it over and starts where the "
      .. "parameter is. The two are one from then on: turn either one. Or drag the parameter instead of clicking it, for an amount of your own." },
    { "i", "More parameters on one knob", "Click the small arrow at the knob, then drag the next parameter up or down for its amount. "
      .. "Right-click or Ctrl+click the arrow: it stays on, to do several. The number at the knob opens the list of its "
      .. "parameters: amount, invert, off, curve, remove." },
    { "i", "Names", "A knob is called after its first parameter. Double-click the name for your own; make it empty to go back." },
    { "i", "Right-click a knob", "Automation lane shows its envelope in REAPER, so you can draw or record it. Let go of its parameters "
      .. "takes everything off it. Below that: modulate the knob itself, as any other (a project knob: select the master track first)." },
    { "i", "+ between devices", "Adds REAPER's FX browser's plug-in there, a container (see Containers), or a "
      .. "Drum Machine from a kit." },
    { "i", "Drag in a plug-in", "From TK FX Browser, its Mini or Workbench's plug-in browser: drop it on any + "
      .. "(also inside a container) and it goes exactly there. Docked or not." },
    { "h", "A device" },
    { "i", "Strip", "The bar at the left: power (bypass), presets, remote controls, modulators. The name reads "
      .. "upwards." },
    { "i", "Presets (the folder)", "Next preset and Previous preset leave the menu open, to hear one after the other. Save preset... keeps the plug-in as it is now as a Bit preset; below it your presets and the "
      .. "plug-in's own. With more than eight there is a search box, ready to type in when the menu opens: every word must be "
      .. "in the name, in any order. Up / Down in the box try the previous / next preset found and keep the menu open, Enter "
      .. "loads the first one found, the x clears it. Next and Previous go through what was found; the search stays for this "
      .. "device until you clear it or search on another one." },
    { "i", "Whose plug-in", "A panel for another maker's plug-in has that maker's name on top of its picture and a line in a colour of its own along its left side (Bit's own devices "
      .. "have neither). The colours are ours. Product and company names belong to their owners; TK Theme Bit is not connected with them." },
    { "i", "ReaGate, ReaLimit", "Drag in the left picture: threshold and hysteresis, or threshold and ceiling. The right picture of ReaGate is how it opens and closes round a sound: Pre, Attack, Hold and Release." },
    { "i", "ReaXcomp", "Drag a band up / down for its threshold and left / right for its ratio, a border for the crossover. The bright part is what is left of the sound over the threshold; the line is how a sound of 0 dB comes out." },
    { "i", "OTT", "Each band has its own curve: blue is where soft sounds go up, orange where loud ones go down. Drag left / right for the thresholds, up / down for the gain. ReaGate, ReaXcomp and OTT do not tell how much they take off, so their panels show the settings only." },
    { "i", "ReaVerbate", "The picture is how long each frequency rings on. Drag left / right for Room size, down for more Dampening." },
    { "i", "FabFilter Pro-Q 4", "Double-click in the picture, or the + under it, for a band (up to 24); drag its dot, Alt+drag or the wheel is Q. Under it: ON, the shape, SPEC (the "
      .. "spectrum of what comes out), DEL, how steep it is and where it works (left, right, stereo, mid, side). The thick line is what left and right both get. Range turns a band dynamic: "
      .. "a dashed ring round its dot, and a thin line that shows how far it may go. What the dynamics do at this moment the plug-in does not tell." },
    { "i", "FabFilter Pro-C 2, Pro-L 2", "Drag in the left picture: threshold and ratio, or gain and output level. The right one is the gain reduction of the last seconds. The curve of Pro-C 2 is "
      .. "exact for Mastering, Bus, Punch and Pumping; the other styles bend a little differently." },
    { "i", "FabFilter Pro-G", "Drag in the left picture: threshold and ratio. The style is in the list at the right: gates, Upward (louder over the threshold) and Ducking. The line is drawn where the gate closes; "
      .. "it opens a few dB higher in some styles." },
    { "i", "FabFilter Pro-DS", "The left picture is the band it listens to: drag its two dots, or elsewhere up / down for the threshold and left / right for the range. What hangs from the top is what it takes away now: all of it (Wide) or the highs (Split). "
      .. "LISTEN lets you hear what makes it work; switch it off again." },
    { "i", "FabFilter Pro-R 2", "TAIL shows how long each frequency rings on, the highs at the top: drag left / right for Space, up / down for Brightness. DECAY EQ makes it longer or shorter per frequency, POST EQ louder or softer: they work as the picture of Pro-Q 4. "
      .. "LOCK keeps the Mix when you choose a preset, for a reverb on a send." },
    { "i", "FabFilter's own presets", "The bar on top of these six panels: < and > for the previous / next, a click on the name for the list, in FabFilter's own folders (yours too). A star: changed since. "
      .. "They are read from Documents/FabFilter/Presets; FabFilter presets folder... is for when they stand elsewhere. Lock Output in Pro-L 2 keeps the output where it is. The plug-in's own window keeps showing its old preset name: only the knobs were set." },
    { "i", "Valhalla's own presets", "REAPER does not see them, but Bit reads them from Valhalla's files: in the Presets menu of a Valhalla plug-in they stand in "
      .. "their folders (a click opens one), and the search finds a folder's name too. On the panels of Supermassive, VintageVerb, Room, Plate and Delay the bar on top has "
      .. "the name, with < and > for the previous / next; a star: changed since. Keep the Mix leaves the Mix knob as it is, for a send. Valhalla presets folder... is for "
      .. "when they are not found by themselves (the folder \"Valhalla DSP, LLC\"). The plug-in's own window keeps showing its old preset name: only the knobs were set." },
    { "k", "Click the name", "Select the device." },
    { "k", "Double-click the name", "Fold it to its strip, or unfold it." },
    { "k", "Double-click a knob", "Back to its default. Bit's devices and JSFX know theirs; a VST, AU or CLAP does not tell REAPER, so there you set it yourself (below)." },
    { "i", "Defaults of a plug-in", "Right-click a knob: Set to the middle (a pan), or Use this value as its default. For all its knobs at once: right-click the "
      .. "device's name > Use all values as defaults, best on a fresh one. It holds for every instance of that plug-in, in all projects; "
      .. "Forget its default(s) takes it back." },
    { "k", "Drag the name", "Move the device. The orange line shows where it lands: between devices, into a "
      .. "container's chain or layer, or out again. Its modulation goes along." },
    { "k", "Right-click the name", "Its menu: Active, Group into Chain, Rename, cut / copy / paste / duplicate / "
      .. "delete, which panes to show, the plug-in window. After a cut or copy, every + (also inside containers) "
      .. "has Paste at the top: it goes exactly there. A pasted container keeps its kind and remote pages." },
    { "k", "Ctrl+G", "Group the selected device into a new Chain (while the panel has the keys)." },
    { "k", "Space", "REAPER's play / stop while the panel has the keys (or what you put on Space in REAPER's actions list)." },
    { "k", "Alt+drag a modulated knob", "Its modulation amount, also afterwards, without the routing key. Below 0 it goes the other way." },
    { "k", "Dragging a knob", "The mouse hides and stays put, so you never run out of screen (needs js_ReaScriptAPI). "
      .. "A modulated parameter in the list shows where the knob itself lands." },
    { "k", "Colours", "\"...\" menu: the modulation colour (Auto turns it orange when your accent is blue), and with TK Theme or "
      .. "Any theme the accent's hue." },
    { "k", "Delta solo", "In the name's menu, under Active: you hear only what the device changes. While it is on, a lit triangle "
      .. "stands on the strip; click it to switch it off." },
    { "k", "Right-click a knob", "Also REAPER's own: Show in track controls, Show track envelope and MIDI learn for that parameter." },
    { "k", "Ctrl+Z / Ctrl+Shift+Z", "REAPER's undo and redo, while the panel has the keys (typing in a field keeps its own)." },
    { "i", "Offline", "A device that is offline (the Inspector's Active: Off, or REAPER's own) shows its strip and an "
      .. "Activate key; with the whole track off, Activate brings all of its devices back." },
    { "i", "Save as FX chain", "Right-click a device > Save as FX chain...: the device (or a whole container) with its "
      .. "modulators, as an FX chain in REAPER's FXChains folder (a subfolder if you like). Save all devices as FX chain... "
      .. "(the same menu) and the Inspector's Save as FX chain... at DEVICES save the whole track. Both show at once in the Bit browser at FX Chains." },
    { "i", "Parameters", "Every parameter in a list, with a knob above it for the one you touched last. Type in "
      .. "the search field to filter. The magnifier's menu: only automated and modulated ones, modulated ones "
      .. "on top, recent searches." },
    { "k", "Drag a knob", "Change it. Shift: fine steps. Right-click: its modulation menu." },
    { "k", "Hide parameters", "Right-click a parameter > Hide in the list, or Hide all like it (the same name but for "
      .. "its numbers: hundreds of MIDI CCs at once). Or search, then the magnifier's menu > Hide the found ones. Kept per "
      .. "plug-in; modulated and automated ones stay. The magnifier's menu shows the hidden ones again, or unhides all." },
    { "h", "Remote controls" },
    { "p", "The dial icon opens a pane of 8 knobs (4 x 2) per page, as on Bitwig's controllers. The pages are "
      .. "kept per plug-in, so a new instance has them too." },
    { "i", "Page menu", "Click the page name: choose a page, add one, make pages from the parameter groups "
      .. "(Osc, Filter, Envelope, ...), fill the next 8, clear or delete. Double-click it to rename." },
    { "i", "Learn", "Click an empty slot (the blue mark), then move a parameter in the plug-in window or click "
      .. "one in the list. The next empty slot waits; Esc stops." },
    { "i", "Modulator pages", "As in Bitwig, each modulator of the device is a page too (MODULATOR PAGES in the page "
      .. "menu, or right-click a tile > Its remote controls page): its knobs for a controller, without opening it." },
    { "h", "Controller knobs: your own MIDI or OSC controller" },
    { "p", "The ... menu > Controller knobs. Eight fixed knobs for your controller that go along with the remote control "
      .. "page you work on: select another device, or click another page, and they are on that one. Turn them and the "
      .. "parameter moves; move the parameter and a controller with lights or motors follows." },
    { "i", "Set it up", "Switch it on, press Learn under a knob and turn the knob on your controller. This is needed once: the knobs "
      .. "live in a small plug-in without sound, TK Bit Controller, in REAPER's Monitoring FX, and that is the same in every project." },
    { "i", "Buttons", "Previous and next page, previous and next device can be learned too. Use buttons that "
      .. "send a value at every press (momentary)." },
    { "i", "ReaLearn", "Touch a knob of TK Bit Controller in the Monitoring FX and learn it as a target, also for OSC." },
    { "i", "Which page", "The knob icon beside the page name is in the accent colour on the page your controller is on. "
      .. "A device without a page has nothing to turn: make one first. The knobs work while the Devices panel is open." },
  } },
  { "Bit EQ", {
    { "p", "Bit's own EQ, in the style of Bitwig's EQ+: 8 bands and a live spectrum, drawn in the device. Add "
      .. "it with + between devices > Bit EQ. Every value is a normal parameter: automate it, modulate it, put "
      .. "it on a remote control." },
    { "i", "Top row", "Shift moves every band up or down in semitones. Gain is the output level. Range (10, 20, "
      .. "30 dB) only sets the scale of the graph." },
    { "i", "Graph", "The grey spectrum is what comes out (it is only measured while you look at it). TILT is how much it leans (0, 3 or 4.5 dB per octave, one choice for every spectrum): 4.5 shows a mix about level, 0 is what is measured. The curve "
      .. "is the EQ: white where it is flat, coloured where it bends. Each band has a numbered node." },
    { "k", "Double-click an empty spot", "A new band there (a bell)." },
    { "k", "Drag a node", "Frequency and gain. Shift: fine steps." },
    { "k", "Alt+drag or wheel on a node", "Q (the width)." },
    { "k", "Right-click a node", "Its type: bell, low / high shelf, low / high cut (12 to 48 dB/oct), notch, "
      .. "band pass. Also on / off, reset and remove." },
    { "i", "Bottom bar", "The selected band: its number (click for the list), on / off, type, frequency, gain "
      .. "(a cut: its slope) and Q. Drag a value up or down; double-click the gain for 0 dB." },
  } },
  { "Bit Sampler", {
    { "p", "Plays a sample on the keys, as Bitwig's Sampler. Add one with + > Bit Sampler: it plays around C4 at "
      .. "once (ROOT). Every value is a normal parameter (automate, modulate, learn)." },
    { "p", "Two engines can play it, in the same view: BIT (its own) and RS5K (REAPER's ReaSamplOmatic5000). A Bit Sampler "
      .. "or a pad from before this choice and an RS5k you add yourself are RS5K until you switch them." },
    { "i", "ENGINE", "BIT or RS5K. Click the other one to switch this sampler: the sample, its settings, filter, automation, "
      .. "modulation and MIDI learn go along, and one undo brings the old one back. BIT is cleaner when transposed and adds STRETCH, QUALITY, ping-pong, play lines "
      .. "and COPY. When something can't go along (a ping-pong loop, or an RS5k with a note range or several samples) you are asked first. "
      .. "New Bit Samplers and samples on pads get the engine you chose last." },
    { "i", "Name", "The sample's file (blue, with the folder). Click it for another one, or drop a sample on the wave. "
      .. "A note in the name (Piano_C3.wav, Bass A#1, Pad-Eb2) sets ROOT to it (not on a drum pad)." },
    { "i", "One sample everywhere", "The action \"TK_Theme_Bit_Replace_Samples\" (REAPER's action list; give it a shortcut) puts the file "
      .. "selected in the Media Explorer, TK Media Browser or Workbench's Media Browser into every sampler on the selected tracks, BIT and RS5K, also inside a Drum Machine or a Layer. "
      .. "Every sampler keeps its own envelope, pitch, pan and modulation. One undo brings the old samples back." },
    { "i", "COPY", "Shown while the sample lies outside the saved project: copies it into the project's media folder and "
      .. "plays it from there. Use it before you move or share a project: REAPER does not collect this file by itself. A sample that "
      .. "is gone is looked for in that folder too." },
    { "i", "REV  NORM  MONO", "Reverse the sample, normalize it (0 dB peak) or mix it to mono. Each is a rendered "
      .. "copy of the original, together with TRANSP in one copy (Piano_C3 (rev, +3 st).wav); click a lit key to "
      .. "turn it off again, and with everything off the original is back." },
    { "i", "TRANSP", "Transpose the sample but keep its speed: pick the semitones (-24 .. +24) and Render. REAPER "
      .. "renders a copy with its own pitch shifter (the project's, elastique by default), next to the project's "
      .. "media, named like Piano_C3 (+3 st).wav, and the sampler plays that copy. The key then shows the amount; "
      .. "click it for another amount (always rendered from the original) or No transpose. Playing on the "
      .. "keys (ROOT) still repitches around it." },
    { "i", "ROOT", "Off: every key plays the sample at its own pitch (as a drum pad). Click it: the sample plays on "
      .. "the keys, chromatic, around a root note (C4 at first; on a drum pad the pad's own note, so the pad sounds the same); that key plays it at its own pitch. Drag ROOT up "
      .. "or down for another root. The KEYS key in Pitch does the same click." },
    { "i", "Mode", "SINGLE: one sample over the keys. SLICED: Slice to Drum Machine (below). VOICES: how many notes "
      .. "sound at once (1 = mono; drag up / down)." },
    { "i", "Play", "REPITCH: higher notes play the sample faster, lower notes slower. STRETCH (the BIT engine): every note plays it at "
      .. "the same speed and only the pitch changes, so a loop stays in time over the whole keyboard. Attacks stay sharp and in time." },
    { "i", "Stretch", "SPEED: 100 % = as recorded, 50 % = twice as long, 0 % = it stands still; automate or modulate it to move "
      .. "through the sample. GRAIN: the length of the pieces it is put together from; short for drums and speech, long for low "
      .. "notes, chords and pads. FIT sets SPEED so that Start to End lasts a whole number of beats at the project's tempo (once; "
      .. "click it again after a tempo change). In a low panel they share the right column with OUT: click OUT or STRETCH at its top. A loop has no XF here: each grain fades into the next by itself." },
    { "i", "Unison", "(the BIT engine) The box: how many voices every note has, 1 (off) to 8. DETUNE: how far the lowest and the "
      .. "highest are from the note, in cents. WIDTH: how far they are spread from left to right. Every voice starts at the same "
      .. "moment, so an attack stays sharp; it gets a little louder with many voices (turn OUT down if it clips). VOICES still counts "
      .. "notes. Each voice costs CPU as a note does: with many notes, Stretch and High, use fewer. Very low basses beat slowly: "
      .. "keep DETUNE small there." },
    { "i", "Quality", "How the sample is read between its samples. NORMAL is clean and light; HIGH is cleaner still and takes about "
      .. "3 times the CPU." },
    { "i", "Wave", "Drag the yellow flags (start and end) and, with Loop on, the blue one (loop start). "
      .. "Outside start and end the wave is dim. A stereo file shows both channels, left above right. The orange line is the envelope on the " 
      .. "sample's own time: attack, decay, sustain, and (dashed) the release, drawn ending at the end flag. "
      .. "Green lines: where the notes are that sound now." },
    { "k", "Click and hold", "Listen to the sample from there (the file itself; needs SWS)." },
    { "k", "Wheel", "Zoom in and out around the mouse. Zoomed in: drag to move, double-click for the whole sample." },
    { "k", "Ctrl+wheel", "Zoom the height (quiet samples; up to x32). Double-click: back." },
    { "i", "Under the wave", "The PLAY times, the LOOP start, XF (the loop's crossfade: drag up / down, so the "
      .. "end fades into the loop start) and the length." },
    { "i", "Pitch", "The sample's pitch in semitones (double-click: back to 0) and Glide. KEYS: play on the keys "
      .. "(see ROOT). LOOP: loop the sample while the note is held, from the blue flag; <> beside it plays the loop forwards and backwards in turn (ping-pong). PB: the pitchbend range." },
    { "i", "Filter", "Click OFF to add a filter (a TK Bit Filter right after the sampler; you don't see it as a device "
      .. "of its own, and it moves along with the sampler). The type key opens a menu: low / high / band pass, 12 "
      .. "or 24 dB. The big knob is Cutoff, the small slider Res (drag up / down). The filter has its own envelope "
      .. "(Atk, Dec, and Env: how many octaves it moves the cutoff, also downwards), Key (keytrack: the cutoff "
      .. "follows the notes, from C4) and Vel (higher velocity, a higher cutoff)." },
    { "i", "Envelope", "A D S R knobs. GATED: the sample stops when the note ends (with the release); ONE-SHOT: "
      .. "it plays to its end. R also fades out the last part of the sample, up to the End flag (not in a loop), on BIT as on RS5K."
      .. " NR: a release of its own for when the note ends (click NR to use it)." },
    { "i", "Out", "Pan, Vel (the gain at the lowest velocity; new samplers, pads and slices start at -30 dB, so they feel the velocity), VEL RANGE (the lowest and highest velocity that "
      .. "plays) and the big Out knob (the sampler's volume)." },
    { "i", "List icon", "All of the sampler's parameters; the wave icon there brings the sampler view back." },
    { "h", "Slice to Drum Machine" },
    { "p", "Click SLICED: the part between the start and end flags is cut into slices, and a Drum Machine "
      .. "gets a pad per slice, from C2 up (Slice 1, Slice 2, ...). Each pad is a sampler with the same file (the ENGINE you chose last; many slices of a long file stay RS5K, to save memory), its own "
      .. "start and end, so every pad has the full sampler view, choke, kits and so on. While the menu is open the "
      .. "cuts show on the wave (green-blue lines, numbered)." },
    { "i", "Transients", "Where the hits start (sensitivity: higher finds more), as TK Bit Clip Edit finds them." },
    { "i", "Beat grid", "Every 1/4, 1/8, 1/16 or 1/32 at the project's tempo." },
    { "i", "Equal parts", "2, 4, 8, 16 or 32 slices of the same length." },
    { "i", "Replace the Sampler", "On: the Drum Machine takes the sampler's place (one undo brings the sampler "
      .. "back). Off: the Drum Machine comes right after it. At most 64 slices." },
  } },
  { "Bit Step Seq", {
    { "p", "A step sequencer as a device, after Bitwig's Stepwise: + > Bit Step Seq (not the Steps modulator). Put it before a Drum Machine "
      .. "(it takes the pads as its rows, with their names), a Bit Sampler or any instrument. It plays with REAPER's "
      .. "transport, to the sample; the pattern is saved with the project, and every change is one undo step." },
    { "i", "S  M", "Solo or mute a row." },
    { "i", "Note", "Drag up / down for another note. Right-click: pick a pad, copy the row, paste a copied row into "
      .. "this one (its steps with all their settings, and its length; also into another Bit Step Seq), clear the row, remove it." },
    { "i", "Rate", "Click: 1/32, 1/16, 1/8, 1/4, 1/2, bar, 1/16T, 1/8T in turn; right-click goes back." },
    { "i", "Length", "Drag up / down, 1 to 64 steps. Rows of different lengths run against each other." },
    { "k", "Click a step", "On / off; drag along the row to switch more." },
    { "k", "Wheel on a step", "What the header's VEL / CHANCE / RATCH / COND / GATE / TIME / PITCH key says: the velocity (a higher fill plays "
      .. "louder; Shift: fine), the chance (a dark inner square: it plays only sometimes, bigger = rarer) or the ratchet (2 to 4 "
      .. "quick hits, shown as dividers) or the condition (a white corner): always, A:B = the A-th of every B rounds "
      .. "(1:2 every other round, 4:4 every fourth, from the song's start), first round only, or not the first (counted "
      .. "from where you press play), FILL or not FILL (a yellow corner, see FILL). The white step is the one playing." },
    { "k", "GATE", "How long a step's note lasts: 10 to 100 % of the step (half a step when you never set it), or tied over "
      .. "2 to 4 steps for long bass and pad notes. While GATE is lit the steps show it as a fill from the left; a tied note "
      .. "has a bar into the next steps. A ratchet's hits keep a gap between them." },
    { "k", "TIME", "Microtiming: one step a little earlier or later, up to half a step (Shift: fine, in 96ths of a step). "
      .. "A dark line in the step shows where it falls; while TIME is lit every step shows its line. For a laid-back snare "
      .. "on one beat only, where MIX's T moves the whole row." },
    { "i", "MIX", "The rows' end shows one of two sets, to keep the device narrow: unlit, shift / Flip / dice and "
      .. "Euclid; lit, each row's Level, Pitch (P), Gate (G), Timing (T), swing (SW) and humanize (HU)." },
    { "i", "P  G  T", "The whole row higher or lower (semitones, or tones of the key with KEY lit), its notes longer or shorter (0 to 200 % of "
      .. "each step's gate), and a bit later (+) or earlier (-), up to half a step: a laid-back snare, a pushed hat. They come on top "
      .. "of what you set per step. Real parameters, read at every step: put an LFO, Random or Steps on one and every step gets its own "
      .. "pitch, length or timing, and the boxes show it as it plays. In front of a Drum Machine, P plays other pads. > MIDI writes them as the boxes stand, without the modulation." },
    { "i", "PITCH", "Melodic steps: with PITCH lit the wheel on a step sets its pitch, in semitones from the row's note "
      .. "(Shift: an octave), shown in the step. A step with a pitch has a small mark at its top. Shift, Flip, copy and > MIDI take it along." },
    { "i", "KEY", "After MIX. Lit: a step's PITCH counts tones of the project's key (Bit Key) instead of semitones, so a "
      .. "melody stays in the key when the key changes. A step at 0 keeps the row's note (drums stay as they are)." },
    { "i", "GROOVE", "Beside KEY. Lit: the steps, their ratchets and their ends go along with the project's Groove (Inspector: one shuffle "
      .. "for the whole song), so the pattern swings with your notes; Swing here comes on top. Dimmed orange: on, but the project's Groove is off now. New ones start lit, those in older "
      .. "projects unlit. Notes that only pass through are left alone. REC and > MIDI take the groove into account. The accent of the Groove "
      .. "makes the steps on its beats louder, whatever their swing or microtiming." },
    { "i", "Arrow", "The row's direction, at the end of the unlit set: forward, backward, back and forth or random "
      .. "(right-click: back). Conditions still count the rounds." },
    { "i", "REC", "While it plays, the notes you play go into the steps of their row (the nearest step, with their "
      .. "velocity), over what is there. The track must be record armed with monitoring on; the > keys of the Drum "
      .. "Machine's pads record too. A note without a row gets one (up to 16). Right-click: on the grid, or with your timing." },
    { "i", "HU", "Humanize: each step a little early or late (up to 20 ms at 100 %) and louder or softer." },
    { "i", "Level", "The row's velocity, times this (drag up / down). A real parameter: route a modulator to it, automate it." },
    { "i", "SW", "The row's own swing: G follows the header's SWING; drag up for its own amount (a swung hat over a "
      .. "straight kick). Right-click: back to G." },
    { "i", "SWING", "Every second step later (0 to 75 %), for all rows that follow it (G). A real parameter: route a modulator to it, automate it." },
    { "i", "FILL", "Hold it down: the steps with the FILL condition play, those with not FILL rest. Shift-click keeps it "
      .. "on until you click again. The device's Fill parameter does the same, so a MIDI controller's button can be learned "
      .. "to it." },
    { "i", "A B C D", "Four patterns: each has its own steps (the rows' notes, rates and lengths are shared). Click one "
      .. "to switch; it changes on the next block, so you can switch while playing." },
    { "i", "Right-click A-D", "Copy the playing pattern to this one, or clear it." },
    { "i", "CHAIN", "Patterns one after the other, a round of the longest row each (up to 8: A A A B, A B C D ...). "
      .. "The playing pattern lights up as it goes; clicking a pattern by hand stops the chain." },
    { "i", "> MIDI", "The pattern as a MIDI item on the track, once round the longest row, at the time selection or "
      .. "the edit cursor. Chance is rolled once for the item. Bit Step Seq is switched off afterwards, so nothing plays twice." },
    { "i", "<  >  Flip  dice", "Shift the row a step, play it backwards, or roll a new random row." },
    { "i", "E  T", "The two boxes at the end of a row: Euclid hits (E) and turn (T); drag up / down. With hits above 0 the row plays that "
      .. "many hits spread over it as evenly as they go (3 over 8 = x..x..x.), at the velocity of the steps you drew "
      .. "there (else 100); turn rotates them. 0 hits = the steps you drew. Both are real parameters of the device: "
      .. "put a modulator on them (an LFO on hits makes the rhythm grow and shrink, a Random on turn makes it jump), "
      .. "automate or learn them. The grid shows what plays right now." },
    { "i", "+ ROW", "A row more: the next pad of the Drum Machine, or a note lower. Up to 16 rows." },
  } },
  { "Bit Note Echo", {
    { "p", "Bitwig's Note Echo: + > Bit Note Echo, before an instrument (or a Drum Machine). Every note you play comes back "
      .. "as echoes; the notes themselves pass on as they are. Every box is a real parameter: drag it, route a modulator to it, learn it." },
    { "i", "Time", "The note icon's boxes: the gap before the first echo, in steps of the grid (3 / 16 = three sixteenths). "
      .. "Drag the first box for the count, the second for the grid (1/4, 1/8, 1/16, 1/32). It follows the tempo." },
    { "i", "Velocity", "The echoes start at this share of the velocity you played." },
    { "i", "Echoes", "How many echoes, at most. The loop key makes them endless: on until the velocity runs out (64 at most)." },
    { "i", "Delay (arrows)", "Stretch: each gap longer (+) or shorter (-) than the one before, for echoes that slow down or speed up." },
    { "i", "Delay (dice)", "Random: each echo a little early or late, up to this share of the time." },
    { "i", "Length", "Each echo longer (+) or shorter (-) than the one before. An echo's length follows the note you played; "
      .. "while you still hold the note, echoes that already started end when you let go." },
    { "i", "Velocity (lower box)", "Added to every next echo: -15 makes them die away, a positive number swells." },
    { "i", "Pitch", "Semitones added to every next echo: 7 climbs in fifths, -12 falls by octaves." },
    { "i", "Min/Max", "Echoes whose pitch leaves this range stop there." },
    { "i", "Polyphony", "How many notes echo at once; a new one stops the oldest. The cells show the notes echoing now." },
    { "i", "Mono / Kill Now", "Mono: a new note stops the echoes before it. Kill Now: every echo stops at once." },
    { "i", "x  +", "The two keys right of the display: how the changes per echo build up. x: each echo is the one before "
      .. "times a factor (velocity -15 = x0.88 each time, so it dies away gradually). +: the same step each time. "
      .. "Velocity, delay stretch and length follow it; pitch always adds semitones." },
    { "p", "The black strip at the top shows the echoes of one note: across = time, height = velocity. It lights up while notes echo." },
  } },
  { "Bit Arpeggiator", {
    { "p", "Bitwig's Arpeggiator: + > Bit Arpeggiator, before an instrument. Hold a chord: its notes play one after the other. "
      .. "Every key and box is a real parameter, the steps too, so modulators can move them." },
    { "i", "Mode (the icon)", "Click: Up, Down, Up/Down, Down/Up, As played, Random, Chord (all at once) or Converge (outside in)." },
    { "i", "oct", "Over how many octaves the notes run (1 to 4)." },
    { "i", "R", "Retrigger: every new note starts the steps from the first. Off: the steps follow the song's grid." },
    { "i", "Note key", "Lit: the notes keep the velocity you played. Off: all at full velocity." },
    { "i", "Rate", "1/1 to 1/64; the three note keys after it: straight, dotted, triplet. The next key: shuffle (every second step later)." },
    { "i", "KEY", "Follow key: lit, a step's pitch counts tones of the project's key (Bit Key) instead of semitones: +2 is two "
      .. "tones of the scale up. A step at 0 keeps the note you hold." },
    { "i", "GROOVE", "Follow groove: lit, the notes go along with the project's Groove (Inspector: one shuffle for the whole song), also "
      .. "when this track has Groove off. With Groove on for the track keep it lit: the held notes come later then, and an arpeggiator on the straight grid misses short ones. The shuffle key here comes on top. The Groove's accent makes the steps on its beats louder. Dimmed orange: on, but the project's Groove is off now. New ones start lit, those in older projects unlit." },
    { "i", "steps", "How long the row is, 1 to 16 steps; the steps after it are dim." },
    { "k", "The keyboard lane", "Each step's pitch offset: drag up / down (along for more), double-click = 0. ±24 semitones." },
    { "k", "Step Skip", "Click a cross: that step rests (red). Drag along for more. With routing on, a click puts the modulator on that step's cross; right-click has its modulation." },
    { "k", "Velocity / Gate Len.", "Draw the bars: each step's velocity and length. The value under the name scales them all "
      .. "(Gate over 100 %: the notes overlap, legato)." },
    { "p", "While it plays, the step playing is lighter. The arpeggiator runs on the song's beat while playing and on its own clock "
      .. "when stopped, so you can play it live too." },
  } },
  { "Bit Multi-note", {
    { "p", "Bitwig's Multi-note: + > Bit Multi-note, before an instrument. Every note you play becomes up to eight notes, one per "
      .. "unit: a whole chord from one key. Every box is a real parameter: drag it, route a modulator to it, learn it." },
    { "i", "Unit (1-8)", "Click a number to switch that unit on or off. The units lit play; they light up brighter while you hold notes." },
    { "i", "Pitch", "Each unit's distance from the note you play, in semitones (-48 to +48). The note itself sounds only if a unit "
      .. "is on at +0 (unit 1 is, at first). Two units on the same pitch sound it once." },
    { "i", "Velocity", "Added to the velocity you played, per unit (-127 to +127)." },
    { "i", "Chance", "How often a unit plays: at 50 % about every second note. Decided when you press the key." },
    { "i", "Learn Chord", "Click it, then play a chord: when you let go its notes become the units, counted from its lowest note "
      .. "(D F A gives 0, +3, +7), and the other units go off. While it learns, what you play passes as it is. Click again to cancel." },
    { "i", "LIVE", "Lit: switching a unit or changing its pitch also changes the notes you are holding (and a modulator on Pitch "
      .. "moves them while they sound). Off: only the next notes take a change." },
    { "i", "KEY", "Follow key: lit, a unit's pitch counts tones of the project's key (Bit Key) instead of semitones: +2 is two tones "
      .. "of the scale up, so the chord stays in the key. Learn Chord switches it off (it learns semitones)." },
    { "i", "Spread", "Every note's velocity changes at random by up to this much." },
    { "p", "The keyboard at the bottom shows what the last note you played (C4 at first) becomes: blue the note played, orange "
      .. "the notes sent." },
  } },
  { "Bit Strum", {
    { "p", "Bitwig's Strum: + > Bit Strum, before an instrument. Play a chord and its notes come one after the other, like a "
      .. "strum on a guitar. Every box is a real parameter: drag it, route a modulator to it, learn it." },
    { "i", "Speed", "Sec: the rate is the time between two notes in milliseconds. Tempo: the rate is a note length (1/4 to 1/128) "
      .. "at the project's tempo. The box after it is Time: 0.25x to 4x on that rate, so you can set any speed in between "
      .. "(1/16 at 1.50x, say) and modulate it. Smaller is faster." },
    { "i", "Stride", "How many notes start together: 2 strums in pairs." },
    { "i", "Grace", "The notes that start within this time of the first count as one chord (your fingers never hit the keys at "
      .. "exactly the same time). The strum starts when it is over, so it adds that much delay." },
    { "i", "Steps", "A pattern of 1 to 8 strums; every new chord takes the next one. Click a step to switch it between Up (the "
      .. "lowest note first), Down (the highest first) and Rest: Steps 2 with Up and Down strums up and down like a guitar. "
      .. "Without Loop a Rest step is passed over, so every chord still sounds. The step used last has an orange edge." },
    { "i", "Loop", "Not in Bitwig's Strum. While you hold a chord it strums again and again, one step every Loop rate (1/2 to "
      .. "1/16, triplets too), and the steps make a strumming pattern: Down, Rest, Down, Up... A Rest strikes nothing, so the "
      .. "chord rings on. While the project plays the strums fall on its beat and the steps follow the bar (the first strum "
      .. "comes at once); stopped, they count from your first strum. Change the chord and the next strum plays the new one; "
      .. "let go (or stop the project) and it stops." },
    { "p", "A note you let go before its turn still plays, briefly (with Loop it does not). Note-offs of the notes sounding "
      .. "pass as you let go." },
  } },
  { "Bit Note Latch", {
    { "p", "Bitwig's Note Latch: + > Bit Note Latch, before an instrument (or before Strum or the Arpeggiator, so they keep "
      .. "playing hands-free). The notes you play ring on after you let go. Every box is a real parameter: drag it, route a "
      .. "modulator to it, learn it." },
    { "i", "Mode", "Simple: a chord rings on until you play a new one (a key pressed while others are still down joins the "
      .. "chord). Toggle: a press starts a note and the next press of that key ends it, so you build a chord a key at a time. "
      .. "Velocity: a press at or over the threshold latches the note; a softer press ends a latched note, or plays as usual "
      .. "on a key that is not latched." },
    { "i", "Threshold", "Velocity mode only: how hard a press must be to latch (1 to 127)." },
    { "i", "MONO", "Lit: one note at a time; a new note ends the one latched." },
    { "i", "STOP", "Lit: stopping the project ends the notes latched (so notes from items never hang). Off: they ring on." },
    { "i", "Latch", "Not in Bitwig's Note Latch. Switch it off and notes play as you play them (the latched ones end); on again "
      .. "and they latch. Route a modulator or a button to it to latch only part of the time." },
    { "i", "Release", "Ends all the notes latched now." },
    { "p", "The keyboard at the bottom lights the notes ringing latched. MIDI all-notes-off ends them too." },
  } },
  { "Bit Note Length", {
    { "p", "Bitwig's Note Length: + > Bit Note Length, before an instrument (or after Note Latch, Strum or the Arpeggiator). "
      .. "Every note gets the same length, however long you hold the key. Every box is a real parameter: drag it, route a "
      .. "modulator to it, learn it." },
    { "i", "Length", "Sec: the length in milliseconds (1 to 5000). Tempo: a note value at the project's tempo, 1/1 to 1/64, "
      .. "dotted (.) and triplets (T) too. The box after it is Time: 0.25x to 4x on that length, for anything in between." },
    { "i", "Velocity", "Played: as you play it. Fixed: every note gets the velocity in the box after it." },
    { "i", "Trigger", "Press: the note starts when you press the key. Release: it starts when you let go, at the velocity "
      .. "you pressed with." },
    { "p", "A key struck again while its note still sounds starts anew. The bar at the bottom shows a bar of quarter notes "
      .. "played through it at the project's tempo, with the length in milliseconds." },
  } },
  { "Bit Note Velocity", {
    { "p", "+ > Bit Note Velocity, before an instrument: changes how hard your notes sound. Every box is a real parameter: drag it, "
      .. "route a modulator to it, learn it." },
    { "i", "Curve", "Above 0 soft playing comes out louder, below 0 softer. The graph shows what you play across and what is sent upwards; "
      .. "the last note is a dot." },
    { "i", "High / Low", "What your hardest and your softest playing become. Low above High turns it round: soft is loud." },
    { "i", "Random", "Every note up to this much louder or softer, for a livelier part." },
    { "i", "Fixed", "Every note gets the velocity in the box after it (Random still works on it)." },
  } },
  { "Bit Note Transpose", {
    { "p", "Bitwig's Note Transpose and Diatonic Transposer in one: + > Bit Note Transpose, before an instrument." },
    { "i", "Octaves / Steps", "Up to 5 octaves and 24 steps up or down: the - and + keys, or drag the box. A modulator can move them; a note "
      .. "that sounds keeps its pitch until it ends." },
    { "i", "KEY", "Lit: the steps are tones of the project's key (Bit Key), so what you play in the key stays in the key. Two tones up "
      .. "in C major turns C into E and D into F. Off: semitones." },
    { "p", "The keyboard shows the last note you played in blue and what it became in orange. Notes outside MIDI's range are silent." },
  } },
  { "Bit Note Harmonizer", {
    { "p", "Bitwig's Harmonize: + > Bit Note Harmonizer, before an instrument. What you play goes to the tones of a chord, so a line "
      .. "fits whatever the harmony does." },
    { "i", "Chord: Fixed", "The chord you set in the two boxes: its root and its kind. A click on the keyboard sets the root. Both can be "
      .. "modulated or automated: the Steps modulator on the root makes a progression." },
    { "i", "Chord: Track", "The chord of another track. Pick that track; the panel makes a MIDI send from it, on a MIDI bus of its own, so "
      .. "instruments here do not play the chords themselves. What counts is its MIDI items and what you play on it, before its "
      .. "devices. Do not mute it: turn its volume down if you only want its chords." },
    { "i", "Others", "Notes that are not in the chord go to the nearest tone, up or down to the next one, or are left out (Remove)." },
    { "i", "ROOT", "The line moves along with the chord first. Play it as if the chord were the root of Bit Key (C when the key is off): "
      .. "over F it starts on F. Good for a bass line or an arpeggio." },
    { "i", "HOLD", "Keeps the last chord when the chord track is silent. Off: without a chord your notes pass as they are." },
    { "i", "RETUNE", "Held notes are struck again when the chord changes, in the new chord. Off: they keep their pitch until they end." },
    { "p", "On the keyboard yellow is the chord (its root the brightest), blue the last note you played and orange what it became. Below it the "
      .. "chord's name. Moved or copied the device to another track? Pick the chord track again there." },
  } },
  { "Bit Note Quantize", {
    { "p", "Bitwig's Quantize: + > Bit Note Quantize, before an instrument. It puts what you play live on the grid while you play. "
      .. "A note that comes before a line waits for it. Nothing can sound before you play it, so a late note cannot go back: that is what Forgiveness is for. "
      .. "It works while the project plays; standing still, notes pass at once." },
    { "i", "Grid", "The usual steps as keys; the box after them has them all, 1/1 to 1/64, dotted (.) and triplets (T)." },
    { "i", "Amount", "How far a note goes to the next line: 100 % is on it, 50 % half the way, so some of your own timing stays." },
    { "i", "Forgiveness", "The part after each line in which a note still plays at once. A later one waits for the next line. At 0 % every "
      .. "note that is not on a line waits, also one that is only just late. Try it behind the Arpeggiator too: with a coarse grid it makes new rhythms." },
    { "i", "Ends", "Length: a note that waits also ends later. As played: it ends when you let go. Grid: it ends on a line too." },
    { "i", "GROOVE", "Lit: the grid swings along with the project's Groove, so swung notes are not made straight." },
    { "p", "The picture is one step of the grid: in the blue part a note plays at once. The blue ring is where your last note came, the orange dot "
      .. "where it plays. Two presses of one key for the same line become one note. Recording takes what you play, not what comes out of it." },
  } },
  { "Bit Ricochet", {
    { "p", "Bitwig's Ricochet: + > Bit Ricochet, before an instrument. Every note you play becomes a ball that flies from the middle of a room. "
      .. "Each time it hits a wall or another ball, its note sounds again, as loud as the ball is still fast. Hold the key and it bounces on; "
      .. "the sustain pedal holds it too. Every box is a real parameter: drag it, route a modulator to it, learn it." },
    { "i", "Launch", "Which way a new ball goes. Random: any way. Bar: the way follows where you are in the bar (the start of the bar is "
      .. "straight up), so a part played again bounces the same way. Manual: the way of Angle; with Manual, a click in the room sets it." },
    { "i", "Sides", "3 to 8 walls; values in between make a crooked room. Turn turns the room, Spin keeps turning it, in turns per bar." },
    { "i", "Speed", "How fast a ball flies at velocity 127; softer notes go slower. Radius: the size of the balls (big balls meet each other more)." },
    { "i", "Damping", "How much speed a ball loses at every hit. Once a hit would be too soft to hear, the ball is gone." },
    { "i", "Length", "How long every hit sounds (shorter if the same ball hits again)." },
    { "i", "FIRST NOTE", "Lit: the note you play sounds too, then the hits. Off: only the hits (nice on a second layer)." },
    { "i", "BOUNCE ON", "Lit: a ball bounces on after you let go, until it dies out (stopping the project ends it). Off: it goes when you let go." },
    { "p", "Up to 12 balls at a time; a thirteenth note takes the place of the oldest. Bitwig also moves the pan and timbre of each note "
      .. "with its ball; REAPER has no such expression per note outside MPE, so that part is left out." },
  } },
  { "Bit Note Filter", {
    { "p", "Bitwig's Note Filter, with the key added: + > Bit Note Filter, before an instrument. Only the notes inside its ranges pass. In an "
      .. "Instrument Layer, one per layer makes a keyboard split or velocity layers." },
    { "i", "Keys / Velocity", "The lowest and highest key and velocity. Drag the boxes, or drag an end of the range on the blue bar (velocity) "
      .. "and on the keyboard (keys)." },
    { "i", "Inside / Outside", "Which notes pass: those inside both ranges, or all the others." },
    { "i", "KEY", "Lit: of those, only the notes in the project's key (Bit Key) pass." },
    { "p", "The last note lights orange on the keyboard when it passed and red when it was stopped. A note that passed always gets its end." },
  } },
  { "Bit Filter", {
    { "p", "A filter as a device of its own: + > Bit Filter, anywhere in the row or in a container. It is the Sampler's filter, with two more models; right after a "
      .. "Sampler it stays a device beside the Sampler's own. Every knob is a real parameter: drag it, route a modulator to it, learn it." },
    { "i", "Low, High, Band", "Low pass keeps what lies under the cutoff, High pass what lies above it, Band pass only what lies around it. "
      .. "12 or 24 dB: how steep it is (with 24 the resonance is stronger too)." },
    { "i", "Clean, Ladder, MS-20", "The model. Clean is the Sampler's filter: no distortion. Ladder is a Moog-style transistor ladder: warm, with less bass as the "
      .. "resonance goes up. MS-20 is Korg's filter with the diodes in its feedback: rough, with a loud resonance; it has one slope (low pass 12 dB, high pass 6 dB, "
      .. "as the real one). Both follow the equations of the circuits and take more CPU than Clean. From about 91 % Res they sing by themselves, also without any sound coming in: "
      .. "turn Res down to make them quiet." },
    { "i", "Drive", "For Ladder and MS-20: how hard the sound goes into the circuit. It comes out as much softer again, so you hear the colour and not the level; "
      .. "the resonance, which the circuit makes itself, gets softer beside it. The curve shows the filter for a soft sound." },
    { "i", "Left and Right", "The cutoff of one side, up to 5 octaves higher or lower than Cutoff: a mono sound gets wide. Put a stereo LFO on one of them (its Stereo knob "
      .. "over 0): the other side gets the LFO's other output, and one drag sets both. In the graph blue is left and yellow is right." },
    { "i", "The curve", "Drag in it: left / right the cutoff, up / down the resonance (Shift: fine). Double-click: default. Right-click: modulate the cutoff. "
      .. "White is where the knobs stand, blue where it is now when something moves it." },
    { "i", "SPEC", "The grey spectrum behind the curve: what comes out of the filter. It is only measured while you look at it. TILT is how much it leans (0, 3 or 4.5 dB per octave, one choice for every spectrum): 4.5 shows a mix about level, 0 is what is measured." },
    { "i", "Env, Attack, Decay", "Each note opens the filter (Env to the right) or closes it (to the left), as many octaves as you set, and lets it fall back." },
    { "i", "LOOP", "After the decay the envelope starts again, also without notes, so it works on an audio track too: once around takes Attack + Decay. A note, or the start of the song, starts it anew." },
    { "i", "Key and Vel", "Higher notes or harder notes: a higher cutoff. Key at 100 % follows the keys exactly, from C4." },
    { "i", "No notes?", "Env, Key and Vel follow the notes that reach this place in the row. On an audio track there are none, and some instruments "
      .. "keep the notes to themselves: use a modulator on the cutoff there, such as the Envelope Follower or the LFO." },
  } },
  { "Bit Compressor", {
    { "p", "After Bitwig's Compressor+: + > Bit Compressor. Every knob is a real parameter: drag it, route a modulator to it, learn it." },
    { "i", "Input", "The level going in (the left pane), with its meter; the blue marks are the threshold." },
    { "i", "Graph", "In across, out up (-60 to 0 dB). The white line is what the compressor does (white up to where the "
      .. "signal is now), the blue line the threshold. While it plays the last seconds scroll behind it: the output in "
      .. "light grey, the input in dark grey, the gain reduction as a band of colours from the top." },
    { "i", "Threshold / Ratio", "Above the threshold the level is turned down by the ratio (4:1: 4 dB more in gives 1 dB more out; "
      .. "shown as Bitwig does, 1:2 in the middle, 1:oo at the far right: a limiter)." },
    { "i", "Attack / Release", "How fast it clamps down (0 to 593 ms) and lets go (0 to 2.2 s), as Bitwig's." },
    { "i", "Vanilla", "The character (arrows, or click the name for the list): Vanilla (the knobs as set), Smooth (slow "
      .. "and averaged, the least distortion), Over (quick, for heavy compression), Glue (slow attack, quick release: the "
      .. "transients stay), Resist (longer, the bass does not make it pump) or Smash (very quick and harder)." },
    { "i", "Auto Timing", "The release follows the music: fast after short hits, slow on long notes." },
    { "i", "OS (top right)", "Oversampling: off, 2x, 4x or 8x. The compressor, its colors and the limit (L) run at a higher rate: "
      .. "less aliasing, most with fast times and the Transistor and Saturate colors. Costs CPU (8x the most) and delays 63 to "
      .. "71 samples, which REAPER compensates." },
    { "i", "Mix", "How much of the compressed sound: below 100 % it is parallel compression." },
    { "i", "Knee / Relax", "Knee (0-100 %): the compression comes in gradually round the threshold (100 % is about 45 dB "
      .. "wide). Relax works over the threshold only: a second corner past which the reduction stops growing, so the "
      .. "loudest parts keep their punch. Turning it up moves that corner down to the threshold; at 100 % nothing is "
      .. "compressed. The curve shows it." },
    { "i", "Standard", "Standard turns loud parts down; Upward brings quiet parts up instead." },
    { "i", "Device Input", "What it listens to: the device's own input, or channels 3/4 of the track (sidechain). For "
      .. "ducking, send the kick's track to channels 3/4 of this track." },
    { "i", "Sidechain FX", "A high-pass in front of what it listens to, so the bass does not make it pump. Right-click: its frequency." },
    { "i", "Make-up", "The level going out (the right pane). L is a limiter at the end, so nothing goes over 0 dB; A (top "
      .. "left) puts back the level the compression takes off by itself. The blue bar on the left is the gain reduction, "
      .. "the blue number its peak over the last 2 s." },
    { "i", "Color (the round key)", "How the compressed sound is coloured: Clear (not), Prism (a blend of two-band and "
      .. "full-band compression), Transistor (a low bump and softer highs as it compresses) or Saturate (tape-like warmth, "
      .. "a mid bump as it compresses)." },
  } },
  { "Bit Delay", {
    { "p", "After Bitwig's Delay+: + > Bit Delay. Echoes of what goes in, each one through the filters, Blur and Detune again." },
    { "i", "Mono, Stereo, Ping L, Ping R", "Mono: both sides as one, Pan places the echoes. Stereo: left and right each their own, Cross lets them run into each other. "
      .. "Ping L and Ping R: the echoes jump from side to side, the first one left or right. Width makes them narrower." },
    { "i", "BEAT / TIME", "BEAT: the time in sixteenths of the song (1 to 16); = / T / D is straight, triplet or dotted, and Offset goes anywhere in between. "
      .. "TIME: in milliseconds." },
    { "i", "Glide, PITCH / FADE", "What you hear when the time changes. PITCH: it slides there and the pitch bends along, as on a tape echo. FADE: the old time fades into "
      .. "the new one. Glide is how long that takes." },
    { "i", "Feedback", "How much of each echo goes round again: 100 % stays, above that it grows until Level stops it." },
    { "i", "Level, SOFT / HARD / COMP", "The highest level of what goes round. SOFT saturates, HARD clips, COMP turns it down as a compressor does." },
    { "i", "Lo cut, Hi cut", "Take off the lows and the highs, at every echo again: each one is thinner and darker than the one before." },
    { "i", "Detune, Rate, STEREO", "The pitch wavers, at Rate. STEREO: left and right go opposite ways, which makes it wide." },
    { "i", "Blur", "Spreads every echo out in time. Soft and Wide: a little, Wide also moves and fills the stereo field. Still and Space: a lot, with some feedback it "
      .. "becomes a reverb. Rev: every echo plays backwards (with BEAT the stretches start on the beat while the song plays)." },
    { "i", "Ducking", "The echoes get softer while you play and come back when you stop: the sound stays clear." },
    { "i", "FOREVER", "What is in the delay now goes round and round and nothing new comes in. It is not saved with the project: after loading the delay is empty." },
    { "i", "CLEAR", "Empties the delay at once." },
    { "i", "The graph", "The echoes over time, left up and right down. Drag in it: left / right the time, up / down the feedback (Shift: fine). On the right the "
      .. "level of the echoes; blue from the top is the ducking." },
  } },
  { "Look: Bit, Hardware or Console", {
    { "p", "The look is how the knobs, keys, frames, meters and faders are drawn. Bit is the flat look. Hardware has metal knobs with a ring of lamps, raised keys with a lamp, meters of separate lights and green screens that glow (not with a light theme). Everything stays in the same place and works the same." },
    { "p", "Console is a mixing desk. The cap of a knob tells what it does: red = level (gain, threshold, output), blue = tone (frequency, ratio, pitch), green = time (attack, release, rate), yellow = mix, feedback and amount, grey = everything else. It goes by the knob's name. The track's strip and its fader take the colour of the track; without one the fader is red." },
    { "p", "Choose it in the \"...\" menu of this panel, or in Settings under Window: Look of Devices. The colours are a choice of their own: a look also follows your theme when you have set that, or takes the colours that go with it (Look, next to Any theme). The Studio Pro layout has its own look and does not use this one." },
  } },
  { "Large view", {
    { "p", "Devices with a picture have a key with two arrows in their strip (in the Studio look: above the device): the Sampler, Bit EQ, Compressor, Filter, Delay, Grains and Analyzer, and the Bit panels of ReaEQ, ReaComp and the other Rea plug-ins, FabFilter, Valhalla, Kilohearts, TDR Nova and OTT. It opens the device large, over the arrange or in a window of its own. The row stays as it is and both work at the same time. Right-click the device > Large view does the same. Panels of knobs alone, and the synths, do not have it." },
    { "h", "Which device" },
    { "p", "The window follows the device you choose in the row. PIN keeps it on this one, also while you work on other tracks: the analyzer of the master, for instance." },
    { "h", "Where" },
    { "p", "OVER ARRANGE lays it on REAPER's arrange and follows its size (it needs the js_ReaScriptAPI extension). Switch it off for a window you can move, size and dock. CLOSE or Esc closes it. When you open TK Grid over the arrange, the large view makes room for it." },
  } },
  { "Bit Analyzer", {
    { "p", "+ > Bit Analyzer. Shows the sound at its place in the chain; the sound passes through unchanged. It only measures while you see it." },
    { "i", "Spectrum", "Stereo: the louder of left and right. L/R: both apart. M/S: what left and right share (orange) and what differs (blue). Fast and Med follow the peaks, Slow is the average of about two seconds. HOLD keeps the highest; click in the spectrum to start again." },
    { "i", "TILT", "How much the picture leans, for every spectrum in Bit Devices. The dB lines are right at 1 kHz; under the mouse you read the real level, without the lean. A full scale tone is 0 dB." },
    { "i", "Phase per band", "The strip under the spectrum: how well left and right go together there. +1 (green): the same. Around 0 (orange): wide. Below 0 (red): it gets much softer, or vanishes, in mono. In the lowest bands it moves more by itself: Slow is the most exact." },
    { "i", "Under the mouse", "Frequency, note, level, phase, and how much that band loses in mono. Two sides with nothing in common lose 3 dB." },
    { "i", "Phase", "The same for the whole sound." },
    { "i", "Stereo picture", "The key with the diamond: wide or narrow. A line standing up is mono, a round cloud is wide, lying flat is out of phase. Under it: which side is louder." },
  } },
  { "Bit Grains", {
    { "p", "+ > Bit Grains. A granular effect: it keeps the last 10 seconds of what comes in and plays small pieces of it, the grains, many at a time. From a little "
      .. "shimmer to clouds, stutters and frozen pads." },
    { "i", "The picture", "The last 8 seconds of what came in, as on a tape: now on the right, longer ago to the left. The grains are taken at random from the coloured band. "
      .. "Drag its right edge for where they start, its left edge for how far back they may come from, or the band itself to move it (Shift: fine). "
      .. "In the knobs: Position is the right edge, Spray how wide the band is. The dots are the grains playing (high: left, low: right)." },
    { "i", "FREE / BEAT", "FREE: Density says how many grains start every second. BEAT: one grain on every 1/1 to 1/64 of the song, for stutters." },
    { "i", "Size", "How long a grain is, 5 ms to 1 s. Short: rough and buzzing. Long: smooth, with many at a time." },
    { "i", "Jitter", "How much the grains start early or late. At 0 % they are regular, which short grains turn into a tone." },
    { "i", "Position, Spray", "How far back the grains come from, and how much further back each one may be. A little Spray already makes it wide and soft." },
    { "i", "Pitch, Random, Pitch steps", "Pitch moves all grains. Random gives each grain its own pitch, in the steps chosen: Free, Semi, Oct, 5th or Key (the project's key, "
      .. "counted from its root). Oct does something from 6 semitones on." },
    { "i", "Reverse", "How many of the grains play backwards." },
    { "i", "Round, Flat, Pluck, Swell", "How a grain starts and ends: softly, hard, hard and dying away, or growing." },
    { "i", "Spread, Level", "Each grain its own place between left and right, and its own level." },
    { "i", "Feedback", "The grains go in again and make new grains: with a Pitch of +12 everything keeps climbing." },
    { "i", "FREEZE", "Keeps the sound of that moment: nothing new comes in and Position goes through it. Put an LFO on Position. It is not saved with the project." },
    { "i", "CLEAR", "Empties it at once." },
    { "i", "CPU", "At most 64 grains play at a time. Long grains at a high Density are the heaviest." },
  } },
  { "Bit Limiter", {
    { "p", "After Bitwig's Peak Limiter: + > Bit Limiter. A brickwall: nothing goes over the Ceiling. It looks 1.5 ms "
      .. "ahead, so it is fully down when a peak arrives (REAPER knows about the delay and keeps everything in time)." },
    { "i", "Input", "How hard you drive into it (-36 to +36 dB): more input, more loudness and more limiting. The blue marks on the input "
      .. "meter show where limiting starts." },
    { "i", "Release", "How fast it lets go again (10 ms to 10 s): short is louder but can distort low notes, long is cleaner." },
    { "i", "Ceiling", "The highest level that comes out (0 to -36 dB)." },
    { "i", "Meters", "Left the input (green to red, a line where its peak was), right the gain reduction (blue, from "
      .. "the top, with its scale); the blue number is the gain reduction's peak. While it plays, the last seconds scroll "
      .. "between them: the gain reduction in light blue from the top, the levels in grey from the bottom." },
  } },
  { "Poly Grid, FX Grid", {
    { "p", "+ > Poly Grid (a synth) or + > FX Grid (an effect). It is put at that place on the track, and the TK Grid window opens on it, where you build it from modules and cables." },
    { "i", "In the panel", "The name, the main knobs, a small drawing of the patch and the knobs of the module you click. Changing modules and cables is done in the Grid's own window." },
    { "i", "The window", "Also in the \"...\" menu of this panel: TK Grid. Choose it again to close the window." },
    { "i", "Containers", "A Grid goes on the track itself. Inside a layer, chain or pad it is not in the list, as its window only knows the devices of the track." },
  } },
  { "Modulators", {
    { "p", "As in Bitwig, modulators belong to a device: the arrow icon in its strip shows its modulators pane "
      .. "(the track strip's arrow: the track's own). Each one is a small effect (TK Bit ...) that REAPER links to the "
      .. "parameters it moves." },
    { "i", "+", "A click opens the browser for modulators: Modulators (ours, by group: LFO, Envelope, Interface, "
      .. "Modifier, Note, Sequence, Audio, and your presets), Plug-ins (any plug-in as a modulator) and Recent, with search, "
      .. "filters, collections and Most used as in the device browser. Its Folder filter is a tree: Modulators (per group) "
      .. "and Presets, a folder per modulator kind (plug-in presets under Plug-ins). The new one is selected. Right-click the + for the "
      .. "quick menu. The pane grows a column when it is full." },
    { "i", "Tile", "Shows its curve or value. Click it: it is selected and its editor unfolds at the right (another's "
      .. "folds away). Right-click: its menu. Math, Select-4 and Mix have everything on the tile: a click selects it, a "
      .. "drag changes a value (its value shows while you drag)." },
    { "i", "Presets", "Right-click a tile > Save as preset...: the modulator as set (its kind and all its settings) under "
      .. "a name. Saved presets show at the bottom of the modulators' + menu, in a submenu per kind; click one to add it, right-click it to "
      .. "rename or delete it. Its routes are not saved (they belong to a project). A plug-in as modulator is saved with "
      .. "its whole state and its outputs. In the modulator browser, right-click a preset > Rename... (its "
      .. "collections and Recent place go with it) or Delete.... A modulator added from a preset carries the preset's "
      .. "name. With presets of its kind, its editor shows < > beside the name: the previous / next preset, and a "
      .. "click on the name lists them. The modulator stays, so its routes stay too." },
    { "i", "Plug-in as modulator", "Any plug-in can be a modulator: an LFO or generator of another maker, or a JSFX of "
      .. "your own. Modulators' + > Plug-in as modulator... picks one; or right-click a plug-in in the row > Use as "
      .. "modulator. Tick which of its parameters move (Add the last touched: move a knob in its window first): each "
      .. "becomes an output with its own routing arrow. Its Wet goes to 0, so it changes no sound. Click its name for its "
      .. "remote control pages and its window key; right-click: its outputs, or back to an ordinary plug-in." },
    { "h", "Routing" },
    { "k", "Click the arrow", "Routing is on for one parameter (the arrow's field flashes, the header says so): it goes off by "
      .. "itself when you let go of the mouse. A click without a drag assigns it with amount 0: click the arrow again and drag the same "
      .. "parameter for the amount, or set it in the modulator's list of routes." },
    { "k", "Ctrl+click or right-click the arrow", "Routing stays on, for as many parameters as you like, until Esc or a click on the arrow." },
    { "k", "Click a parameter", "A knob, a row in the list, a layer's volume, a container's Mix, a knob of another "
      .. "modulator: it gets this modulator." },
    { "k", "Drag after the click", "The amount, up or down (also below zero). A modulated parameter turns blue "
      .. "and shows its range." },
    { "k", "Click an on/off key", "A device's on/off keys can be modulated too (Multi-note's units, Retrigger, Mute, Limit, Filter on ...): "
      .. "on while the modulator is over 50 %, off below it. It gets a blue edge; right-click it to remove the modulator." },
    { "k", "Right-click a parameter", "Modulate with a new: every modulator, a plug-in or a preset, made and put on that parameter at once." },
    { "k", "Esc", "Routing off." },
    { "i", "Other tracks", "Keep routing on, select another track and click a parameter there: the modulation "
      .. "goes across (through a hidden Global effect on both tracks)." },
    { "i", "Loops", "A route that would go round in a loop through other modulators is refused (a note in the header)." },
    { "i", "Speed", "A modulator moves its targets once per audio block: every 2.7 ms at a buffer of 128 samples, every "
      .. "10.7 ms at 512 (at 48 kHz). Does a fast LFO or a short attack sound rough or stepped? Set a smaller buffer (64 or 128)." },
    { "h", "The list of routes" },
    { "p", "An option: right-click a tile > Show the number of routes on the tiles. The round key with the number "
      .. "opens the list of everything the modulator moves, on this track and on others (with the track's name)." },
    { "i", "Knob", "The target's base value: drag it. Dim blue: the range the modulator sweeps; the text gives where it "
      .. "starts and ends." },
    { "i", "Amount", "Drag it (Shift: fine), double-click to type." },
    { "i", "Name", "Click: select that device, or go to that track." },
    { "i", "inv", "Invert the route: what went up goes down." },
    { "i", "uni / bi", "The source's polarity, as in Bitwig: up from the base, or around it. It switches the modulator "
      .. "(a macro of Macro-4 / Macro-8, an output of a plug-in) with all of its routes." },
    { "i", "on / off", "Bypass the route; it keeps its amount." },
    { "i", "curve", "Its remap: a curve between the modulator and the parameter. Drag the points and the lines, "
      .. "double-click for a point more or less, or take a shape (Linear, Exp, Log, S, Triangle, Steps, Invert). The "
      .. "dot shows where the modulator is. Remove remap makes it straight again. It adds a small hidden FX (TK Bit "
      .. "Remap) after the modulator. Curves...: your saved curves (with at most 8 points; the ones saved in Segments "
      .. "too) and Save, Rename, Delete." },
    { "i", "x", "Remove the route." },
    { "h", "The kinds" },
    { "i", "Notes after the note effects", "A modulator that listens to notes (MIDI, ADSR, Keytrack+, Segments; LFO, Random and Sample and Hold "
      .. "on a note) stands right before the instrument. So it hears the notes as the instrument gets them: after Note Velocity, the Arpeggiator, "
      .. "Bit Step Seq and the other note effects. The note key with FX, at the top left of its editor, is lit then. Click it: it hears the track's own "
      .. "notes, before the note effects. A modulator from an older project stays as it was until you click the key." },
    { "i", "LFO", "Shape (also a reverse saw and a reverse square), phase, curve, amount, bipolar, and the rate with the same clock as Random and Steps. Tilt moves the middle of the wave "
      .. "(a triangle to a saw, the width of a square). Trigger: Free (it runs on; in note values locked to the song), Note (from the start on every "
      .. "note) or Sync (from the start when the song starts). Delay: how long it waits after the note or the start; Fade-in: how long it takes to "
      .. "get to its full amount. Offset moves the whole wave up or down (a floor that is not 0). For the notes it stands before the instrument; the panel moves it there when needed." },
    { "i", "Stereo (LFO)", "A second output, R: the same wave, 0 to 180 degrees ahead (180: the opposite). The LFO's tile then shows both waves and has two routing "
      .. "arrows, L and R. A parameter in REAPER has one value for both sides, so you need one parameter per side: Left and Right of a Bit Filter (one drag sets both), or "
      .. "a Stereo Split with a plug-in in each half. Made for a mono sound that should move in stereo." },
    { "i", "Wavetable LFO", "An LFO that plays a wavetable: a row of waves, and Position goes from the first to the last one. Drag up / down in the picture for "
      .. "Position, or let another modulator move it. Blend: glide from wave to wave; off: one at a time. Rate, clock, Trigger, Delay, Fade-in, Swing and Stereo are the LFO's." },
    { "i", "Wavetables", "< > take the previous / next one, a click on the name opens the list: the built-in ones, the folders you add, a search field and a picture of the one "
      .. "under the mouse. It reads .wt (Bitwig, Surge) and .wav (Serum and others). The table is saved in your project, as up to 64 waves of 256 points: the project plays "
      .. "without the file. Right-click a folder of yours to take it off the list. Files in Data/TK Theme Bit/Wavetables are listed too." },
    { "i", "Swing (LFO, Steps)", "Every second cycle or step later (or earlier), on the scale of the swing of REAPER's grid: -100 to +100 %. "
      .. "With a note value as timebase. Right-click: take the swing of REAPER's grid." },
    { "i", "Steps", "Up to 16 steps to draw. The rate with its clock: Hz, kHz, Bar, or a note value, also dotted and triplet. "
      .. "Put a modulator on Rate for a speed that glides, or on the timebase box for one that doubles and halves and "
      .. "stays on the grid." },
    { "i", "Random", "Bitwig's: the rate (its value, the knob and the clock), Smooth (from steps to a glide), FB "
      .. "(Feedback: values of 16 steps ago come back; all the way, the 16 steps repeat), Amount and \u{00B1}, Trigger "
      .. "(Free, Gate: a new value on each note, Sync: from the start when the song starts). Type, at the bottom right, "
      .. "is Vital's: Sample & Hold, Perlin (smooth noise), Sine (a half sine from value to value) or Lorenz (a chaotic "
      .. "swirl)." },
    { "i", "Sample and Hold", "Bitwig's: takes its Input at each step and holds it (route another modulator to Input); "
      .. "Smoothing glides there; the rate with its clock; Restart Mode Free, Gate or Sync." },
    { "i", "Clock", "LFO, Steps, Random and Sample and Hold, as Bitwig's: Hz, kHz, Bar, notes (also dotted and triplet), the pitch of "
      .. "the current note, or Hold. In Hz the knob is the rate; in note values it scales it (2.00: twice as fast)." },
    { "i", "Math", "On the tile: A and B (route modulators to them) as one: MUL, ADD, SUB, MIN, MAX, or QUA (A in "
      .. "steps of B)." },
    { "i", "Select-4", "On the tile: one Position fader over four outputs, each with its arrow. The selection goes up "
      .. "with the fader: 0 % the bottom output ... 300 % the top one; in between two share it." },
    { "i", "Mix", "On the tile: from A (red) to B (blue) by Mix, the fader at the top (drag it left / right); A and B "
      .. "fade with it. Drag A and B up / down, or route modulators to all three." },
    { "i", "Envelope Follower", "Follows the level of the track (or its sidechain on inputs 3 / 4)." },
    { "i", "Segments", "Bitwig's: a shape you draw. Drag a point, drag a line to bend it, double-click for a point more "
      .. "or less (up to 16), drag the blue loop's edges (they snap to a point; Shift: free), right-click for ready "
      .. "shapes, Invert, Reverse, No loop. The keys below: One shot (once through), Hold (waits at the loop's end while "
      .. "the note is held), Loop (repeats the loop while held), Ping pong (back and forth in the loop while held), and "
      .. "\u{00B1}. The rate: the whole shape in Hz, or in note values (Bar: one bar). The slash: Smooth, with its lag "
      .. "time. Trigger: Note (per note; ... > Single trigger: only the first of held notes), Free (it runs, as an LFO) "
      .. "or Sync (from the start when the song starts)." },
    { "i", "Segments curves", "The row under the shape: < > take the previous / next curve, a click on the name "
      .. "lists them (the ready shapes, then your own) and Save stores the shape with its loop under a name. Your curves "
      .. "are one file every curve editor shares (Data/TK Theme Bit/curves.json): Remap's Curves... lists the ones "
      .. "with at most 8 points. Custom: the shape is none of them." },
    { "i", "ADSR  MIDI  Keytrack+", "Follow the notes: an envelope per note, a controller / bend / aftertouch / "
      .. "velocity, or the key through a curve of your own (Keytrack+ opens its own window). They sit at the "
      .. "start of the chain, where the notes come in." },
    { "i", "Macro  Macro-4  Macro-8", "One knob, or four or eight with their own names, to drive many parameters at "
      .. "once. Their knobs can be modulated themselves. The \u{00B1} beside a knob of Macro-4 or Macro-8: that macro's "
      .. "polarity (bipolar: its arc starts in the middle)." },
    { "i", "Button  Buttons", "On / off keys as sources (Buttons: A and B)." },
  } },
  { "Note Modulation", {
    { "p", "Bitwig 6.2's Event Modulators, for MIDI notes and audio items: a note carries its own movement of a knob. One note opens the filter, "
      .. "the next leaves it shut, a third sweeps it - without an automation lane, and it moves, copies and transposes with the note." },
    { "h", "In three steps" },
    { "i", "1  Switch it on", "The note with an arrow in the track strip, under the track's name (or right-click a knob > Modulate "
      .. "with notes). The Note Modulation window opens, and every knob in the panel turns blue." },
    { "i", "2  Select notes", "In that window (click, Ctrl+click, or draw a frame) or in REAPER's MIDI editor: it is the same selection." },
    { "i", "3  Drag a knob", "Up or down: that is how far these notes move it. Its own setting stays. An on / off key: a click lets "
      .. "the notes turn it over, a second click takes that back. Double-click a knob: these notes let go of it. Hold Alt for "
      .. "the knob itself; Esc ends." },
    { "h", "The window" },
    { "i", "Above", "The notes. Those with modulation have a small arrow at their end (white: for the parameter in view), with its line "
      .. "over them. Double-click a note: the MIDI editor. Wheel: up and down, Shift: sideways, Ctrl: zoom, Alt: taller notes." },
    { "i", "Edit the notes", "Drag a note: in time and pitch, all selected ones go along; drag its end or its start: longer or "
      .. "shorter. Double-click beside the notes: a new note, keep the button down to make it longer. Alt+click: delete. Right-click: "
      .. "velocity and more. It snaps when the MIDI editor snaps, on its grid; Shift turns that round. The modulation stays with the note." },
    { "i", "With the Groove", "The project's Groove moves the notes and their modulation together. This window shows the notes where they are written, "
      .. "without the shuffle." },
    { "i", "The zoom key", "Above the keyboard: from the first note to the last and from the lowest to the highest. Again: the whole "
      .. "item. Shift: the selected notes. With audio: the selected items, again: all of the track." },
    { "i", "Colours", "The MIDI editor's own: its background, keys, grid (the same spacing) and cursor, from your theme. Notes take the "
      .. "item's or the track's colour when the editor's Color box is on Media item or Track; else a colour per pitch." },
    { "i", "Below", "The curve of each note, from -100 to +100 % of the knob's range. Drag a point or a line; double-click: a new point, "
      .. "or on a point: delete it; Alt+drag a line: bend it. Right-click a point: its value, Hold (no line to the next one) and "
      .. "Spread (every time the note plays it lands somewhere in that range). Up to 16 points per note." },
    { "i", "The row of keys", "Every parameter the notes move (up to 32 on a track): just drag the next knob and it joins. Click "
      .. "one for its curves: the notes that move it get selected. (Do all selected notes move it already, then those stay; "
      .. "click again for all. Ctrl: add its notes, Shift: leave the selection.) The others stay behind them as thin lines in the colour of their dot (the mouse on a key lights its "
      .. "line). A filled dot: the selected notes move it. Right-click a key: remove it. The wheel moves the row when they don't all "
      .. "fit; the list at the top has them too, with the device." },
    { "i", "In the MIDI editor", "The key beside the cross puts it in REAPER's MIDI editor, as a lane at the bottom, under Velocity, "
      .. "with only the curves: they follow the editor's scroll and zoom, and the notes you select there. The wheel over the curves "
      .. "is the editor's. Drag the lane's divider, or a free place in the row of keys, for its height. Pushed low only the row of keys "
      .. "is left; pushed shut it is gone, until you drag the divider up again. Close the editor and the window of its own is back; "
      .. "the key again does that too. The editor has a CC119 lane for it, which goes out again when the strip or the editor closes. "
      .. "Needs js_ReaScriptAPI (ReaPack)." },
    { "i", "Release", "How long the last note keeps its modulation after it ends, for the tail of the sound. Then the knobs go back." },
    { "i", "On time", "On: the knob is in place when the note starts. For that the notes wait one audio block; REAPER makes up for it "
      .. "in playback, but you feel it when you play live on this track. Off: no wait, and the knob follows up to a block later." },
    { "k", "Keys", "9: Modulation on / off. Delete: the selected notes let go of this parameter; after a click in the piano roll it deletes the notes themselves. Ctrl+A, Ctrl+Z, Space." },
    { "h", "Operators" },
    { "p", "Does a note play this time, and how often? These are Bitwig's note operators. You set them in TK Bit Inspector, under Operators, "
      .. "for the notes selected in the MIDI editor (none selected, or the editor closed: all notes of the item). They sit on the notes, as the modulation does: "
      .. "they go along with a move, a copy and the saved project. The track gets the Note Modulation device with them; it must stay before the instrument." },
    { "i", "In a window of their own", "The small key at the right of OPERATORS in the Inspector, or the action TK_Theme_Bit_Operators: give it a key or a "
      .. "toolbar button, also in the MIDI editor. The pin keeps it in front of a MIDI editor that fills the screen. Run it again to close it." },
    { "i", "Chance", "How often the note plays. It falls the same way every time you play from the same place, so a render is what you heard. "
      .. "New dice (below the rows) makes it fall differently each time you press play." },
    { "i", "Repeats", "The note in pieces: drag up for 2, 3, 4 ... pieces, down for a hit every 1/2, 1/3, 1/4 ... note. Beside it the curve: closer together "
      .. "at the start or at the end. Rep. vel: louder or softer towards the end." },
    { "i", "Occurrence", "First: only in the clip's first round. Previous: only when the note before it did play. Previous key: the last one with the same key, "
      .. "Previous channel: on the same MIDI channel. Fill: only with Fill on, the key below the rows (it counts for every track). Each also the other way round." },
    { "i", "Recurrence", "In which rounds of the clip the note plays: 4 rounds with 1 and 3 lit is every first and third of four. A round is one pass of a "
      .. "looped item, or of REAPER's own loop." },
    { "i", "On and off", "The dot at the left of each switches it off for now; what you set stays." },
    { "i", "In the Note Modulation window", "Chance, the first key above the curves, shows a bar for each note: drag it, a selected one takes the others along. "
      .. "Double-click: always. Lines in a note are its repeats; a small corner means it has operators, and in taller rows you read which." },
    { "i", "Good to know", "The rounds come from the items: keep the Inspector or the Devices panel open while you edit. Playing and rendering a saved project "
      .. "needs neither. On a live input nothing changes: operators only work on notes in items." },
    { "h", "Audio items" },
    { "p", "The same for audio: an item carries its own movement of a knob. Select one or more audio items in the arrange, switch "
      .. "Modulation on and drag the knob. The window shows the items of the track with their waveforms in place of the notes; a "
      .. "click, Ctrl+click or a frame selects them, there and in the arrange. The curves work as with notes, up to 64 points per item." },
    { "i", "Notes or audio", "The window follows what you select on the track. With both kinds selected, or the MIDI editor open "
      .. "and no audio item selected, it shows the notes. (The lane in the MIDI editor is for notes only.)" },
    { "i", "Retrigger", "The keys above the curves, for the parameter in view of the selected items (none selected: all of them). Item: the curve runs "
      .. "once, over the whole item. Transients: it starts again at every hit in the sound. 1/4, 1/8, 1/16: at every such note of the "
      .. "project, counted from the bar line, also after a tempo change. One parameter can follow the hits while another takes the whole item." },
    { "i", "One curve, again and again", "A retriggered curve runs until the next trigger, which breaks it off; is it shorter, then its last value "
      .. "stays until then. Draw it in any of the repetitions: they all follow. Points beyond a short repetition wait for a longer "
      .. "one. The thin lines are the triggers. Too many of them in view: one block, Ctrl+wheel to zoom in." },
    { "i", "Sensitivity", "Low, Mid or High, beside the keys with Transients: the same search as in Clip Edit (it starts with the sensitivity you have there), "
      .. "kept with the curve. The triggers stay on the hits when you trim, split, slip or stretch the item, also with stretch markers." },
    { "i", "Every hit another value", "With Spread on a point each trigger lands somewhere else in its range. For values of your own per hit: cut the item first "
      .. "(Clip Edit > Slice at transients), then each piece has its own curve." },
    { "i", "It stays with the sound", "Move, copy, split, trim, slip or stretch the item: the curve stays with the same place in the "
      .. "audio, and a split item goes on where it was. Glue makes a new item, which has lost it." },
    { "i", "Keep the panel open", "The Devices panel hands the changes to the track's device. Move or cut items with the panel "
      .. "closed and the knobs still follow the old places, until you open it again. Playing, rendering and opening the project need no panel." },
    { "i", "Overlaps", "Where items overlap, the one that started last moves the knob. After an item its last value stays for the Release "
      .. "time, or until the next item. A playing MIDI note that moves the same knob goes before audio." },
    { "h", "Good to know" },
    { "i", "Chords", "A knob has one position for the whole plug-in. In a chord the note that has modulation for it decides, "
      .. "whichever one that is; the others don't take it away, also when they start later. Do more notes move the same knob, "
      .. "then the one that started last does, and of notes that start together the highest. Different notes can move "
      .. "different knobs at the same time." },
    { "i", "Where it is kept", "In the item, with the note (as a notation event with invisible text), so it follows copies, moves, "
      .. "transpose and quantize, and is saved with the project. A copy on another track does nothing there: it "
      .. "belongs to this track's devices. A duplicated track takes it along." },
    { "i", "Limits", "32 parameters per track. Not the track's own volume, pan and sends, and not a knob another modulator already "
      .. "moves. Splitting an item in the middle of a note: the second half loses it." },
  } },
  { "Containers", {
    { "p", "Bitwig's containers, made from REAPER 7's FX containers. Add one with a + between devices. Inside, "
      .. "the blue + has the same menu: Plug-in... opens a plug-in list (tick Instruments only for instruments), "
      .. "and Bit EQ and every container go in there too, so containers can sit in containers (a Chain in a "
      .. "layer, an FX Layer in a Chain, ...). Drag devices and containers in and out by their name, or drop a "
      .. "plug-in from a browser on a blue +." },
    { "p", "Modulation goes along when you move a device or a container, also the modulation of everything "
      .. "inside a container, wherever it lands." },
    { "i", "FX Layer", "Layers side by side, all hearing the input; their sum goes on. A row per layer: name, "
      .. "S and M, an orange volume fader and a meter. Click a row: its chain shows after the box. Double-click: "
      .. "rename. Right-click: volume, pan, rename, delete. The + under the list adds a layer. Wet Gain and Mix "
      .. "at the right. The small box before S is the layer's input: 1/2 normally. Pick 3/4, 5/6 ... to give a "
      .. "multi-out instrument before the FX Layer (a drum machine with a drum on each output) one layer per output: "
      .. "the track and the FX Layer get enough channels by themselves. Set the instrument's outputs to those "
      .. "channels too. (Only for an FX Layer right on the track.)" },
    { "i", "Chain", "Devices in series in one box, with Wet Gain and Mix. The CHAIN key shows or hides them. "
      .. "Group into Chain (device menu) puts a device in a new one." },
    { "i", "Mid-Side Split", "Two chains: Mid and Side. Click a key to see that chain (its name is in front of it); each has a volume and S." },
    { "i", "SC (sidechain)", "On a Chain, Split, Multiband, FX Layer or FX Selector right on the track: on, the track's "
      .. "channels 3/4 go into every layer too, so a compressor inside can use them as its sidechain (set its "
      .. "detector to the auxiliary input). New layers get them as well." },
    { "i", "Stereo Split", "The same with Left and Right." },
    { "i", "Multiband FX-2 / FX-3", "Two or three bands, split by crossovers you drag (they add up flat again), "
      .. "each band its own chain with a volume and S (FX-3: S and M). FX-3's view shows the input's spectrum "
      .. "behind the bands (measured only while you look at it)." },
    { "i", "FX Selector", "Layers of which one plays. The head shows it; its arrows step through them."
      .. " The Mode button picks how: Manual (the Index, which you can automate or modulate), Round-robin, "
      .. "Free-robin, Free Voice, Random, Random Other, Keyswitches, CC, Program Change. The link icon: on, the "
      .. "layer shown follows the one that plays and a click on a row chooses it. PRE / POST: Post cuts a layer at its "
      .. "end when another one is chosen; Pre closes its input instead, so a reverb's or delay's tail rings out." },
    { "i", "Layer order", "In an FX Layer, Instrument Layer and the selectors, drag a layer up or down, or use the arrows "
      .. "beside \"+\" under the layers for the selected one; its devices and their modulation go along." },
    { "i", "Instrument Layer", "Instruments side by side on the same notes. The FX key shows an FX chain after "
      .. "the layers, which gets their sum. Gain at the bottom." },
    { "i", "Instrument Selector", "One instrument per note, chosen in the same nine modes. Tails ring on." },
    { "i", "Note FX Layer", "Chains of note effects (arpeggiator, chords, transpose, ...) side by side, before the "
      .. "instrument: every chain hears the notes, and all their notes go on. The audio passes once, untouched." },
    { "i", "Note FX Selector", "The same, but one chain at a time gets the notes, chosen in the same nine modes "
      .. "as the other selectors (the gear) and with the link. Notes that play ring on, unless Solo Active "
      .. "Layer is ticked in the gear's menu: then a layer that is not the chosen one ends its notes at once "
      .. "(on an Instrument Selector it also goes silent)." },
    { "i", "XY FX", "Four chains in the corners of a field: A and B under it, C and D over it. Drag the point "
      .. "to blend them (in a corner you hear only that one; anywhere the four add up to the same level); "
      .. "double-click for the middle. Click a corner's key to see its chain; S and M beside it. Post FX is a "
      .. "chain after the blend, then Wet Gain and Mix. X and Y are the container's own parameters: modulate "
      .. "them (while routing, a click in the field takes X, Shift+click Y), automate them, learn them." },
    { "i", "XY Instrument", "The same with four instruments on the same notes; Gain instead of Wet Gain and Mix." },
    { "i", "Drum Machine", "A chain per note, see that chapter." },
    { "h", "Modulation and remote controls" },
    { "p", "A container has its own modulators and remote controls (the icons in its strip). They can drive the "
      .. "Mix, Wet Gain, a multiband's crossovers (click one while routing, then drag for the amount), a layer's "
      .. "volume (click its row while routing) and every plug-in inside. To learn a remote slot, click a knob of a "
      .. "plug-in inside, or a layer row. A duplicated or pasted container takes its remote pages along." },
  } },
  { "Drum Machine", {
    { "p", "Bitwig's Drum Machine: a chain per note. A chain is only made when something goes on a pad, so "
      .. "empty pads cost nothing. Add one with a + between devices > Drum Machine." },
    { "h", "The pads" },
    { "i", "Grid", "16 pads, 4 x 4, the lowest note at the bottom left (C2 = note 36, the kick in General MIDI)." },
    { "i", "Strip at the left", "All 128 notes; the lit part is on show, a mark shows a pad that has a chain. "
      .. "Click or drag in it for other notes." },
    { "i", "A pad", "Its name and note. It lights up when it plays. At the bottom: play, S and M." },
    { "i", "Mixer (right)", "The selected pad's S, M, volume (orange; route or learn it as any parameter), "
      .. "pan and meter. On an empty pad: the engine for samples you put on pads." },
    { "i", "BIT / RS5K", "In the mixer, for a pad with a sample: which engine plays it, BIT (the panel's own, with Stretch, ping-pong and "
      .. "QUALITY) or RS5K (REAPER's ReaSamplOmatic5000). The sample, its settings, automation and modulation go along. ALL PADS: every pad on "
      .. "the engine of this one; lit when they all are. Both are in the pad's menu too (Sampler engine), and one undo brings the old ones back." },
    { "i", "TRK", "A mixer track of its own for the selected pad, beside the drum track and together with it in a folder (Drums): "
      .. "with its own fader, effects, sends and automation. Click again for back to the drum track. Right-click a pad > Mixer track "
      .. "for all pads at once, or to go to its track. The track follows the pad's name and colour; a name you give the track "
      .. "itself stays. Deleting a pad deletes its track (not when there are items on it). Another kit goes on on the same tracks." },
    { "i", "TRK, good to know", "Keep the pads' own volume at 0 dB and mix on the tracks. The drum track's fader and mute work on all pads; "
      .. "effects after the Drum Machine on the drum track only hear the pads that are still there. Up to 31 pads can have a track. "
      .. "With ONE on, such a pad keeps its own plug-in. Not for a Drum Machine inside another container or on a folder track." },
    { "i", "ONE", "All pads in one plug-in: the same sound for 2 to 3 times less CPU than BIT, and over 10 times less than RS5K. The pads, their "
      .. "settings and the mixer stay as they are. Loops, Unison and the filter play in it too. A pad with other devices, modulation, automation, Stretch (or on RS5K) "
      .. "keeps a plug-in of its own, by itself, and goes back when that is gone. Hover ONE to see which and why (the key is brown when the "
      .. "selected pad is one of them). Click it again, or undo, for a plug-in for every pad. It is in the kit menu and the pad's menu too. "
      .. "The pads' own samplers let go of their samples meanwhile, so each file is in memory once. "
      .. "Only the choke differs: a sound that was cut stays cut, also when you play its pad again." },
    { "k", "Click a pad", "Select it: its chain shows after the box, to add effects with the blue +. An empty "
      .. "pad opens the plug-in list." },
    { "k", "Double-click a pad", "Rename it." },
    { "k", "Right-click a pad", "Add a plug-in, load a sample, play, choke group, colour, select the pad you play, "
      .. "rename, delete." },
    { "i", "Colour", "Right-click a pad > Colour: 16 colours or None. The pad gets a tint and a stripe, its chain the "
      .. "line in that colour, and its mark in the strip at the left too. The colour stays with the pad when you move or "
      .. "copy it and in a saved kit. Pads made before this need the project opened again once." },
    { "k", "Drag a pad onto another", "Move it there; onto a pad that has a chain, the two swap. Hold Ctrl for a "
      .. "copy, with its modulation. Held over the strip at the left, other notes come into view." },
    { "h", "Samples" },
    { "i", "Drop a sample", "From Windows Explorer, REAPER's Media Explorer, TK Media Browser or Workbench. An "
      .. "empty pad gets a sampler with it (the engine you chose last), playing at its own pitch; a pad with a sample gets the new "
      .. "one. Several files go on the pads after it. Only audio files." },
    { "i", "Drop a plug-in", "From TK FX Browser, its Mini or Workbench: an empty pad gets a chain with it (an "
      .. "instrument, say), a pad that has one gets it at the end." },
    { "i", "Load a sample...", "The same through a file dialog (right-click an empty pad)." },
    { "i", "One sample everywhere", "The action \"TK_Theme_Bit_Replace_Samples\" (REAPER's action list; give it a shortcut) puts the file "
      .. "selected in the Media Explorer, TK Media Browser or Workbench's Media Browser into every sampler on the selected tracks, BIT and RS5K, also inside a Drum Machine or a Layer. "
      .. "Every sampler keeps its own envelope, pitch, pan and modulation. One undo brings the old samples back." },
    { "h", "Playing" },
    { "p", "Arm the track with your MIDI keyboard as its input: every pad plays on its own note, on any channel." },
    { "i", "Choke group", "Right-click a pad > Choke group 1 to 8. A note on one pad of a group cuts the others "
      .. "at once (open and closed hi-hat). After an update of TK Theme Bit, open the project again once before "
      .. "choke works." },
    { "i", "Cuts / Cut by", "Bitwig's chokes, pad by pad (right-click a pad): Cuts = the pads this one silences when it "
      .. "plays, Cut by = the pads that silence this one, Cut each other = both ways at once. Tick as many as you like; "
      .. "they work beside the choke groups. Hover a pad: its tooltip lists them, and the pads it cuts get a red cross. "
      .. "Moving or swapping pads keeps their chokes. Pads made before this need the project opened again once." },
    { "i", "Select the pad you play", "The folder icon's menu (or a pad's): the selection follows the notes "
      .. "you play, so their chain shows." },
    { "i", "Names in the MIDI editor", "The pads' names become the track's note names, so the MIDI editor shows "
      .. "\"Kick\" instead of C2. A pad still called by its note gives none." },
    { "h", "Kits" },
    { "p", "The folder icon in the strip: Save kit... stores the whole Drum Machine (pads, samples, plug-ins, "
      .. "choke groups, volumes) as an FX chain in FXChains/TK Bit Kits. Load kit puts one in its place; "
      .. "+ > Drum Machine from a kit adds one as a new device. Samples are kept by their path: move them and the "
      .. "kit can't find them." },
  } },
}
