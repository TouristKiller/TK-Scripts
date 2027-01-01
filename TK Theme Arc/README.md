![TK Theme Arc](images/banner.png)

# TK Theme Arc (beta)

A dark theme for REAPER 7 with the meters on top in the mixer. Flat and calm, with arcs for pan,
trim and folders. Made by TouristKiller.

![TK Theme Arc](images/overview.png)

## Is it for you?

Arc is not for everyone, and it doesn't try to be.

- **The mixer likes room.** It is designed to fill a screen, for example a second monitor. You don't
  need one: docked it works too, and the strips leave parts out as the mixer gets lower. But you see
  it at its best when it is tall.
- **It looks a little different.** Solo, mute, pan and the folders have shapes of their own, so it may
  take a moment to get used to them.
- **It is kept as simple as possible.** Arc is pure WALTER, REAPER's own theme language. The only
  script is the settings window, and the theme works without it.

## Install

1. In ReaPack, add the TK Scripts repository if you don't have it yet
   (*Extensions > ReaPack > Import repositories*):
   `https://raw.githubusercontent.com/TouristKiller/TK-Scripts/master/index.xml`
2. Install **TK Theme Arc** (category *TK Theme Arc*).
3. Choose the theme: *Options > Themes > TK Theme Arc*.
4. Click the **arc** logo in the transport for the settings.
5. On Windows, switch on *Dark windows* there and restart REAPER. Without it the menu bar and
   REAPER's own windows stay light.

Without ReaPack: put `TK Theme Arc.ReaperThemeZip` in the folder `ColorThemes` of REAPER's resource
path, and `TK_Theme_Arc_Settings.lua` in `Scripts/TK Scripts/TK Theme Arc`. Load the script once in
the action list (*New action > Load ReaScript*). The logo finds the script only in that folder.

## What is in it

- **Mixer**: meters, gain, trim and input on top, then inserts and sends, pan, and the fader with its
  buttons. In a low mixer the parts make room one by one, and the fader stays.
- **Track panel**: more controls appear as a track gets higher.
- **FX parameters and embedded FX** in the track panel. In a wide panel they get a column of their own.
- **Folders**: an arc at the track number shows where a folder starts and ends. Click the number to
  change it.
- **Layouts**: *Compact* for the track panels and *Slim* for the mixer strips, next to the normal ones.
- **Sizes for 100%, 150% and 200%**, chosen by REAPER to suit your screen.
- **Transport** centred in its bar, with arcs at both ends.
- Toolbar, envelope lanes, MIDI editor, media explorer, routing and FX windows in the same style.

![Mixer](images/mixer.png)

![Track panel and arrange](images/arrange.png)

## Settings

![Settings](images/settings.png)

The settings window puts these options in one place:

- Compact track panels and slim mixer strips
- The track colour behind the faders, and in the track names
- A strip that separates the transport from the tracks
- Gamma, highlights, midtones, shadows, saturation and tint

The page *REAPER* has things around the theme. Arc works fine without them:

- FX inserts and sends shown or hidden on the track panels
- Inverted items: waveforms in the track colour on a grey, more transparent item. An update of the theme
  brings the normal items back
- REAPER's menu bar hidden, until REAPER starts again (Windows only, needs TK Native Helper 1.1.0 or
  newer from ReaPack)
- Dark windows for REAPER itself, in the colours of the theme (Windows only, after a restart)

## Needs

- REAPER 7. No extensions needed, except for hiding the menu bar.

## Good to know

- Arc uses the font **Bahnschrift**, which comes with Windows 10 and 11. On macOS and Linux your
  system picks another font, so names may be cut off a little sooner.
- Made and tested on Windows. Screenshots from macOS and Linux are very welcome.
- To fold folders in the mixer, switch on *Mixer: Clickable icon for folder tracks to show/hide
  children* in the action list.
- Before you go to another theme: switch off *Dark windows* in the settings if you don't want to keep
  those colours.

## For theme makers

`rtconfig.txt` in the theme is written to be read: one macro for each panel, named values at the top
and a guide at the start of the file. Arc started from the Default 7.0 theme by Cockos.
