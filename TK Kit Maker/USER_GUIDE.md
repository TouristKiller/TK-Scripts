# Kit Maker — User Guide

Browse, build and sequence sample drumkits — random kits, full-control kits,
and a drum machine to play them with.

*Kit Maker, by TK & Flurmechanik*

## The window

Three pages, with the transport at the foot of all of them:

| Page | What it's for |
|------|---------------|
| **Machine** | The drum machine: pads, steps, samples and the sound of a pad, on one screen. |
| **Make kits** | Whole kits at once. **Explosion** fills one from a folder, **Builder** from pools you define. |
| **Library** | Organise sample packs & kits, analyse, tag, slice, and send them onward. |

Pick a page in the middle of the top bar. A beat that plays carries on
whichever page you go to.

- **Undo / redo** (top left, or **Ctrl+Z / Ctrl+Y**) is REAPER's own undo.
  Steps, loaded samples and knob moves each make a point in it.
- The **pin** keeps the window on top of others.
- The **sliders** button holds the colours, the **Size of text and buttons**,
  **Auto name on the pads**, **Keep a
  pad as loud with another sample**, **Small tracks for the pads**,
  **Hide the tracks of the pads**, this manual, and the two folders Kit Maker uses. They are not the same place: the
  script is installed under `Scripts`, while your Library folders, presets and
  the tag cache are written next to REAPER's own data, in `TK_Kit_Maker`.
- **Esc** closes the window, **Space** plays and stops the beat, on every page.

**Space** goes to the window you clicked last, as everywhere in REAPER. Click in
the arrange view and it starts the project; click in Kit Maker and it starts the
beat. To play and stop the beat from anywhere, give the action
**Script: TK_Kit_Maker_PlayStop.lua** a key in REAPER's Action List. When Kit Maker is not open, that action
plays and stops the project, so it can have the space bar itself.

**Free**, at the bottom, plays only what is in Kit Maker. With **Follow REAPER**
the two run together, and then Play starts the project as well.

**Size of text and buttons**, behind the sliders button, makes everything in the
window bigger or smaller, from 75% to 200%. The window grows along as far as the
screen has room, and what does not fit then moves to another tab, as in a small
window. Sizes that are too big for your screen are not in the list. It needs
ReaImGui 0.10 or newer; with an older one the choice is not there.

The window can be any size: pull its edges, or the corner at the bottom right.
From about 1040 pixels wide you see pads, steps and
samples side by side; narrower, they take turns behind a small switch. The
editor for the sound of a pad needs some height and goes away in a low window.

---

## 1. Install & requirements

Install through **ReaPack** — the easiest route and it keeps the script
up to date:

1. In REAPER: **Extensions → ReaPack → Import repositories…** and paste the
   TK-Scripts repository URL:
   `https://raw.githubusercontent.com/TouristKiller/TK-Scripts/master/index.xml`
2. **Extensions → ReaPack → Browse packages…**, find **Kit Maker** (by TK &
   Flurmechanik) and click **Install**.
3. Run it from the **Actions** list (search for *Kit Maker*) — assign it a
   toolbar button or shortcut if you like.
4. Make sure the dependencies are installed via ReaPack too: **ReaImGui**
   (required — the window needs it to draw) and **SWS/CF** (recommended: folder
   pickers, audition, "open folder").

> Prefer a manual install? Unzip so the `TK Kit Maker` folder (with `core/`,
> `ui/`, `data/`) stays intact under `.../REAPER/Scripts/`, then load
> `TK_Kit_Maker.lua` via **Actions → New action → Load ReaScript…**.

> **Good to know** — Kit Maker puts two small plugins in REAPER's `Effects`
> folder by itself: the sequencer and the drum engine. The sequencer sits on the kit
> track, so timing stays tight even when the window is busy. If
> the Machine page says the plugin isn't running, check that the kit track's
> FX aren't bypassed.

---

## 2. Machine

*The drum machine. Everything on this page belongs to one kit.*

Which kit that is stands at the top left. Open that list to go to another kit in
the project, to make a **new empty kit** (a track for every pad, or everything
on one track; see *What plays the pads* below), to rename this one, to **find
missing samples**, or to **colour the tracks**. Selecting a kit's track
in REAPER does the same as choosing it here. Any other track leaves the kit
where it is, and the beat goes on.

The **lock** beside the name keeps the window with this kit, also when you select
another kit in REAPER. Choose another kit in the list, or make a new one, and it
stays with that one. The lock is saved in the project. In a narrow window the
name and the lock are on the **Pads** tab.

A folder with instruments that are not Kit Maker's can be a kit too: select it in
REAPER and choose **Use the folder** in the list.

With no kit in the project yet, the page offers to make an empty one or to fill
one from a folder.

### Pads

Sixteen pads, numbered from the bottom left like the hardware. The colour says
what is on it: kick, snare, hat and cymbal, tom, percussion. It is read from the
name of the sample, and the steps use the same colour.

- **Click** a pad to hear it and to select it. The steps, the bars under them
  and the editor at the bottom all follow the selected pad.
- **Drop a sample** on a pad to load it, from the list on the right or from the
  Library, from Windows, or from TK Workbench and TK Media Browser. The name of
  a lane takes one too. An older kit may have fewer than sixteen pads: what is
  missing up to the pad you drop on is added.
- **Drag a pad onto another** and the two change places. With **Ctrl** held it
  is copied. See *Moving and copying pads* below.
- **Right-click** for the sample selected in the browser, a new sound, the lock,
  moving and copying, the file in its folder, or to empty the pad.
- The **speaker** button puts the pads under your MIDI keyboard; which one is in
  the kit menu under **MIDI keyboard**.
- The **keys of your computer** play them too, four rows of four: **Z X C V** is
  the bottom row, then **A S D F**, **Q W E R** and **1 2 3 4**.
- The **four squares** button gives the pads the whole page, to play with the
  mouse or on a touch screen.
- The **arrow** beside it puts the pads away, so the steps get their room. A
  narrow strip stays, to bring them back. Click the name of a lane to choose a
  pad meanwhile. The Library remembers this separately.

### Moving and copying pads

Drag a pad onto another one. While you drag, the pad under the mouse shows what
will happen; **Esc** gives it up. The **Move** button under the pads and the menu
of a pad have the same as two lists, **Move to** and **Copy to**.

- **Move** swaps the two pads; onto an empty pad it simply moves. Everything
  goes along: the sample, its name and settings, the fader, effects and sends of
  its track, the lock, mute and solo, and the steps and Euclid ring in all four
  patterns. The beat sounds the same as before. What changes is the place of the
  pad and the note that plays it.
- **Copy** puts the sound, with its settings and effects, over what is on the
  other pad. The steps of that pad stay, and the copy is not locked.

Either one is a single undo point, and both work while the beat plays.

Two things stay as they were. Presets you saved keep their steps where they are;
the kit you are working in gets its own changed copy. And notes already in an
item on the track of the kit, or on the **Drum engine** track, keep playing the
pad number they played. Only in an RS5k kit with a track for every pad do the
notes on the track of a pad move along with it.

### New sounds

**Roll all pads** gives every pad another sample of the same kind: a kick for a
kick, a hat for a hat. A pad you want to keep, you **lock**. **Only this pad**
rolls just the selected one. The samples come from the folder named under it,
which is the same one the browser shows. Every roll is one undo point, and you
can roll while the beat plays.

A new sample sounds about as loud as the one it replaces: Kit Maker measures both
and turns the pad's **Volume** to match. That goes for rolling, loading, dropping
and trying. The knob shows what it became and is yours to turn; the next sample
then follows what you set. It does not push a sample into clipping, so one that is
all peak can come out a little softer. Switch it off in the settings if you would
rather keep the volume of a pad where it is.

### Samples

The column on the right is the short way to a sample; the **Library** page is
the long one. Choose a folder, type part of a name, or press a kind of sound.

- **Click** plays a sample, unless the speaker button at the bottom is off.
- **Double-click**, or the button at the bottom, loads it on the selected pad.
- **Drag** it to any pad, or to a track in REAPER. **Alt+drag** takes the file
  itself to another plugin or program (this needs the **TK Native Helper**
  extension).
- **Up / down arrow** walk through the list.

**Try on pad** is for choosing by ear. While it is on, a sample you click, or walk
to with the arrows, goes on the selected pad at once, so you hear it in the beat,
with the pitch, filter and effects of that pad. When no beat plays, or the beat
has no step for that pad, it sounds once.

- **Enter** or **Keep** keeps it. That is one step to undo, however many samples
  you went through.
- **Esc**, **Put back** or **Ctrl+Z** brings back the sample that was there, with
  its volume, start and end.
- Going to another pad or another page keeps it as well.

In a kit on RS5k, REAPER itself puts every sample you try in its undo history. On
the drum engine nothing shows there until you keep one.

**Sounds like** puts the samples that sound most like the one on the selected pad
first, and chooses its kind of drum above the list. Drag the slider to the right
for samples that differ more and more. Another pad brings its own sample along.
For any other sample, right-click it and choose **Find samples that sound like
this**; the menu of a pad has that too. It compares pitch, length, attack, noise
and how the sound is spread from low to high. Samples that were not measured
before are measured while you look, and join the list as they are done.

The small panel button next to the folder hides the column, which gives the
steps more room.

### The sound of a pad

The strip at the bottom shows the selected pad. Drag the two edges of the
waveform to play only part of the file; double-click an edge to put it back.
A line runs through it while the pad sounds. In a narrower window the knobs take
turns behind **Sound**, **Envelope** and **Filter**.

The envelope is drawn over the waveform, and the waveform shows what it leaves of
the sound. Drag its points instead of turning the knobs:

- The first is the **attack**: drag it sideways.
- The second is the **decay** and the **sustain**: sideways makes the decay
  longer or shorter, up and down sets the sustain.
- The third is the **release**. It is there when the pad is set to **Gate** (on
  RS5k: when it listens to note-off). The note can stop anywhere; the line shows
  the release as if it stops just before the end.

Double-click a point to put it back. A reversed pad starts at the right, so its
envelope runs to the left.

| | |
|---|---|
| **Pitch, Pan, Volume** | The pad as a whole. |
| **Reverse** | Plays the sample backwards. |
| **Choke** | Pads in the same group cut each other off. Put the open and the closed hat in one. |
| **Attack, Decay, Sustain, Release** | The shape of the sound. |
| **One-shot / Gate** | One-shot plays to the end. Gate stops when the note does. |
| **Filter** | One knob: to the left the highs go, to the right the lows. In the middle it is off. |
| **Reso** | A peak where the filter cuts. |
| **Drive** | From a little warmth to distortion. |

Double-click a knob for its normal value, hold **Shift** for small steps, or use
the wheel. Every change is one undo point.

> The steps can change pitch, pan, volume, attack and release for one hit. That
> is added to what you set here, and it belongs to that hit: a low tom that is
> still ringing does not jump along with the next one.

### What plays the pads

New kits play through Kit Maker's own **drum engine**: sixteen pads in one
plugin. There are two shapes, and everything on the Machine page works on both.

| | |
|---|---|
| **A track for every pad** | A folder with a track for each pad, so every one has its own fader, effects and sends in REAPER. The plugin is on the first track in the folder, **Drum engine**; the notes go there too. |
| **Everything on one track** | Keeps the project small. The pads are mixed in Kit Maker, and a pad can get a track of its own when it needs one. |

In a kit on one track, **Out**, next to **Reverse**, says where a pad comes out.
Choose **A new track for this pad** and a track appears under the kit, with its own
fader and effects. Other pads can go to that track too, so all the hats can share
one. The menu of a pad has the same under **Output**. There is room for fifteen
of these tracks.

- The fader of the kit still turns the pad up and down. The effects on the track
  of the kit do not reach it.
- When you delete the track, the pad is silent until you choose another one.
  **Out** gets a red edge to tell you.
- Resampling leaves out the effects on these tracks.

In a kit with a track for every pad you use the faders, effects and sends of
those tracks in REAPER.

**FX**, above the sample, opens the effects of the pad in REAPER's own window, and
shows how many there are. It is in the menu of a pad too. In a kit on one track
the pad first gets a track of its own, as with **Out**. An RS5k kit on one track
does not have it.

**Kits you already have** keep playing through RS5k and sound as they did. They
have no filter, drive, reverse or choke, and steps set the sampler's knobs while
it plays. To bring one over, choose **Move to the drum engine...** in the kit
menu. It says first what will change:

- Samples, start and end, pitch, pan, volume and envelope come along, and so do
  the notes on the pad tracks, in one item on the **Drum engine** track. What an
  envelope did to the sampler is stored with the notes.
- A pad with something the engine does not have keeps its RS5k and plays along:
  a loop, more than one sample, a range of notes or velocities. A kit on one
  track only goes as a whole.
- A sample pitched up five semitones or more can be a little softer above
  12 kHz than on RS5k.
- One undo puts everything back.

To keep making new kits with RS5k, choose that in the settings, under **New kits
play through**. REAPER 6 always uses RS5k.

### Steps

Sixteen lanes, one for each pad, and one to four bars of sixteen steps. Click a cell to place a
step, or hold and drag to draw a whole line of them; starting on a step that is
there wipes instead. You hear a step as you place it.

- **M** and **S** mute and solo a lane.
- **The thin line at the end of a lane** is where it starts again. Drag it to
  the left and the lane loops over fewer steps than the rest.
- **Auto name**, under the lanes, calls each lane after what is on it, as
  *01 Kick* or *06 Hihat(c)*, instead of after its sample. In a low window it is
  in the menu behind the three dots. The pads have the same choice in the
  settings (the sliders button), under **Auto name on the pads**; point at a pad
  to see its sample.
- **Right-click** a lane to copy, paste or clear it, to fill it with a step
  every so many, or for its settings.

### Longer patterns

The row above the lanes shows the bars of the pattern. Choose **1 to 4 bars** at
its left, or press **+** for one more. What there is plays again in the new bars,
for you to change. Making it shorter puts the last bars out of use.

- As many bars as fit stand side by side. Make the window wider, or put the pads
  or the samples away, to see more of them. In the list at the left of the row you
  can also choose **One at a time**, or **All of them**, whatever the window.
- When they do not all fit, click a bar to see it. With **Follow** on, the bar
  that plays comes into view by itself.
- **Right-click** a bar to copy, paste or clear it.
- A lane may be shorter than the pattern: **Steps** in the lane settings, or drag
  the line at the end of the lane.

### Without the steps

The button beside **Steps** and **Euclid** puts the sequencer away. The pads get
bigger and the list of samples wider, and the sound of the pad stays below them.
The beat goes on. The same button, in the narrow strip that is left, brings the
steps back. It works from about 650 pixels wide.

### Recording

The **red button** at the bottom records: what you play on the pads goes into
the pattern while it goes round. Use the mouse, a MIDI keyboard or the keys of
your computer. With the beat stopped, it starts it first.

A hit lands on the nearest step, with how hard you hit it. What was there stays,
so you can build a beat up one sound at a time. It is one undo point for the
whole take. Stop recording with the same button and the beat goes on.

For a count-in or a click, switch **Follow REAPER** on and use REAPER's
metronome.

### Steps that do not play every time

**When**, one of the values under the lanes, says in which round a step plays:
always, only in a **fill**, not in a fill, or one time out of two or four. Such a
step is drawn as an outline with its rule in it, as *1:4* or *F*.

**Fill**, at the bottom, makes one for you: choose a beat, half a bar or a whole
bar, and the end of the pattern gets extra hits that fit what is on the pads.
Press it again for another one. After that the button plays it: click for the
end of this round, or hold it for as long as you like. The arrow beside it says
whether it also comes by itself, every second, fourth or eighth time.

**Alt and click** in the grid places a step that only plays in a fill.

### Humanize

In the list of **Swing**, at the bottom, two sliders move every hit a little, and
differently each time: **Timing** by up to a quarter of a step, **Loudness** up
to about a third. **Keep this lane tight**, in the settings of a lane, leaves one
out of it, usually the kick.

### Resampling

**... > Resample to a pad**, next to the patterns, plays the pattern through the
kit and everything on its track, and puts the result on a pad as one sample. Its
length is that of the pattern to the sample, with what rings over the end laid
over the beginning, so it loops. The menu of a pad has the same for one sound:
**Resample to**, with its settings and effects worked into it.

The new file goes to a folder *TK Kit Maker* with the media of your project. The
settings of the pad it lands on go back to normal, and one undo brings back what
was there.

### One value per step

The bars under the lanes set one value for each step of the selected lane. Draw
across them; double-click a bar for its normal value.

| Value | Effect |
|-------|--------|
| **Velocity** | How hard the step hits. |
| **Gate / Length** | How long the note is. Not for one-shot lanes. |
| **Repeats** | Plays the step several times within its own length. |
| **Pitch / Pan / Volume** | An offset to the pad's own setting. |
| **Filter** | Below the middle it takes off the top, above it the bottom, on top of the pad's own filter. Drum engine only. |
| **When** | In which rounds the step plays. See above. |
| **Chance** | How often the step sounds, for variation in each round. |

### Lane settings

| Setting | What it does |
|---------|--------------|
| **Plays** | **One-shot** plays the whole sample out and ignores Gate and Length. |
| **Note-off** | Whether the sampler stops when the note ends. This decides how a repeat behaves: on, a new hit cuts the one before it; off, the sample rings on and hits layer. Gate and Length only shorten anything when it is on. |
| **Steps** | After how many steps the lane starts again. |
| **Speed** | The lane runs at half, normal or double speed. |
| **Direction** | Forward, back, or both. |
| **Sounds on** | In which rounds the lane sounds and in which it skips. |
| **Echo** | Repeats every hit, with a rate, a count and how the velocity falls. |
| **Groove** | See below. |
| **Keep this lane tight** | Leaves the lane alone when the kit is humanized. |
| **Random pitch** | Rolls a pitch for every step within a range and a scale. |

### Groove

Each lane can be pulled off the grid by a **groove**: pick one, turn **Amount**
up, and the lane stops playing dead straight. Timing and velocity move together,
because half of what a sampled groove is, is how hard it was hit.

The pattern itself never moves. The groove is applied on the way out, so the
knob works while it plays and turning it back to 0% leaves your grid exactly as
it was — nothing to undo.

At the top of every lane's groove list is **Global**: follow the kit's own
groove, **Swing** in the transport. That is the answer for most lanes most of
the time, which is why it sits above the named ones.

Seven grooves are built in:

| Groove | What it does |
|--------|--------------|
| **Swing 54 / 58 / 62 / 66** | 16ths, from barely there to a full triplet |
| **Shuffle 8ths** | only the off-beats; the 16ths stay straight |
| **Laid back** | the whole bar a shade behind |
| **Pushed** | the whole bar a shade ahead |

The swing figures follow the Akai scale, where 50% is straight and 66% is a
triplet — the same convention as Cubase, Logic and FL. Ableton and Reason run
swing from 0 to 100 instead, so the same number means a different amount there.
That is why each label also carries the actual shift: **+32%** of a step means
one thing everywhere.

**Your own grooves** go in `REAPER/TK_Kit_Maker/grooves` as ordinary `.mid` or
`.midi` files, and appear in the list under the built-in ones. That is the
format the groove libraries ship — an MPC 60 pack works as it comes. A file that
shares a name with a built-in replaces it.

The folder is created the first time Kit Maker looks at it, which is when you
first open a groove picker.

- **Subfolders are submenus.** Drop a pack in as it came and its folder becomes
  a heading you open — thirty grooves behind *TR707* rather than thirty
  near-identical lines in one scrolling list. Three levels are read, so a folder
  per vendor with the machines inside it also works.
- You keep track of where each groove came from, which matters because swing 62
  on an MPC 60 is not swing 62 on an SP-1200. Two packs can each carry a
  *Swing 62* without one of them quietly winning. The name that gets stored is
  the full one, `MPC60 / Swing 62`, so a saved pattern finds the same file again
  — that is what the picker shows once one is chosen.
- **Rescan grooves** sits at the foot of every groove picker, with *Open grooves
  folder* beside it. The list is read once and remembered, so use this after
  dropping new files in rather than restarting the script.

> **Why a groove can seem to do nothing.** Swing moves the *off-beats* — steps
> 2, 4, 6, 8 and so on. Steps 1, 5, 9 and 13 do not move at all, because that is
> what swing is. So a lane playing a kick on the beat comes out identical however
> far you turn the amount up, while a hi-hat on all sixteen steps shuffles hard.
> Hover the groove name to see which steps it moves: `>` is late, `<` is early,
> `.` is not moved. **Laid back** and **Pushed** are the two that move every
> step, so they change any pattern at all.

Some things worth knowing:

- The offsets are read as a *fraction of a step*, not as milliseconds, so a
  groove keeps its feel at any tempo and on a lane running at half or double
  speed.
- Only the first bar of a groove file is read. These packs are often four bars
  where the last one is a fill, and averaging that in would take the life out of
  the groove.
- **Export to MIDI carries the groove.** The exported notes sit where you hear
  them, not on the grid — so a shuffled pattern stays shuffled once it is an
  item in the arrange view.
- Built-in grooves are timing only. Velocity is what separates a groove someone
  played from a mathematical one, so a `.mid` brings dynamics and a built-in
  does not.

### Swing for the whole kit

**Swing**, in the transport at the bottom, is the kit's own groove, with how
much of it beside it. Every lane set to **Global** follows it. The first time
you choose one, all lanes without a groove of their own are set to follow; after
that you decide per lane. The amount comes from here too, so the lane's own
amount is greyed out while it follows.

### Shading

Under **...** next to the patterns, **Shade the steps per** colours the empty
steps in blocks, so you read step 11 instead of counting to it.

| Steps | Reads as |
|-------|----------|
| **4** | The usual four beats to a bar. |
| **3** | Triplet feels, and twelve-step patterns. |
| **6 / 8** | Half-bar phrases and 6/8. |
| **2 / 5 / 7** | Whatever the pattern actually is. |

It says how you like to read a grid, not anything about the pattern, so it is
kept for all kits.

### Patterns, presets and the transport

- **A, B, C, D** are four patterns per kit. A dot marks the ones that hold
  something. **...** copies, pastes and clears one. They are kept on the kit
  track, with or without a preset.
- A **preset** is all four patterns together, under a name, for use in any kit:
  **Save**, **Save as new preset**, **New**, **Rename** and **Delete** are in
  the list at the top left of the lanes.
- **Play** plays the pattern you see. **Song** opens a row of eight places
  above the lanes; click one to choose a pattern and how often it plays.
- **Follow REAPER** runs the beat with REAPER's transport and tempo. Play then
  starts REAPER itself.
- The **loop** button off plays the pattern once.
- A beat **keeps playing** on the other pages, on the kit you started it on,
  whatever you select meanwhile. Going from Steps to Euclid or back hands it
  over to the other pattern. Showing a different kit on the Machine page stops
  it, and so does closing Kit Maker.
- **...** next to the patterns also holds **Lanes play**, which points the lanes
  at an instrument on another track instead of the pads, with a note per lane.
- **Pattern to MIDI item** writes what you hear to the project. **...** next to
  it writes the pattern four times, or the whole song.
  What comes out plays what you were listening to: the groove, the echoes, the
  substeps, the probabilities, the fills and the humanizing are already notes, and the per-step pitch, pan,
  volume, attack and release go along with them. On the drum engine those are
  controllers in the same item, CC 102 to 107 on the pad's own channel; on RS5k
  they are FX parameter envelopes on the pad.

  Two things do not travel, and cannot. The exported item plays through the same
  sampler the sequencer drives, so a plugin setting you change afterwards —
  **Note-off** is the one people meet — changes how that item sounds. And a
  note-off is not something a MIDI note can carry. If a pattern has to be
  final, render it.

### Euclid

**Euclid**, above the lanes, shares the kit with the steps but generates each lane's
rhythm mathematically: spread a number of hits (**Pulse**) as evenly as
possible across a number of **Steps**, then **Rotate** to shift the accent.
Click a pad, or a ring in the circle, to choose the lane the knobs work on. In
a window too narrow for the pads the page shows sixteen lane buttons instead.

| Knob | What it does |
|------|--------------|
| **Steps / Pulse / Rotate** | Pattern length, number of hits, and rotation of the pattern. |
| **Speed / Sub / Len** | Lane speed (0.5×/1×/2×), ratchet substeps, and active pattern length. |
| **Prob** | Per-lane probability that a hit fires. |
| **Vel / Gate** | Base velocity and note length for the lane. |
| **Pitch / Vol / Pan** | Pitch, level and pan for the lane. |
| **Attack / Release** | The shape of the sound, per lane. |
| **Vel / Pitch / Vol randomisers** | "Dice" that add controlled randomness with an amount level and a seed; re-roll for a new variation while keeping the pattern. |

- The buttons under the knobs mirror the steps: **Solo**, **Mute**, **One-shot**,
  **Note-off**. A pad on solo shows an **S**; **Solo** is in its right-click
  menu too.
- **Echo & Groove** opens the lane's popup, holding the echo settings and the
  same per-lane **groove** the steps have — see *Groove* above. Each page
  keeps its own, so a Euclid lane can shuffle while the same lane in the
  steps stays straight.
- Its own preset library (**New**, **Save**, **Rename**, **Delete**), plus
  a lane connection-lines toggle. Play, follow and export are in the transport.

---

## 3. Library

*Your library hub — collect folders, audition samples, send them onward.*

The pads of your kit stand beside it, so you can drag a sample straight onto one
and play them while you look. The arrow at their top puts them away. In a window
narrower than about 930 pixels there is no room for them.

The Library keeps two kinds of collections side by side. The **PACKS / KITS**
button top-left shows which you are in and switches to the other:

- **Sample packs** — raw folders of samples you browse and pull from
  (feeds Explosion & Builder).
- **Sample kits** — finished kits; from here you can build a playable
  **drum kit** in REAPER.

### Managing collections (left panel)

- **+ Folder** adds a collection; **Rescan** refreshes its file list.
  Right-click **+ Folder** for two more things: **Add subfolders as
  collections…** (below), and a **start folder** — once one is set, every browse
  dialog opens there instead of wherever you last browsed. Clear it from the
  same menu to hand control back to the recent folders.
- **Add subfolders as collections…** brings in a whole shelf at once. Pick the
  folder whose *subfolders* are your packs and each one arrives as its own
  collection, filed under a group named after the folder you picked.

  It goes one level and makes no attempt to work out which folder in your tree
  counts as "a pack" — that differs in every library, so your pick is the
  answer. Subfolders with no audio anywhere below them are skipped, so the
  Documentation and MIDI folders that ship beside the samples do not come in as
  empty collections; and the audio is counted through the whole subtree, so a
  pack that keeps its samples in a `WAV` folder is not mistaken for an empty
  one. It asks before adding, naming the count, and running it again over the
  same folder offers only what is new.
- One button toggles between the **List** and cover **Tiles** — it shows which
  you are in; right-click it for the tile size. Drag the splitter to resize.
- A second button cycles **Catalog → Split → Samples**, picking which panel gets
  the room on a narrow window; right-click steps back.
- Right-click a collection for the full menu: **Rename**, **Pin**, **Group**,
  **Move Up/Down**, **Include subfolders**, **Set / Clear / Open Cover**,
  **Open Folder** and **Remove Collection**.

#### Groups

A library outgrows a flat list. **Group** files a collection under a name, and
everything filed under that name gets one collapsible heading — so the dozen
packs from one vendor sit together instead of scattered through a list you have
to read twice.

- The **Group** submenu offers every group already in use, so filing a pack is
  picking a name rather than typing one. It also offers **the name of the folder
  the pack sits in** — sample libraries are already laid out that way, so for
  most packs that is the answer and it is one click. The field at the bottom is
  for a name that does not exist yet; it commits on **Enter**.
- **Right-click a heading** to rename it (also on Enter) or to **Ungroup these**,
  which empties the group without touching a single collection.
- Groups work in both the **List** and the **Tiles** view, and a folded heading
  stays folded across restarts.
- The **Groups** button in the top bar turns the headings off when you would
  rather have the plain list. It ignores the groups rather than undoing them, so
  everything you filed is still filed and comes back when you switch it on. The
  button only appears once you have a group — before that it would switch
  between two identical lists.
- Once you have a group, an **Ungrouped** heading marks where the groups stop.
  A group's contents end where the next heading begins, so without it the
  collections you have not filed run straight on from the last group as though
  they belonged to it — which in the tile view they certainly would look to:
  there are no rows to count and no indent to read, just tiles. It is drawn like
  a group's heading but carries a bullet instead of an arrow, because it does not
  fold; a folded one would hide nearly your whole library while you are still
  sorting it.
- **Pinned** collections stay at the very top. Pinning is about *reach*, so it
  cannot depend on scrolling to a group and unfolding it — which is what putting
  a pinned pack only inside its group would come to.

  A pinned pack that belongs to a group appears in **both** places: at the top,
  and under its group. Pinning is a shortcut, not a
  move, and a group that quietly stopped counting what you filed under it would
  be lying about its contents. A pinned pack with *no* group appears once, at the
  top — there is no second place for it to be.
- **Move Up / Move Down** move a collection within the run it is drawn in — its
  group, or the pinned block.

> Group names match regardless of capitalisation. *Samples from Mars* beside
> *Samples From Mars* would give two headings that look identical, each holding
> half of what you were looking for. The first spelling you used is the one that
> shows.

A collection with no group behaves exactly as before, so a library that never
uses this looks unchanged.

Right-clicking **+ Folder** holds three things that are set once and then
forgotten:

- **Add subfolders as collections** — pick the folder whose children are your
  packs and each comes in as its own collection, filed under a group named after
  the folder you picked. In the KITS browser it is called **Batch import single
  folders** and opens on the last export folder, so a batch of fifty kits is
  exported and then imported in two steps. One level only; subfolders with no
  audio are skipped, and ones already added are left out.
- **Open last export folder** — where a batch export, an Explosion or a saved
  kit last wrote.
- **Set / clear start folder** — every browse dialog opens there.

### Auditioning & using samples (right panel)

- **Filter by filename** narrows the list. **Flat list** drops the folder
  grouping and shows every sample in one run — useful once a tag filter has cut
  the collection down to a handful spread over many folders. **Folders** puts
  the grouping back, with **Expand / Collapse** for the headers. The folders you
  opened stay open while you filter and sort.

  A folder may hold your whole collection. Reading tens of thousands of samples
  takes a moment, more on a slow or a network drive, and the list says how far
  it is. You can go on working meanwhile.
- **Sort** — the button showing **A–Z** (or **Z–A**, **Short–Long**,
  **Long–Short**) orders the list by **Name** or by **Length**, either
  direction. It is labelled with the order you are looking at rather than with
  the word "Sort", so the row tells you how the list is arranged without being
  opened. Folder headers follow the same order as the names inside them.

  Numbers in names are read as numbers: *Kick 2* comes before *Kick 10*, and
  *909* sits after *808*. Sorted alphabetically, 10 lands in the middle of the
  ones and the sort looks broken.

  Sorting by **Length** reads the lengths one file at a time while you work —
  measuring a large pack in one go would freeze the window. By folder, only the
  folders you open are read, the ones in view first; in a **Flat list** it is
  every sample, which can take minutes for a big library on an external drive.
  Files not measured yet wait at the end of the list, in either direction,
  rather than pretending to be the shortest. Every length is read once and then
  kept. Hover the button to see whether it is still reading.

> **The sort is for the list only.** Seeds pick samples by their position in the
> scan order, so the sorted list is a copy kept on the side. If it were not, the
> same seed over the same pack would build a different kit depending on how you
> had the browser sorted — on your machine and on someone else's, with nothing
> on screen to explain the difference. **Export filtered as kit** does follow the
> sort, because pad 1 should be the row at the top.
- Preview with **Audition** / **Stop**, a **volume** slider, and an **Auto**
  toggle that plays a sample the moment you click it (double-click always
  plays).
- **Walk the list from the keyboard**: arrows step one at a time, **Page Up /
  Down** move by a screenful, **Home / End** jump to the ends. With **Auto** on,
  each one plays as you land on it, and the selection stays centred so you can
  see what is coming rather than reading it off the bottom edge. The arrows go
  back to the text field whenever you are typing in one.
- Right-click a sample to load it on the **selected track**, drop it into a
  specific **rack slot**, or **Show in Explorer**.
- **Drag** a sample onto a REAPER track or one of the pads to load it there.
- **Alt+drag** starts a real file drag instead, the kind the operating system
  handles — so the sample can be dropped into *any* sampler that accepts files
  (Kontakt, Battery, whatever you use), or into another program entirely. This
  one needs the **TK Native Helper** extension, installed separately through
  ReaPack; everything else works without it.

### Sample analysis & tags

Kit Maker can measure what a sample actually *sounds* like and tag it — its
frequency band, how sharp its attack is, how long it rings out, and whether it
is noise or pitched.

Analysis never starts on its own. One **Analyse** button in the control row,
beside the sort button, measures the selected collection:

- The label says where you are: **Analyse** with how far it has got, **Stop**
  while it is running, and **Analysed** with the count once the collection is
  done. Progress is drawn along the foot of the button while a job runs and is
  gone as soon as it ends.
- It runs in the background while you keep browsing, **pauses entirely while
  REAPER is recording** and eases off during playback.
- **Stop** at any moment — every sample measured so far is kept, and pressing
  Analyse again simply carries on with what is left.
- Results are cached per file, so a pack is only ever measured once.
  **Right-click** the button for *Re-analyse this collection*, *Re-analyse
  changed files* and *Clear analysis cache*. Once everything is measured a
  plain click opens the same menu, since there is nothing left to start.
- The button stays put in the **Heatmap** view, where the sort and folder
  buttons do not — the heatmap is built out of measured samples and shows
  nothing without them.
- Hover it to see how long each sample took, so you can tell a slow drive or
  format from a fast one.

*Re-analyse changed files* compares every sample with the file on disk and only
re-measures the ones that were edited or replaced. The sample you click on is
checked the same way, so a file you just re-rendered shows its new figures
rather than yesterday's.

The sample you click on is always measured immediately, so the **tags panel**
below the list fills in as you browse. It shows the labels as chips, the
spectrum across the seven bands (SUB → AIR), and where the sample sits on each
axis. Hover the panel for the raw numbers behind the labels. **Hide details**, at
the end of the line under it, folds the panel away and gives its height to the
list; **Show details** brings it back.

### Filtering by tag

Next to the filename box sits **Tags**, which narrows the list by what the
samples sound like. Only the tags actually present in the collection are
offered, each with a count — a pack of kicks will not offer you AIR, and the
counts already take your other choices into account, so a chip showing 12
really does leave 12 when you click it.

Within an axis the tags are **or**'d (SUB *or* LOW); across axes they are
**and**'ed (SUB/LOW *and* SHORT). Tag filters are not remembered between
sessions — a forgotten filter hiding most of your pack is a bad way to start.

**Category** and **Source** are the exceptions: both are read off the path
rather than the audio, so they work on a pack you have not analysed yet.
Category is also the one axis where a sample can hold several labels at once —
an open hi-hat is a hi-hat too, so **Hihat** returns the open and closed ones
alike while **Open hihat** returns just the open. Its counts therefore add up to
more than the number of files.

The seventeen categories are **Kick · Snare · Hihat · Open hihat · Closed hihat
· Clap · Rim · Tom · Crash · Ride · Cymbal · Perc · Shaker · 808 · Bass · Vocal
· FX**, matched on the usual naming conventions (`BD`, `kik`, `OHH`, `CHH`,
`vox`, …). Anything the rules do not recognise is gathered under
**Uncategorised** at the end of the list — worth a look now and then, because
those same files will not respond to a Builder slot filter or an Explosion
pattern either.

**Channels** splits the collection into **MONO** and **STEREO**. Useful when
you are building for hardware: plenty of samplers and grooveboxes either refuse
a stereo file or sum it to mono, and summing is where the phase problems come
from. This one needed no new analysis — the channel count has always been
measured, since it decides whether the Space axis reports anything at all.

Every other tag needs a measurement, so while one of those is selected the
unanalysed samples drop out of the list — the popup says how many.

> Source only recognises words that describe material rather than decorate a
> name — `acoustic`, `foley`, `808`, `LinnDrum`, Ludwig — so a kit called
> *Wooden Field Machine* is not mistaken for a room recording. The filename is
> read first and wins; if the word was only in a folder name the tag shows as
> `ACOUSTIC?` in the tags panel, because that is a guess about the pack rather
> than about the sample.

> **Category reads the filename first.** The folder only counts when the
> filename names nothing at all — so `Kicks/001.wav` is a kick, while a folder
> called *WA Snares & Claps* no longer makes every file in it answer to both.
> A file that names itself is described by its own name. Plural folders count
> as their singular, so *Claps* and *Rims* answer Clap and Rim. The Builder's
> slot filter uses the same rules, so a facet count and what a slot actually
> picks cannot drift apart. A custom keyword still searches the whole path,
> because what a keyword looks for is often only there.

> **Filter here, weight there.** This is a real filter: ask for the noise hats
> and you get the noise hats. The **Character** setting in Explosion and Builder
> does the opposite on the same axes — it weights the pool instead of narrowing
> it, so a batch of kits keeps its variety. Searching and generating want
> different things; see *Character* under Explosion.

> **What is measured, and how far to trust it** — frequency band, transient and
> decay are direct measurements. Noise-vs-pitched is reliable, the finer
> DEFINED/CHROMATIC split is a judgement call. Dry/room/hall/wet only appears
> for **stereo** samples: on mono material there is nothing to tell a room apart
> from a naturally long tail, so Kit Maker says nothing rather than guessing.
> Texture (clean/warm/crunchy/filthy) is not measured yet.

### The heatmap

The **Heatmap** button next to the filter box swaps the file list for a grid:
instead of names, you see where your samples actually sit. **File list** puts
the names back.

Two measured axes span the grid and the third becomes a weighting slider
underneath; the two dropdowns pick which is which, from Frequency, Decay and
Transient. The grid runs **4×4 by default to match the pad layout**; the slider
beside the axis pickers takes it up to 8×8 for a finer look.

- The grid shows whatever the list is showing, so the **Tags** filter narrows it
  too — pick Kick there and the grid is a kick grid.
- Cell brightness is how much material sits there, weighted by the slider.
  Moving the slider re-shades the grid — it never removes samples from it, and
  **Focus** sets how sharply that weighting falls off.
- **Click** a cell to hear a sample from that region, **right-click** for the
  usual load/show options.
- Keep clicking the same cell to **walk through it**: you get its best match for
  the slider first, then the next, and so on through the whole cell without
  hearing a repeat. **Shift-click** steps back the other way; both wrap around,
  so you can always get back to the one you liked. Clicking another cell — or
  moving the slider — starts a fresh walk. The weighting still decides the
  order, so what you hear on the first click is unchanged.
- The cell you last played is ringed and reads **12/33** — where you are in that
  walk, out of how many samples the cell holds. On small tiles only the ring and
  the plain count fit; hover for the position and the filename.

> **The axes rescale to your selection.** Narrow to kicks and the frequency axis
> zooms in on the range those kicks actually occupy, so they spread over the
> whole grid instead of piling into one column. It means the axis ends read
> "the lowest and highest in *this* selection", not absolute values — which is
> what makes the grid useful for comparing samples of the same kind.

#### Make rack

At **4×4** the grid *is* a pad layout, so **Make rack** turns it into a kit in
one press: one sample per cell, pad 1 from the bottom-left cell through pad 16
at the top-right. With frequency across and decay up, that means pad 1 is the
darkest and shortest sound and pad 16 the brightest and longest, with the whole
range covered in between.

- Choose **Fill the selected rack** (the rack whose track is selected in REAPER)
  or **Create a new rack**. Filling replaces what a pad holds and never grows
  the rack; if you want a full sixteen, create a new one.
- **Export as a kit folder…** does the same picking but writes the samples to
  disk instead — copied and renamed, like any other Kit Maker export.
- Empty cells leave their pad empty — if your pack has nothing in a corner, the
  kit shows it.
- **Re-roll** keeps the layout and draws different samples: every pad holds on
  to its corner of the sound space. Press it until the contents suit you.
- The weighting slider applies to the picks too, so "spread the spectrum, but
  all punchy" is a single action.

#### A cell as a Builder pool

Right-click a cell → **Add cell as Builder Pool**. The samples in that cell
become a pool and the Builder opens. Link a slot to it and that slot draws only
from that corner of the sound space — so "this pad gets something short and
bright, whatever else the kit does" is a thing you can state once and keep.

This is the only pool that is a fixed list of files rather than a folder: what
selects the samples is how they measure, not where they live. So it behaves a
little differently, on purpose:

- It has no folder list and no **Scan** — there is nothing to rescan it from.
- The list is stored *inside* a preset instead of being rebuilt on load, unlike
  every other pool.
- It is a snapshot. Re-analysing or adding samples does not change it; make a
  new one from the cell if you want the pack's current contents.

The name comes from where the cell sits — *Sub Legato*, *Air Short*, *Middle* —
and is yours to rename in the Builder.

#### Show kit

The other direction: **Show kit** marks where the selected rack's pads sit in
this pack. Each pad's number appears in the cell its sample falls into.

The axes deliberately stay on the *collection's* scale rather than fitting
themselves to the kit — a kit rescaled to its own range fills the grid no matter
what, and would hide the very thing you are looking for. Four percussion pads
bunched in one cell is why a kit sounds flat; an empty stretch of grid is what
it is missing. Click there to hear what would fill the gap.

> **Only meaningful on the collection the kit draws from.** Because the axes are
> scaled to what is on screen, a rack from somewhere else is measured with the
> wrong yardstick: its pads pile up against the edges and "clustered" stops
> meaning anything. Kit Maker says so in that case rather than letting it read
> as a finding. Pads that had to be pushed in from outside the range are drawn
> dimmed.

Right-click the button to re-read the rack after changing it. Samples the rack
uses that were never analysed are measured on the spot — sixteen files is a
moment's work.

### Slicing a loop across the pads

Select a sample and press **Slice**, beside Audition and Stop, or right-click it
and choose **Slice across the pads**. The sample column on the Machine page has
that in its menu too. The slicer opens along the bottom of the Library; the list
stays above it, so you can go through your loops with the slicer open. In a low
window it takes the whole page, and the arrows in its corner walk through the
list.

- **Click** a slice to hear it.
- **Drag a line** to move that cut. When you let go you hear what it cuts now.
- **Double-click** to add a cut, or on a line to take it away. **Reset** brings
  back the ones you started with.
- **Drag a slice** onto a pad to put just that one there.
- **On this kit** puts the slices on the pads of the kit you have, in place of
  what is there. The pads they go on get the settings of a new pad, so the slices
  played in a row sound like the loop. One undo puts everything back.
- **New kit** makes a kit of them and leaves the one you have alone.

**Nothing is written to disk.** Every pad gets the same file and its own start
and end. That makes it instant, and the cuts can still be moved afterwards, on
the waveform of a pad on the Machine page.

Four ways to cut:

| Mode | When |
|------|------|
| **Transients** | Find the hits and cut in front of each one. For anything played rather than programmed. |
| **Cues** | The file carries its own cuts. Only there when it does, and then chosen by itself. |
| **Equal parts** | 2-64 equal pieces, whatever the length of the loop. |
| **Bars** | Say how many bars and how fine a grid; the length is put back in. |

With **Transients**, **Sensitivity** decides how soft a hit may be and still
count. **Shift** moves all the cuts together, and is often worth a few
milliseconds to the left: a hit is only found once it has risen.

**Bars** also says which tempo your number of bars means. Call a four-second loop
four bars and it reads 240 BPM, in the colour of a warning: the loop is probably
one bar, or it has silence on the end.

The numbers on the waveform are the pads the slices go to. A long loop has more
slices than a kit has pads: you then see sixteen at a time, and the two arrows
beside **1-16 of 64** go to the others. What you see is what goes on the pads.

> **Cue points are what make a stitched kit work.** A stitched file is sixteen
> one-shots end to end, and they are not the same length — a 400 ms kick beside
> an 80 ms hat. Cut into sixteen equal parts, not one boundary lands right and
> every pad plays the tail of one sound and the head of the next. Those
> boundaries are written into the file, so a kit Kit Maker stitched slices back
> apart exactly, with each pad named after the cue it came from.

### Sending a collection onward

- From a **PACKS** collection (or its right-click menu): **Use for
  Explosion** sets it as the Explosion source, or **Add as Builder Pool**
  creates a pool from it and opens the Builder on it, ready to rename.
  **Add as Builder Pool (stay here)** does the same without the tab change,
  for adding several in a row.
- **Add N filtered samples as Builder Pool**, on a folder header or on the open
  collection, takes only what the list is showing. A folder of ten snares, ten
  rims and ten claps filtered to "clap" gives you the ten claps, not the thirty.
  It is a fixed list saved with the preset and does not rescan — a rescan would
  put the other twenty back. Offered only while a filter is actually on.
- From a **KITS** collection: **Make a kit, a track for every pad** builds a
  ready-to-play kit in REAPER, mapped from note 36 up. A stitched WAV in the
  folder is left out — it is the whole kit in one file, not a pad sound.
- **Make a kit on one track** does the same on a single track. REAPER 7 only.
  What plays it is your choice; see *What plays the pads* under **Machine**.
- **Export … samples as a kit folder…** (right-click the collection you have
  open) copies what the file list is showing into a new kit folder, numbered and
  renamed like any other Kit Maker export. The filters *are* the selection:
  narrow a 213-sample pack with the tag filter and the filename box until the
  list holds the twelve you want, then export those twelve. The menu item names
  the count, so you can see what you are about to write.

  It only offers itself on the collection currently open, because that is the
  one the filters apply to. Notes are handed out from 36 upward; past 92 samples
  there are none left, so the note is left out of the filenames rather than
  repeated.
- Moved your samples? Missing folders show a **Relink** / **Auto relink**
  button; remembered locations relink future racks automatically.

---

## 4. Explosion

*The fastest route: point at a folder, hit Detonate, get a kit.*

The page shows everything at once, in four cards, with a bar at the foot:

- **Samples** — the folder to pick from, whether to use everything, only loops
  or only one-shots, and whether to **include subfolders**. The number found is
  at the top right.
- **Slots** — how many (1–128), the **first note** (the note range is shown at
  the top right), and the **pattern** *(optional)*: what kind of sample lands in
  each slot.
- **Lean the pick** *(optional)* — which way the random pick leans: character
  and length.
- **Names and files** *(optional)* — the **kit name** (empty = random) with
  **Generate** to make one up, built around a **start word** if you give it one;
  a word to put **in the filename** of every copied sample; and the stitched WAV.
- **The bar at the foot** — where to **save** the kit, the **seed**, and
  **Detonate**. The bar says what is still missing before you can press it. A
  result popup reports what was copied, with an **Open folder** button.

In a narrow window the cards stand below each other and scroll; the bar stays.

### Options worth knowing

| Control | What it does |
|---------|--------------|
| **Pattern** | Comma-separated categories or keywords (e.g. `Kick, Snare, Hihat, Clap`) assigned to slots in order and repeated to fill them all. Empty = any sample; unknown words match as "filename contains". The **+** button inserts known categories. |
| **Start word + Generate** | Type an optional start word, then **Generate** to auto-name the kit (leave the seed empty for a fully random name). |
| **Stitched WAV + cues** | Also joins every sample into one WAV with an embedded cue point per slice — ready for slicers. WAV sources only; other formats are skipped. |
| **Longest** | Samples longer than this are never picked (and stay out of the stitched WAV). 0 = no limit. |
| **Seed** | The number the random pick starts from. See below. |
| **Character** | Leans the pick towards a sound — dark, punchy, short — on the axes measured by the analyser. See below. |

### Seeds — rebuilding a kit, and sharing one

A computer's randomness is a fixed sequence; the **seed** is only where you
start reading it. Start at the same place and you get the same kit.

Every detonate runs on a seed, and the one it used is left in the field
afterwards. So the kit you liked and pressed past is never gone — untick **New
each time** and press again to get it back.

More usefully, it travels. The same seed over the same samples builds the same
kit on anyone's machine, so a good combination can be shared as a number rather
than as a folder of files.

That last part only holds if the samples really are the same, which is what the
**pack** code beside the seed is for. It counts the files and reads their names.
Two people whose codes match will get the same kit from the same seed; if the
codes differ, one of you has an extra sample or a renamed one, and the seed will
build something else — correctly, but not what was meant.

Some fine print worth knowing:

- Kits in a batch are seeded consecutively, so kit 34 of seed 84213 is simply
  seed 84246 — one kit, shareable on its own.
- **Generate** stays random on every press; it is a button you press
  until you like the answer. The name a *detonate* generates does follow the
  seed, so the same seed gives the same kit under the same name.
- Changing anything else — the slot pattern, the character bias, the max length
  — changes the kit too. The seed reproduces a roll of the dice, not a recipe.
- The **Builder** has the same thing, in its own bar. There the seed sits
  on the kit definition rather than on the dialog, so a **preset carries its
  seed**: a saved Builder setup and its seed rebuild the same kits together.
  It reproduces more, too — the pools, the slots and the bias, not only the
  picks.
- Switch on the **Sources log** and the exported kit carries its own recipe:
  the log opens with the seed and the pack code. The sample paths further down
  only mean anything on the machine that made the kit; those two lines are the
  part that travels.

### Character

Explosion and Builder can steer the random pick towards a *kind* of sound
instead of picking flat random. Three axes, each with a direction and a
strength: **Frequency** (SUB → AIR), **Decay** (SHORT → LEGATO) and
**Transient** (SOFT → IMPACT).

The crucial part: this **weights** the pool, it does not filter it. Ask for
dark and punchy and a batch of 50 kits still gives you 50 different kits — they
just all lean the same way. Nothing is ever ruled out, so you keep the happy
accidents.

- **Focus** sets how hard to lean. 0 leaves the pool untouched; 1 all but
  ignores anything off the mark.
- Samples that have not been analysed count as *average* on every axis: they
  stay in the running but are not favoured. Analyse the pack in the Browser
  first to get the full effect — the panel tells you how many are measured.
- In the Builder, individual slots can override the kit-wide setting through
  the **Char** column ("whole kit dark, but this one hat short and sharp").

---

## 5. Builder

*Full control: define pools and slots yourself, then batch-export.*

Start from **Fresh start** or load a preset. The page has two tabs: **Pools and
slots**, side by side, and **Names and picking** for what the files are called
and which way the pick leans. The bar at the foot, with the folder, the number
of kits, the seed and **Batch export**, is there on both.

### Presets

The **Presets…** button sits at the top right, with the name of the preset you
are in beside it — saving and loading is a file operation rather than a step in
building a kit.

- **Save** (type a name) stores the current pools + slots; **Update**
  overwrites a listed one.
- **Load** restores a preset; **Delete** removes it. Presets also appear on the
  empty-start screen.

### Undo

**Ctrl+Z**, or the **Undo** button at the top, puts back what the last change
replaced. It covers the handful of actions that take your work away in one go:

- deleting a pool
- building slots from a pattern
- the quick 128-slot layout
- loading a preset over what you had
- deleting a preset — the file is written back exactly as it was

The button appears beside **Presets…** only when there is something to undo, and
it names what that is — so you are not guessing whether it means the pool you
just deleted or the slots you replaced before that. The last eight changes are
kept.

Editing a field is *not* undoable — retyping an alias is not the mistake this is
for. It exists for the step you immediately regretted.

### Pools

With more than one pool there is a **Collapse all** beside "+ Pool". A pool
opened out is a folder list and a handful of settings; the list scrolls on its
own, beside the slots.

A **pool** is a named group of one or more sample folders.

- **+ Pool**, then set the **Name**, **+ Add folder**(s) and toggle
  **Subfolders**. The arrows change the order of the folders.
- **Repeats**: *Allowed* (samples may be reused) or *Use up* (no repeats until
  the pool is exhausted, then reshuffle).
- **Use**: everything, only loops or only one-shots.
- **Favour a folder**, with two or more folders: draw more often from one of
  them and the ones above or below it in the list.
- **Scan** counts available samples. Missing folders can be **Relink**ed in
  place.

### Slots

Each row is one sound in the kit. Build the table with **+ Slot** / **+ 16
slots**; **Renumber notes** numbers them upward from note 36 (C2).

**From pattern…** is the quick route: type `Kick, Snare, Hihat, Clap`, set how
many slots you want, and every slot comes out with its filter already set — and
with the pool whose **name matches the word**, so pools called Kick / Snare /
Hihat wire themselves up. A pool named `Snares` still answers to `Snare`. The
popup shows which pool each word found before you commit, and it replaces the
slots you have.

**Presets** in that popup holds the same ready-made patterns Explosion offers —
*Classic 4*, *Drum machine 16*, and so on — plus your own. Save a pattern on
either page and it turns up on the other.

| Column | Meaning |
|--------|---------|
| **#** | Slot number / order. |
| **Pool** | Which pool this slot draws from. Orange **(no pool)** = link one before exporting. |
| **Note / Pad** | MIDI note and pad number for the slot. |
| **Filter** | Restrict this slot to a category or a custom keyword; a live count shows how many pool samples match (red = none match). |
| **Char** | Optional per-slot character override; blank means the slot follows the kit-wide setting on the second tab. |
| **Lock** | Pin one exact file so that slot always uses it instead of a random pick. |

**Quick layout…** (next to the slot buttons) fills a full keyboard in one go:
white keys alternate between **pool A / B**, black keys all use **one pool**
(e.g. Kick / Snare / Hi-hat). It **replaces** the slots you have, and says so
with the count before you press it.

### Names, picking and export

On the tab **Names and picking**:

- **Lean the pick** — character and length for the whole kit. **Sweep over
  batch** goes from short to long samples over the kits of one run.
- **Kit names** — **Kit name** (empty = random) and a **Start word** +
  **Generate** helper.
- **Files** — number style, note notation, the separator, and whether to include
  the pool's name, with the resulting filename under it.

In the bar at the foot:

- **Save in** — where the kits are written.
- **Number of kits** (1–200) to make many variations in one run.
- **Seed** — the number the picks start from, with the pack code beside it.
  See *Seeds* under Explosion; it works the same here, and a preset saves it.

Also on the second tab:

- Optional logs: **MIDI log**, **Sources log**, **Used-samples log** (avoids
  repeats across sessions), plus **Stitched WAV + cues** and **Longest**,
  the length limit.
- **Cue file only** sits beside the stitch: keep the stitched WAV and its cue
  sheet, and delete the one-shots that went into it. A kit meant for a slicer is
  one file, and the sixteen copies beside it are the same audio twice. It
  removes only what the stitcher reported taking in — anything it skipped, an
  mp3 or a sample past the length limit, is kept and named in the result, so a
  sample that is not in the stitched WAV is never the one deleted. The MIDI log is written in REAPER's note-name format (`36 Kick`),
  so it can be loaded in the MIDI editor under *File → Note names* — or read as
  a plain list of what sits on which note.
- A line beside the button reports readiness — *"16 slots, all linked to a
  pool"*, or a warning naming how many have no pool, since those stay empty.
- **Batch export** runs with a progress bar; each kit is its own subfolder of
  copied, renamed samples.

---

## 6. Kits in the project

### Kits on one track

A kit can be a folder with a track for every pad, or **one** track that holds
all of them: in the drum engine, or, with RS5k, as samplers inside a single FX
container. Sixteen tracks become one, which is the point: a project with a dozen
kits in it stays readable.

Make one from the kit menu on the Machine page (**New empty kit**), or
right-click a kit collection in the Library and choose **Make a kit on one
track**.

Everything works on it: the pads, steps and Euclid, the export, Save
kit, relinking, and dragging a sample in. What one track cannot do:

| | |
|---|---|
| **Record arm per pad** | One track, one arm. |
| **A colour per pad** | Likewise. |
| **Per-pad insert FX, sends, stems** | Everything shares the track's chain and its output. Per-pad volume and pan still work — those are the pad's own. |

Two things worth knowing:

- Dragging a sample onto the rack **track** lands it on the first empty pad,
  because a track cannot say which of sixteen you meant. Drop onto a pad in
  Kit Maker to choose.
- Dragging a file from Explorer onto the track is REAPER's own drop, and REAPER
  puts its sampler at the end of the chain — outside the rack. Kit Maker says so
  rather than renaming the rack after it. Use the Library or the pads.

REAPER 7 only.

### Missing samples

When a kit comes into view whose samples moved, or whose drive letter changed,
Kit Maker offers to find them: pick the new folder once and later kits are put
right by themselves. **Find missing samples** in the kit menu looks again.

### Note names

The notes of a kit are called after its pads, so the piano roll of the MIDI
editor reads **Kick** rather than C2. Put another sample on a pad or give it
another name, and the note follows. With **Auto name on the pads** on, the notes
get those short names too. A pad without a sample has no name.

A name you type in the MIDI editor yourself stays as it is. Clear it there, and
the note is called after the pad again.

### Copies and track templates

A copy of a kit is a kit of its own. Duplicate its track, paste it, or save the
kit as a track template and insert that as often as you like: every copy has its
own pads, sound and pattern, and is in the list of kits at the top. For a kit
with a track per pad, take the folder with all its tracks.

The first time a copy plays, or the kit it came from, Kit Maker gives the copy a
number of its own, so that Play starts one kit and not all of them. That is a
point in REAPER's undo.

### Small tracks for the pads

A kit with a track per pad takes a lot of room in REAPER. **Small tracks for the
pads**, behind the sliders button, makes those tracks low, in the kits of this
project and in the ones you make from then on. The folder and the track with the
drum engine, where the MIDI goes, keep their height. Off by default. Switch it
off and the tracks go back; one you gave another height yourself stays like that.

**Hide the tracks of the pads**, below it, goes further: they are gone from
REAPER's track list and mixer, and so are the tracks that Kit Maker made for pads
of a kit on one track. They go on playing, and **FX** on a pad still opens their
effects. Switch it off and they are back; tracks you hid yourself stay hidden.
Kits that play through RS5k keep their tracks, because the notes are on them.

### Save kit

**Save**, beside the name of the kit, writes the rack out as a kit folder: the samples, the cover, and
the MIDI and sources logs. Pick the destination once and it is remembered.

Files are numbered by pad. A number this kit put on last time is taken off
first, so saving a kit twice does not give you `010_010_Cymbal`, and a sample
brought in from another kit does not land as `010_013_Cymbal`. Only a number
that could have been one of ours: slots run 1 to 16, so `808_kick` keeps its
808 and `909_snare` its 909.

Pads that play only part of their file — anything the slicer made,
or trimmed by hand afterwards — are written out as that part, not as the whole
file. Inside REAPER a slice is two numbers on the pad and costs nothing, but a kit
folder has nowhere to put them: whatever loads it next sees files. Without this
a break chopped across sixteen pads would export as sixteen copies of the whole
break, correct in the project it came from and wrong everywhere else.

The audio is not re-encoded. The frames are copied out and the original format
header is written back unchanged, so bit depth, sample rate and channel count
come through exactly as they were.

> **Only WAV can be trimmed.** Trimming an mp3 or a flac would mean decoding and
> re-encoding it. Those are copied whole instead, and Save kit tells you which
> pads that happened to — in the exported kit they will play more than they do
> on the rack.

The **Sources log** records the trim for each pad: how long the slice is, where
in the original it starts, and how long the original was. That is what lets you
find your way back to the source file later.

---

## 7. Good to know

- Exports always **copy** samples — your originals are never modified.
- Explosion, Builder and the Browser all fill the same kit structures and share
  one export engine, so a kit made one way behaves the same everywhere.
- Both sequencers store their patterns on the kit track itself, so each rack
  carries its own sequences.
- Your Library folders, presets, logs, the pattern library and the analysis cache live under
  `.../REAPER/TK_Kit_Maker/` alongside the script's data.
- Analysis is stored per file path, so the same sample is only ever measured
  once no matter how many collections point at it.

---

*Kit Maker — by TK & Flurmechanik · part of TK Scripts for REAPER*
