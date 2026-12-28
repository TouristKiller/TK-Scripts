![TK Theme Pro](images/banner.png)

# TK Theme Pro (beta)

A REAPER theme in the look of Studio Pro, with its own tool bar, Start page, Scratch Pad,
Quantize panel and a settings window. Made by TouristKiller. Not affiliated with Fender or PreSonus.

![TK Theme Pro](images/overview.png)

## Install

1. In ReaPack, add the TK Scripts repository if you don't have it yet:
   `https://raw.githubusercontent.com/TouristKiller/TK-Scripts/master/index.xml`
2. Install **TK Theme Pro** (category *TK Theme Pro*).
3. Choose the theme: *Options > Themes > TK Theme Pro*.
4. Click the gear in the transport, or run the action *Script: TK_Theme_Pro_Settings.lua*.
   From there you can show the tool bar, set the Studio Pro layout and change the look.

## What is in it

- **Theme**: track panel, mixer and transport rebuilt after the original, with real faders for
  volume and pan. Optional: inserts and sends under or at the right of the track controls.
- **Mixer**: drag the dark bar above the pan for higher faders, and the one above the sends for
  more or less room for them.
- **Tool bar** (its own window, docks on top): arrow, range, split, eraser, pencil, mute, bend and
  listen tools, quantize, snap, follow and zoom, the Scratch Pad and more. Right-click a key for
  more options.
- **The arrangement as in Studio Pro** (Settings > Workspace; one key sets it, the same key puts it back):
  a strip above the tracks with options, automation, ruler, Marker and Arranger track, a menu for which tracks are shown (with views of your own) and a
  plus (in the place of REAPER's main toolbar); a strip below them with all mutes, solos and effects off
  and back on, and the height of the tracks; names inside the items, only bars in the ruler, the master
  on the right (REAPER keeps these last two with each project). New sections (Intro, Verse, Chorus...)
  at the edit cursor from the plus of the Arranger track.
- **Your own buttons** in the tool bar: right-click on an empty place in it, *Add a button...*, and pick any
  action or script. With a text or one of REAPER's toolbar icons. Drag them in the order you like and
  choose where their box stands. Boxes you don't use can be hidden there too.
- **Start page**: recent projects, projects and templates, details and notes of a project,
  audio and MIDI setup, settings and help.
- **Scratch Pad**: try out ideas next to the arrangement; each pad has its own loop.
- **Settings** in tabs: Tracks, Transport, Workspace, Shortcuts and Appearance.
- **Studio Pro's shortcuts**, if you want them (Settings > Shortcuts): 112 keys in a list of their own.
  Your own shortcuts are not changed and come back at once when you switch it off. Restart REAPER
  once after switching it on for the first time.
- **Quantize panel**, **Studio Pro layout** (and back to your own layout).
- **Back to normal REAPER** (Settings > Workspace): going back to another theme? One key switches off everything
  Pro has on outside the theme. Then choose your theme while that window is still open.
- **Appearance**: hue, saturation, luminance and contrast, dark and light. The arrangement has its own
  luminance and contrast, and takes as much of the colour as you like.
- **Your own actions in the transport** (Settings > Transport): another action or script behind the
  theme's own keys (mixer, markers, undo, metronome...), and up to three buttons of your own with
  an icon of the theme, lit while their action is on. Play, stop, pause, record and repeat are
  REAPER's own and stay as they are.
- With TK Theme Bit installed, two keys of the transport open and close its panels, in Studio Pro's
  layout: the i key the **Inspector**, the channel key the **Channel Overview** (Devices). The folder
  key can open TK Media Browser or TK Workbench when those are installed.

![Start page](images/start.png) ![Settings](images/settings.png)

## Needs

- REAPER 7
- **ReaImGui** and **js_ReaScriptAPI** (both through ReaPack, ReaTeam Extensions)
- Optional: **TK Theme Bit** (same repository) for the Channel Overview, the Inspector and the clip
  launcher. Everything else works without it
- Recommended: **SWS** (some snap options, opening web pages and folders)
- REAPER's menu bar in the theme's colours: **TK Native Helper 1.1.0+** (Windows only)

## Known limitations (beta)

- Tested on Windows only. Mac and Linux should load the theme, but the scripts are untested there.
- With the mouse over the inserts or sends of the track panel the wheel (or trackpad) may not scroll
  the tracks: REAPER uses it for the controls there. Tick *Ignore mousewheel on all track control panel
  controls* in Preferences > Editing Behavior > Mouse.
- The transport keys light up for what is on (mixer, metronome, ...) through a small script.
  Turn on *Also when this window is closed* in the settings to have it start with REAPER.
- After an update of the scripts, restart REAPER: a script that runs in the background keeps its
  old code until then.
- A theme cannot see if a track is MIDI, mono or stereo: every track gets the same icon.
- The split between inserts and sends and the height of the faders are the same for all mixer strips.
- The meter's dB scale is REAPER's, evenly spaced; it does not run along with the fader's.
- The strips at the track list are drawn over REAPER's own windows (js_ReaScriptAPI). In a narrow track panel
  the one above leaves out some of its keys.
- The Scratch Pad plays with its own play key, not with REAPER's transport.
- No snap to zero crossings and no groove quantize: REAPER has no such snap.
- The shortcuts are for REAPER's main window; the MIDI editor keeps its own. Studio Pro keys that
  REAPER has nothing for are left out. While they are on, a key that is not in the list does what it
  does in REAPER as it comes.
- With the Studio Pro layout a docker you have on the right can end up next to the tool bar (REAPER's
  docker order).
- At 150 % and more the left block of the tool bar drops out when the bar is too narrow.

Feedback is welcome in the forum thread.
