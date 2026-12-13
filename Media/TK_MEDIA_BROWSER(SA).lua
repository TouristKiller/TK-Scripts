-- @description TK MEDIA BROWSER
-- @author TouristKiller
-- @version 1.4.5
-- @changelog:
--[[
v1.4.5:
+ New: other TK scripts can see which file is selected in the browser. TK Theme Bit 0.9.15 has an action that puts that sample into every sampler on the selected tracks, with the settings of each sampler kept

v1.4.4:
+ Fixed: renaming a folder or a saved search and clicking OK kept the old name; only Enter saved the name you typed. OK and Enter now do the same

v1.4.3:
+ New: Follow TK Theme (Settings > GUI Styling). The window, text, grid, button and accent colours come from the TK Theme you have loaded, and follow its look, accent and colour settings while the browser is open. Off by default.
+ Your own colours are kept: they come back when you turn it off, and presets and saved options keep holding your own values. The waveform colour stays your own choice.
+ Needs TK Theme, with its Settings window opened once. Without it the browser says so and keeps your own colours.

v1.4.2:
+ Fixed: in Tree view the arrow keys played the first transient of the file you had just left before the new one. Two things moved the selection at once - the browser's own arrow keys and ImGui's keyboard navigation - and for one frame the old file won it back. ImGui's keyboard navigation is now off, so the arrows no longer wander over the folder pane and the buttons either, and its blue focus frame no longer runs out of step with the selected row. Tree view got its own navigation instead: the arrows move over the folders and files you can see, never into a closed folder, and the tree scrolls along. Left closes a folder or goes to the folder above, Right opens a folder or goes into it, Enter opens and closes it. A file you clicked also no longer takes the selection back from Next or auto progress. Reported on the forum
+ Fixed: browsing a collection with the arrow keys carried on past its last file into the rest of the source folder, and from there into the next folder. The arrows walked the whole location while the list showed only the files in the chosen collections. Reported on the forum
+ Fixed: the oscilloscope stayed empty in a project without tracks. It read the audio through a temporary item on the project's first track; it now uses the waveform envelope the browser already caches for the Wave column and Normalize, so it no longer touches the project at all. Reported on the forum
+ Fixed: switching between Tree, Flat, Grouped and Compact view lost your place in a large list. The list now scrolls to the file you were on, and Tree view opens the folders down to it. Reported on the forum
+ Changed: the selected folder, view tab and Auto category are drawn in the same accent shade as a selected file, with black or white text, whichever reads. The full-strength accent with white text they had was hard to read on light hues such as green and yellow. Reported on the forum
+ New: Collapse all folders, with the button next to the view button, Shift+Left, or the right-click menu of a folder. In Tree view it closes every open folder, deeper ones included; in Grouped view it folds all folder headers of the location. Requested on the forum
+ New: in Tree view a file that is in a collection shows a dot after its name, one per collection group in that group's colour, so favourites stand out inside a folder without filtering. Hover the row for the collection names. Requested on the forum
+ New: the Collections row filters Tree view too. Only the files in the chosen collections are shown, and only the folders that hold them, each with the number of matching files - known straight from the collections, so a folder that was never opened is shown or hidden correctly as well. It used to filter only Flat, Grouped and Compact view

v1.4.1:
+ Fixed: dragging a sample to a TK Theme Bit sampler or Drum Machine pad put it in the arrange instead when the drag crossed the arrange on the way. A TK script that has a drop target under the mouse can now claim the drop, and the browser then leaves it to that script.
+ Fixed: crossing one of REAPER's own windows (Actions, Region Manager, a floating Mixer) or a TK script's window on the way no longer turns the drag into a Windows drag halfway, which made a docked TK window behind it miss the file. Plugin windows and other programs still get the Windows drag.

v1.4.0:
+ New: Normalize preview, the "norm" button on the transport row. Files from different packs no longer jump in level while you browse. Peak mode brings every file's loudest peak to a target (default -3 dBFS) and works straight away, because it reads the waveform the browser already caches. LUFS mode uses a file's stored LUFS reading and falls back to peak for files that were never analysed, since analysing means putting a temporary track in the project and clicking a file should never do that. The volume knob still works on top of it. Right-click the button for the mode and both targets; the tooltip shows the gain applied to the current file. Requested on the forum
+ Settings: Show Oscilloscope and Show Waveform checkboxes. The oscilloscope could already be hidden, but only with the small toggle at the end of the transport row, which few people found. With the waveform switched off, the file list takes its space in both layouts. Requested on the forum
+ Selection: Shift+click now selects a range, the way it does in every other browser, and Ctrl+A selects every file in view. Inserting moved to a double-click or Alt+click; Settings has a switch to turn double-click insert off. A range follows the order on screen, so in Grouped view it skips closed folders and in Tree view it follows the open branches. Tree view supports multi-selection now as well. Requested on the forum
+ Selection: inserting several files at once. Alt+click on a file that is part of a multi-selection inserts the whole selection end to end on the selected track, starting at the edit cursor and in the order of the list. The right-click menu offers that as well, plus "on separate tracks", which gives each file a new track of its own, named after the file, below the selected one. Both are a single undo step, and the edit cursor ends up after the last inserted file so the next insert follows on. A double-click still inserts just the one file, because its first click has already cleared the selection. Requested on the forum
+ Selection: the file that was highlighted before a Ctrl- or Shift-click counts as part of the selection, and right-clicking a file outside the selection acts on that file only, rather than on a selection somewhere else in the list
+ New: a row of your collections above the file list. A collection already works as a free-form label a file can carry any number of, so rather than adding a tag system as a third way of labelling files next to the automatic categories and the collections, the collections themselves are made quicker to use. Click one to show only the files in it, or Ctrl+click to combine several. Right-click one to add the selected files to it or remove them, and + makes a new collection with the selected files in it. Each shows how many files in the list it holds, the collections of the current file are outlined, and the row folds away with its arrow or can be switched off in Settings. A file in Drums / Kick also counts as being in Drums. Requested on the forum
+ Transport: the minimum display time label ("off" / "1s") and the Auto Key badge are drawn in the same font and colours as auto, sync and tape below them. They used to be in two different styles, one of them hard to read. The oscilloscope toggle now follows the badge instead of landing on top of it, and the left pane can no longer be dragged narrower than the transport needs, so nothing on it gets cut off or overlaps. The transport measures that width itself, because it depends on the fonts and on the key Auto Key shows
+ Waveform: a selection can be dragged straight from the waveform onto a track, as in REAPER's Media Explorer, and only that section is inserted. Over a selection the cursor turns into a hand: press there and drag. Snapping to the grid, fixed lanes and Shift for a new lane all work as they do when dragging from the file list. A press that does not move still acts as a click (new selection, seek), and dragging outside the selection still makes a new one. The section is not passed to plugin windows or other scripts as a file, because they would receive the whole sample. Until then, a section could only be inserted by dragging the file from the list after selecting part of it. Requested on the forum
+ Search: typing in the search box no longer lags after every letter. Measured on a 15,000 file location, each letter cost two full filter passes of about 15 ms each: the search bar filtered the list and then the list filtered it again. On top of that, the browser copied the whole visible list on every frame, about 19 ms, whether you were typing or not. Now the text appears in the box at once and the list follows after a short pause in typing, at once on Enter or when you leave the box, and immediately when the box is cleared. The filter runs once and remembers the lower-cased folder names. A letter that only adds to the term searches the previous hits instead of the whole location, which takes under 2 ms. The list copy is only made again when the list itself changes. Tree view was the slowest of all, because it counted the matches per folder by walking the tree: the first search read every folder of the library from disk, and the counting was redone for every visible folder on every frame. Those counts now come from the location's file cache, in one pass per term that takes 5 to 60 ms on the same location, and they match a count taken straight from disk. Reported on the forum
+ Settings: Settings and Keyboard Shortcuts open in a window of their own, switched with two buttons at the top, instead of taking the place of the file list. Like the browser it has no standard title bar but its own header in the window colour, with the same red close dot, and the sliders have a fixed width so their labels fit without making the window very wide. In a narrow dock the settings page did not fit, so the dock had to be widened every time something needed changing. Now the browser keeps showing its files while you adjust it, so the effect of a setting is visible straight away. The window can float or be docked, and it remembers its size and position. Escape closes it, and while it has focus the arrow keys no longer move through the file list
+ New: Set Category in the file menu. When the automatic category guesses wrong it can be corrected by hand, for one file or for a whole selection at once, and Automatic puts it back. Corrections are stored per file in CACHE/category_overrides.json and apply everywhere the category is used: the column, sorting and the Auto view

v1.3.0:
+ Tree View: macOS AppleDouble metadata files whose names start with ._ are no longer shown or added by new scans, and are filtered from existing caches immediately
+ Sync: right-click the sync button to choose half-speed (/2), normal (1x) or double-speed (2x) tempo matching for previews and inserted media
+ Waveform: right-click the peak waveform and choose Reveal in Tree to return to the displayed file; the browser switches to Tree View, opens its parent folders and scrolls the file into view

v1.2.0:
+ New: a fourth view mode, Grouped, on the Tree / Flat / Compact button (T -> F -> G -> C). It is the flat list with a collapsible header per folder, so a location reads as an overview of what is in it and opens where you want it, instead of being scrolled through as one long list. Folders start collapsed, and which ones you opened is remembered per location. Requested by Heavy
+ Grouped: the header names the folder relative to the location and counts the files in it, so two folders that happen to share a name stay apart. That path is worked out from the file itself rather than read from what the scan stored, which means no library has to be scanned again for this
+ Grouped: the grouping is worked out once per change and then cached, and which folder a file belongs to is remembered for as long as the location does not change. Typing in the search box rebuilds the list on every keystroke, and that is what keeps it from costing anything
+ New: Show Progress Bar, under Settings. Switched off, the transport hands its space back to the oscilloscope, or to the folder pane and the file list in the single pane layout - the transport measures its own height, so nothing else needs adjusting for it
+ Fixed: an image that cannot be decoded no longer takes the whole browser down with it. ReaImGui reads what stb_image reads, and webp is not on that list - nor is anything that is not really an image at all, such as an audio file picked as a folder image by mistake. Such a file reached ImGui_CreateImage, and the failure came back as an error dialog for every frame the thumbnail was on screen, which made the browser unusable and, once docked, impossible to start. Wrapping the call in a pcall does not help: the decode happens inside ImGui after the call has already returned, so the failure never arrives as something the script could check. A file that cannot be decoded is therefore never handed to ImGui at all - not as a cover found in a pack, not as a folder image chosen by hand, and not in the image viewer. That folder simply shows no thumbnail. Reported by Heavy

v1.1.0:
+ New: Single Pane Layout, a switch under Settings that stacks everything in one column - folders, file list, waveform, oscilloscope, transport - so the browser can be docked as a narrow strip beside the arrange instead of needing a wide floating window. The two-pane layout is untouched and remains the default. Requested by Heavy
+ Single Pane: the folder pane and the oscilloscope each have a drag handle for their height. Dragging the folder handle all the way up collapses that pane entirely and leaves the handle in place, so it can be pulled back open
+ Single Pane: the heights you set are treated as wishes rather than commitments. When they do not all fit, the folder pane gives way first, then the oscilloscope, then the waveform, so the file list keeps a usable minimum and the transport row is always on screen. Nothing overwrites what you set, so shrinking one region hands the others their full height back
+ Single Pane: the folder pane and its tabs step aside in Settings and Keyboard Shortcuts, where they have nothing to show. Beside a settings page an empty pane is a narrow column you hardly notice; stacked above one it is a large empty band
+ Folders: an option under Settings to align folder names to the left instead of centring them on the button, so the pane reads the way the Collections tree does. Requested by Heavy
+ Top bar: the row of icons is replaced by two dots at the right-hand end - white opens a menu holding everything those icons did, red closes the browser - which is how the other TK scripts are laid out and hands about 110 pixels back to the search field. That counts most in a narrow dock. Requested by Heavy
+ Top bar: the loops / one-shots filter moved from the search bar to the end of the second row, beside the file type icons it belongs with. All three of its states are drawn in the accent colour now, since the label already says which state it is in. Requested by Heavy
+ View mode: the Tree / Flat / Compact button is shown in Collections and Auto as well, cycling Flat and Compact there because neither has a folder tree to show. It used to be hidden in those modes, which also put Compact view out of reach from them. Requested by Heavy
+ Auto Key: the badge moved out of the oscilloscope onto the transport row, next to the switch that hides the scope. With the scope hidden there was no way to reach Auto Key at all - including no way to switch it back off once it was on - and an open Auto Key panel closed itself the moment the scope was toggled
+ Fixed: Hide Scrollbars now covers the file list as well. That scrollbar belongs to the table rather than to the panel around it, and a table scrollbar ignores the flag the setting was using, so the list kept its bar in either layout
+ Fixed: the empty strip under the progress bar. The bar is drawn rather than laid out, and the placeholder reserving its height sat one row too low, so it reserved a second bar's worth of space underneath instead of the bar itself

v1.0.2:
+ Added support for standalone AAC audio files. Files with the .aac extension are now scanned, listed, previewed, filtered and handled like the other supported audio formats

v1.0.1:
+ All locations: the same file is now shown only once when a parent sample folder and one or more of its subfolders have both been added. Windows path differences in slash direction or letter case no longer make duplicate entries
+ Auto Key: fixed previews starting without the key shift of the newly selected sample. The preview pitch and the Pitch readout now both use the actual Auto Key offset immediately
+ Auto Key: added optional audio detection as a final fallback when metadata, filename and folder provide no key. It waits for a stable reading at 80% confidence before changing pitch, updates a playing preview when ready and reports the detected note and confidence in the Key tooltip
+ Auto Key: moved the Key button to the bottom-left of the oscilloscope so cover art can remain in the bottom-right without overlap

v1.0.0:
+ New: a loops / one-shots filter, on the search bar next to All, cycling through L/S, Loop and Shot with a click, so a folder that mixes them can be narrowed to one or the other. What a file is gets read from its name and the folder it sits in, which is free for every file in a location and settles most of a library on its own - 01 Bass Loops next to 02 Bass Hits is the way these are filed
+ Loops / Shots: where a waveform is already cached the attacks in it are counted, because what separates the two is repetition rather than length. One attack is one sound however long it rings, so a crash ringing out for eight seconds, an 808 with a long tail and a riser are all one-shots, while several attacks spread evenly across a file are a bar of music. Attacks bunched at the start and then nothing stay a one-shot too - that is one busy gesture, not a loop. A reading like that outranks both the name and the tempo, since a pack that tags its one-shots with the pack tempo would otherwise turn every long hit into a loop
+ Loops / Shots: attacks are counted on the outline of the sound rather than the wave itself. A kick or an 808 is a sine of around fifty hertz, and at a thousand columns across a short file every cycle of it lands in its own column, so the raw shape rises and falls with the waveform and each cycle reads as a hit - which is exactly how a single 808 came out as eight evenly spaced attacks. Following the sound with an instant attack and a fifty millisecond release holds the level between cycles, longer than a cycle of anything with a pitch and shorter than the gap between two musical events
+ Loops / Shots: where the length and tempo are known and nothing more convincing is available, the bar count decides - a loop is a whole number of beats long and a one-shot practically never is. At least a full bar is required, because two beats is a short enough target for a hit with a long tail to land on by accident. None of this costs anything extra and all of it only applies to what is already known, so switching the filter never sets off a pass over the whole library
+ Loops / Shots: a name that mentions two different instruments is a loop, because one hit is one instrument - Kicks_Hats_Perc is a bar of music whatever else the name says. Instrument names are found inside a word as well as beside one, since packs write Kick8, modkick2 and 808spec1 and matching whole words only left all three saying nothing. Short names still have to match whole, or ride would be found in override, tom in custom and hat in whatever, and a name made of digits has to sit clear of other digits, or the 8081 in Trap-Kick-100K 8081 reads as an 808. An 808 counts as the kick it is, together with sub and bass, so Trap-Kick-808 names one instrument rather than three and stays a hit. A bare number where a tempo would sit counts as well, since packs write ALL_110_Dub_Kick and mean 110 BPM by it, while a one-shot carries no tempo. Position is what tells the two apart: a tempo is stated early, before what the file is, while a number in the last slot is counting the files, so Clap 100.wav is the hundredth clap and not a loop at 100 BPM
+ Fixed a filter being ignored until it was touched: the file list is sorted over the whole scan, and that sorted copy was drawn as-is, so a category or a loops / one-shots setting restored at startup showed every sample until clicking something cleared the sort. The sort order is now kept while the entries are taken from the filtered list, which covers the category buttons, the search box and the new filter in one place
+ Loops / Shots: the file count follows the filter, and names the total it came from while it is holding some of it back, so a search that turns up matches you cannot see reads as "0 of 22 files" rather than as an empty list under a count of 22
+ Loops / Shots: a file that none of that can place stays visible under both filters rather than quietly disappearing, and hovering any file names the verdict and the reason behind it, so a surprise can be traced instead of guessed at. A waveform arriving after the list was drawn can overturn what the name suggested, and the list is rebuilt when it does
+ Auto categories: an instrument is now looked for as a word rather than as any run of letters that happens to spell one. "tom" sits inside custom and automatic, which filed every CustomContact and Automatic sample under toms, and the same trap holds ride inside override, arp and harp inside sharp, organ inside organic, sub inside subtle and keys inside monkeys
+ Auto categories: abbreviations are allowed at either edge of a word but not buried inside one, because names glue words together and a two letter abbreviation then turns up across the seam. "hh" is inside SynthHorn, SynthHybrid and TechHouse, which put a whole pack of synths under hihat, while OpenHH and ClosedHH carry theirs at the end and had to keep working. Names that end in a glued instrument - CaesarPad, DatBass, HMLead, SoftSawz - are matched as they always were, since hundreds of files are written that way
+ Auto categories: "cym" has to stand as a word of its own, because Cymatics is a sample pack rather than a cymbal and over a thousand of its files carried the name into the cymbal category, winning ties against vocals, synths and pads. Every file that really does write "Cym" says Cymbal somewhere as well, so none of them are lost
+ Auto categories: a drum machine names the box a sound came off, not the sound itself - an 808 has claps and hats on it as readily as kicks - so "808" no longer counts as much as a spelled out instrument and ESWTR808 Clap 01 is a clap. Two letter abbreviations are weighed the same way, since "sn" inside "snap" was dragging percussion into snare

v0.9.99:
+ New: a Wave column in the file list, off by default, switched on with the other columns under Settings. It shows the waveform of every audio file in the list rather than only the one loaded in the oscilloscope, so a folder can be read at a glance - where the hits are, what is a one-shot and what is a loop, which take is the loud one - without auditioning it file by file
+ Wave: minima and maxima are drawn apart rather than folded into one absolute value, so a waveform that is not symmetrical around zero does not look as though it is. A kick that pulls hard one way reads as a kick, and near-silence stays a thin line instead of disappearing
+ Wave: peaks are read from a file once and kept in a cache of their own under CACHE/peaks, about 8 KB per file. Coming back to a folder, or reopening the browser a day later, draws from that cache instead of asking REAPER again - which is the expensive part, since it means opening every file. The cache is stored at a fixed resolution and resampled for whatever width the column has, so dragging the column wider costs nothing at all
+ Wave: a cached file is discarded when the file it came from changes size, so a re-rendered sample is read afresh rather than showing what it used to look like
+ Wave: nothing loads while the list is moving. Loading starts a moment after scrolling stops, a few files per frame, so a folder fills in over a second or two instead of stalling on the frame that first shows it
+ Wave: files REAPER has no peaks for yet - anything freshly recorded, rendered or copied in - are built rather than skipped. That build is carried across frames on a millisecond budget, one file at a time, so it fills in by itself instead of only appearing once the file happens to be played. Building peaks writes REAPER's usual .reapeaks files next to the audio; the alternate path under Preferences, Media, Peaks/Waveforms applies to these as it does to the rest of REAPER

v0.9.98:
+ New: Auto Key. Pick a target key on a small keyboard and everything you preview or insert is transposed onto it, so a library in mixed keys lines up with the track. The current key sits in the bottom right of the oscilloscope - click it to open the options
+ Auto Key: the tonic decides the shift and the mode does not, so picking C puts every sample's root on C and the same click always means the same thing. The shift takes the shortest way round the octave and never exceeds six semitones, so A minor to C minor is +3 rather than -9; nine semitones of pitch shift does not sound like music
+ Auto Key: the source key comes from metadata first (XMP, ID3, RIFF, Vorbis and ACID tags were already being read for the key column) and from the name second - the filename, and the folder it sits in, since libraries are often filed as Loops/C/bass.wav. A file whose key cannot be established is left alone rather than guessed at, because a wrongly transposed sample is worse than an untransposed one
+ Auto Key: name reading is deliberately strict. "Am", "F#min", "Cmaj", "Bb maj" and "A minor" are read, and so are "F#" and "Bb" standing alone, which nothing but a key ever looks like. A note in brackets is trusted too - "(C)" and "(F#)" are annotations, never take letters - while "Ambient", "Feminine", "Custom", "(Gtr)" and "(Dry)" all start on a note letter and are refused. A loose "_C_" sits behind its own switch, off by default, because in "Drum_Loop_A_01" that letter is a variation
+ Auto Key: percussion is left alone by default, matched on whole words in the category and the name so that "custom" is not read as a tom. Transposition goes to the take's pitch rather than its playrate, so length and tempo sync are untouched
+ Auto Key: the readout names the source key, the target, the shift in semitones and any caveat - whether the mode was never stated, whether it differs from the target, or whether the key came from metadata or a folder rather than the filename. It only says where the key came from when that is not obvious: almost nothing carries key metadata, so naming the filename every time told you nothing you could not read yourself
+ Auto Key: clicking a key on the keyboard auditions the selected sample in that key straight away, and switches Auto Key on rather than leaving the click silent. If something is already playing the pitch moves without restarting, so you can click through keys and hear it change instead of retriggering each time. There is a switch for anyone who would rather a click stayed quiet
+ Auto Key: the badge and the keyboard follow the theme - the accent colour and the text brightness you have set, rather than fixed colours - and the badge stays deliberately quiet while Auto Key is off, so it reads as a label on the scope rather than a button competing with the waveform. It steps aside when the cover art thumbnail is in that same corner

v0.9.97:
+ A drag is now advertised to other TK scripts while it lasts, so they can pick it up themselves. Dropping a sample on a TK Kit Maker rack pad therefore works with Kit Maker docked, which an OS drag can never do
+ Releasing a dragged sample anywhere on MPL's RS5k manager window loads it into the pad selected there. Aiming at the pad itself is not possible while the manager is docked (it receives no drop at all then), so the selected pad stands in for it - the same target the right-click menu uses

v0.9.96:
+ Docked script windows (RS5k manager and other ReaImGui windows) are now explicitly left to the script's own insert: while docked they do not accept an OS file drop, so a native drag there would be handed to REAPER's main window and the sample would land in the arrange. Drag onto a floating manager, or use "Load to selected RS5K Manager pad" from the right-click menu

v0.9.95:
+ Fixed dragging samples onto floating plugin windows (Groove Agent, Battery, ReaSamplOmatic5000, ...) doing nothing since 0.9.8: those windows are owned by REAPER's main window, so they were mistaken for a drop on the main window and the native drag was skipped
+ A native drag now only starts once the cursor rests on the target window for a moment, so crossing a plugin or docker window on the way to the arrange no longer hands the drag over to Windows halfway
+ Added "Load to selected RS5K Manager pad" to the file right-click menu: loads straight into the pad that is selected in MPL's RS5k manager (also when the manager is pinned to a device with "stick to parent"), instead of picking it from the pad submenu; a selected pad that is still empty is created
+ Fixed pads filled from this browser staying nameless and without waveform in MPL's RS5k manager until it happened to refresh for another reason: the manager is now asked to refresh after loading, creating or deleting a pad

v0.9.94:
+ The file list now keeps the selected file centred while auditioning with the arrow keys (also Page Up/Down, Home/End and random play), instead of letting it stick to the bottom edge or scroll out of view
+ Removed the blue keyboard-navigation frame in the file list, so only the accent colour of the actually selected/playing file remains

v0.9.93:
+ Fixed the oscilloscope keeping a seemingly random waveform on screen after a preview finished: the display now fades out to a flat line (paused playback keeps the frozen image)
+ The oscilloscope no longer rebuilds its cache while nothing is playing
+ Added "Pass Keyboard Shortcuts to REAPER" option (Settings): keys that are not used by a text field are sent to REAPER, so global shortcuts (e.g. the one closing this script) keep working while the browser has focus

v0.9.92:
+ Fixed the window freezing for several seconds when opening the spectral view: the analysis is now spread over frames instead of blocking the UI
+ Spectral results are now cached to disk and reused, so a file you have viewed before shows its spectral display instantly (also after a restart)
+ Speeded up spectral analysis of short files: the audio is read in one pass instead of hundreds of separate seeks
+ Reduced short hitches while auditioning: faster pitch detection and less allocation in the oscilloscope

v0.9.91:
+ Fixed a vertical scrollbar appearing in the left panel when the oscilloscope was hidden, and the transport section jumping up/down when toggling the oscilloscope: the transport is now anchored to a fixed position and the oscilloscope fills the space above it

v0.9.9:
+ Added "Match Folder Pane Colour to Results" option (Settings): unselected folder buttons use the same less-bright grey as the results list so both panels match; disable it for the brighter folder colour

v0.9.8:
+ Added selectable sync-start grid (right-click the sync button): the preview can now wait for the next Bar, 1/2, Beat (1/4), 1/8 or 1/16 instead of only the next measure
+ Fixed dragging media onto a track sometimes triggering REAPER's own import/tempo prompt and bypassing sync: drops anywhere on the main window (arrange, track panel, ruler, mixer) now always use the script's own insert; native drag stays reserved for external plugin windows
+ Fixed empty take names when inserting/dropping media onto a track: takes now get the file name (matching REAPER's default)
+ Added "Flatten Search Results" option (Settings): while in folder/tree view, search results are shown as a flat list of all matches; the tree view returns when the search field is cleared
+ Fixed search term not being applied after switching folders while a search was active: results are now filtered immediately instead of requiring you to retype
+ Added "All" button next to the search field: searches across all saved locations at once (uses each folder's existing cache; switches to flat view while active and restores your previous view afterwards)
+ Added "Auto-stretch to project tempo" option (right-click the sync button): inserted audio/MIDI items get a beat-based timebase so they keep following later project tempo changes, regardless of the project's default item timebase
+ Fixed heavy lag while typing in the search field on large folders: filtered results are now cached and only rebuilt when the search term, location or list changes instead of every frame

v0.9.7:
+ Replaced the console message about the missing TK Native Helper extension with an in-app warning window (with a "Don't show this again" option)

v0.9.6:
+ Added embedded cover art support for Opus and OGG files (reads METADATA_BLOCK_PICTURE from VorbisComment tags)
+ Added drag-and-drop of samples straight onto external plugin windows (ReaSamplOmatic5000, Cartridge, Speedrum, etc.) via the new TK Native Helper extension; dragging onto a track still inserts as before

v0.9.55:
+ Added small round toggle button on the progress bar to switch time display between decimal seconds and mm:ss clock format

v0.9.5:
+ Added toggle to show/hide folder add (+) buttons in Folder View tree; setting is saved in options and presets

v0.9.41:
+ Fixed arrow-key navigation following alphabetical order instead of the chosen column sort; up/down now match the visible (sorted) file order

v0.9.4:
+ Added Spacebar shortcut: Play / Stop the preview (matches REAPER)
+ Enter/Return now toggles Play / Pause the preview (resumes from the pause position, matches REAPER); both are ignored while typing in the search field
+ Folder view search now shows the number of matches behind each folder so you can see where results are without expanding folders; folders without matches are hidden
+ Time text on the progress bar now has a black outline so it stays readable over the green/yellow/red bar
+ Left folder panel is now resizable via a draggable divider (width is saved); minimum width keeps all transport buttons visible
+ Added Refresh all folder caches button next to the refresh button (with confirmation): processes every saved location one by one (queued, incremental scan like the single-folder refresh)
+ Much faster full folder scans: files are no longer opened twice (counting now uses file extensions only, validation moved into the metadata pass), so the progress bar starts almost instantly and keeps moving
+ Scan progress window now shows an animated bar with a live "Found X files..." message during the counting phase instead of a motionless 0/0 bar

v0.9.3:
+ Tempo sync now reads the embedded BPM from the file (ID3/Vorbis/ACID/XMP) first and falls back to REAPER tempo matching
+ Added Tape speed button next to sync (mutually exclusive): playback rate changes also shift pitch, like a tape machine, and the pitch knob/readout follow the rate
+ Hold Shift while dragging a file onto a track to drop it into a new fixed lane (auto-enables fixed lanes if needed)
+ Added Stop preview on insert/load option (right-click the sync button): preview stops automatically after dragging/inserting to arrange or loading into RS5K/Cartridge
+ Fixed Add Location folder picker being restricted to Desktop/Users on some systems (incorrect dialog argument order)

v0.9.2:
+ added auto trim of silence on audio files during playback and timeline insertion, with threshold and padding settings

v0.9.1:
+ Added random playback mode for sample switching during auto progress
+ Added follow-playback scrolling with visible active-file highlighting in the file list
+ Added minimum display time toggle for auto progress playback
+ Added previous/next transport buttons for browsing visible files
+ Fixed drag-and-drop insertion into REAPER fixed item lanes

v0.9.0:
+ Added lazy cover art lookup for the selected file with embedded MP3/WAV ID3 APIC, FLAC Picture Block and folder image fallback
+ Added cover art thumbnail overlay in the oscilloscope preview with in-preview expanded view and image viewer zoom button

v0.8.5:
+ Waveform clicks now seek active audio preview playback immediately from the clicked position, with zoom, scroll and playrate/tempo-sync aware positioning
+ Waveform and spectral preview generation now read directly from the media source, avoiding temporary project tracks/items for analysis
+ Timeline inserts now apply the current monitoring volume to the inserted take
+ Added Skip First Silence with configurable threshold and non-destructive preview/timeline insert handling
+ Waveform, spectral and silence analysis now read all source channels, retry after missing peak data, and use adaptive resolution for long files
+ Waveform peak builds are throttled and long files draw the normal waveform first instead of waiting for spectral analysis
+ Silence Threshold range now goes up to -12 dB
+ Waveforms now refresh shortly after the first peak read so partial peak data can fill in without switching files
+ Added LUFS cache support with manual per-sample and per-folder analysis using the SWS/NF loudness API
+ Added explicit LUFS-normalized timeline insert using the configured target LUFS and current monitoring volume
+ Added optional LUFS table column with cached-only display and sorting

v0.8.2:
+ New Compact View (side-dock card layout): one card per item with metadata-driven tags, toggle via Settings or toolbar
+ Toolbar in compact mode: right-side icons (Refresh, RS5K, Video, Settings, Shortcuts, Close) moved into a single overflow popup (...) to free up space
+ View toggle replaced with one compact square cycle button (T -> F -> C) with tooltip; saves space when only one mode is shown
+ Search field minimum width lowered and growth factor tuned so it stays usable when the window shrinks
+ Removed version label from the toolbar
+ Compact view hides the time ruler above the waveform and disables the SLICE/Sens/REV/INS/FD/RND controls (insufficient horizontal space)

v0.8.1:
+ New "SLICE" button in waveform preview: detects transients with adjustable sensitivity and draws editable slice markers
+ Sensitivity slider next to SLICE button (re-detects on release)
+ Slice markers are interactive: Alt+click to drag, Alt+double-click on a marker to remove it, Alt+double-click on empty waveform to add a marker
+ Markers shown only for the file they were detected on; SLICE toggles to "CLEAR" when active
+ "INS" button inserts one item per slice on the target track (uses 'Use Selected Track for Audio' setting, otherwise creates a new track) and follows project tempo when 'Use Original Speed' is off
+ "REV" toggle reverses inserted items as a new take and visually flips the waveform display (preview itself still plays forward due to CF_Preview limitation; small overlay indicates this)
+ "FD" toggle next to INS disables REAPER's auto-fades on inserted slices (per-item, no preference change required)
+ Alt + right-click on a slice segment selects it (visual selection + INS will only insert that single slice)
+ "RND" button next to FD generates a random slice order; INS plays in that order. Numbers above each slice show the playback position. Right-click RND clears the order
+ Slice sensitivity range made more useful (lower threshold/floor at high sensitivity)
+ Added Slice/Insert section to the Keyboard Shortcuts panel documenting SLICE, CLEAR, Sens, REV, INS, FD and the Alt+Click / Alt+DoubleClick marker actions

v0.8.0:
+ New option "Use Selected Track for Audio" in Settings: routes audio preview through the currently selected track so track FX, volume, pan and sends are applied to the preview
+ Falls back to hardware output when no track is selected

v0.7.9:
+ Cartridge sampler integration: right-click an audio file -> "Add to new track with Cartridge" or "Load sample to focused Cartridge" (active waveform selection is applied as trim)
+ Pitch detection: real-time tunable stability/update/sensitivity sliders + Fast/Balanced/Smooth presets in Settings
+ Stability: fixed ImGui_EndChild assertion crash that could occur on view-mode switches (gear/shortcuts buttons)
+ Collections and Saved Searches now support 3 levels: Group / Subgroup / Sub-subgroup
+ Header context menu: "New sub-subgroup..." on a subgroup, full rename/move/delete on a sub-subgroup
+ Save Search dialog: extra "Sub-subgroup (optional)" field
+ Item context menu: "Move to sub-subgroup" submenu
+ Color picker: "Use gradient" (group + subgroup) and "Inherit parent color" (subgroup + sub-subgroup)
+ Saved searches inherit the effective color of their (sub-)subgroup, including gradient
+ Empty subgroups now stay visible after creation

v0.7.7:
+ Saved Searches: save the current search (text + file-type filters + active location/collection + view mode) under a name
+ New "Searches" tab in the view-mode grid with list of saved searches
+ Right-click context menu on a saved search: Apply / Rename / Update with current search / Delete
+ "S" button next to the search bar to quickly save the current search
+ "X" button next to the search bar to instantly clear the search term
+ Applying a saved search restores the search term in the search bar
+ Fixed: search field had no effect in folder browse mode (latent bug)
+ Fixed: applying a saved search showed all files instead of the filtered results
+ Fixed: ImGui PopID error when deleting a saved search via the context menu
+ Fixed: in tree mode the sample played twice (once on mouse press, once on release)

v0.7.3:
+ Quick-toggle filter icons placed right after the Start button (audio waveform, MIDI note, video, image)
+ Fixed: filter icons could be pushed off-screen by right-aligned positioning

v0.7.2:
+ File Type Filters: globally show/hide Audio, MIDI, Video and Image files via Settings popup
+ Quick-toggle filter icons (audio waveform, MIDI note, video, image) in the top-right of the file list
+ Filters apply instantly without rescanning the cache
+ Filter state is saved in options and presets

v0.7.1:
+ Minor bug fixes and performance improvements

v0.7.0:
+ Auto Progress: Sequential playback from selected item downward
+ Auto Progress disables loop mode when enabled
+ Filename bar above oscilloscope showing current/selected file
+ Resizable waveform preview with draggable divider (40-300px range)
+ Drag & drop insert position preview: edit cursor follows mouse position snapped to grid
+ Drag & drop: cursor restores to original position when drop is cancelled
+ Fixed scrollbar visibility with oscilloscope shown and hidden states
+ Settings, presets and save/load updated for auto_progress and waveform_preview_height

v0.6.9:
+ Made Docking more stable and fixed various edge cases with it

]]--        
--------------------------------------------------------------------------
local r = reaper
local sep = package.config:sub(1,1)
local script_path = debug.getinfo(1, "S").source:match("@?(.*[/\\])")
local peakfiles_path = script_path .. "" .. sep
local json_path = script_path .. "json_tkmb.lua"
local json = dofile(json_path)
local categorizer_path = script_path .. "tk_filename_categorizer.lua"
local categorizer = dofile(categorizer_path)
local category_cache = {}
local cached_cat_counts = {}
local cached_cat_counts_loc = ""
local cached_cat_filter = {}
local cached_cat_filter_key = ""
local cache_dir = script_path .. "CACHE" .. sep
local cover_art_cache_dir = cache_dir .. "cover_art" .. sep
lufs_cache_file = cache_dir .. "lufs_cache.json"
local collections_dir = script_path .. "COLLECTIONS" .. sep
local presets_dir = script_path .. "PRESETS" .. sep
local settings_image_path = script_path .. "TKMBSETTINGS.png"
r.RecursiveCreateDirectory(cache_dir, 0)
r.RecursiveCreateDirectory(cover_art_cache_dir, 0)
r.RecursiveCreateDirectory(collections_dir, 0)
r.RecursiveCreateDirectory(presets_dir, 0)

-- Waveform column -------------------------------------------------------------
-- Peaks are read from a file once, stored on disk at one fixed resolution, and
-- resampled in memory for whatever width the column happens to have. Opening a
-- PCM_source is what costs time when reading peaks - not the peak maths - so it
-- is the disk cache that makes one waveform per row affordable, and a column
-- resize never reaches REAPER again. Minima and maxima are kept apart instead of
-- folded into a single absolute value, because an envelope mirrored around its
-- centre hides the shape the sound actually has.
--
-- Everything hangs off this one table on purpose: the chunk is within a handful
-- of slots of Lua's 200 local variable limit.
tkmb_peaks = {
    CACHE_PX = 1024,          -- stored columns per file, ~8 KB on disk
    MAGIC = "TKWF",
    VERSION = 1,
    HEADER_BYTES = 32,
    MEM_MAX = 200,            -- envelopes held in memory before trimming
    MEM_MIN = 80,
    IDLE_SECONDS = 0.15,      -- quiet time after scrolling before anything loads
    -- Reading a cache file costs a fraction of a millisecond while building an
    -- envelope from the audio costs milliseconds, so the two get separate
    -- budgets. Sharing one budget made a cached folder crawl in at the speed of
    -- an uncached one.
    ENQUEUE_PER_FRAME = 12,
    READS_PER_FRAME = 12,
    BUILDS_PER_FRAME = 2,
    RETRY_SECONDS = 5.0,      -- pause before asking again for a file that gave nothing
    -- Budget for carrying one REAPER peak build across frames. Long files take
    -- many frames; the timeout is the escape hatch for one that never finishes.
    BUILD_PUMP_ITERS = 256,
    BUILD_PUMP_MS = 1.5,
    JOB_TIMEOUT = 20.0,
    job = nil,
    dir = cache_dir .. "peaks" .. sep,
    data = {},
    data_count = 0,
    view = {},
    queue = {},
    queued = {},
    failed = {},
    enqueued_this_frame = 0,
    last_scroll = -1,
    last_scroll_time = 0,
}

function tkmb_peaks.now()
    return r.time_precise and r.time_precise() or os.clock()
end

-- Sharded, because a browsed library runs to thousands of these and one flat
-- directory gets slow to open. Lower case throughout so the same file reached
-- through a differently cased path keeps a single entry on Windows.
function tkmb_peaks.file_path(path)
    local normalized = tostring(path or ""):gsub("\\", "/"):lower()
    local hash = 5381
    for index = 1, #normalized do hash = (hash * 33 + normalized:byte(index)) % 2147483647 end
    local name = (normalized:match("([^/]+)$") or "file"):gsub("[^%w_]", "_")
    if #name > 48 then name = name:sub(1, 48) end
    local dir = tkmb_peaks.dir .. string.format("%02x", hash % 256) .. sep
    return dir, dir .. tostring(hash) .. "_" .. name .. ".tkwf"
end

-- Size of the source is the staleness check: one open, no extension needed, and
-- a re-rendered file practically always lands on a different length.
function tkmb_peaks.source_size(path)
    local handle = io.open(path, "rb")
    if not handle then return nil end
    local size = handle:seek("end")
    handle:close()
    return size
end

function tkmb_peaks.write(path, data, source_size)
    local dir, file_path = tkmb_peaks.file_path(path)
    r.RecursiveCreateDirectory(dir, 0)
    local handle = io.open(file_path, "wb")
    if not handle then return false end
    local count = data.count
    local body = {}
    for index = 1, count do
        body[index] = string.pack("<ff", data.mins[index] or 0, data.maxs[index] or 0)
    end
    local ok = pcall(function()
        handle:write(tkmb_peaks.MAGIC)
        handle:write(string.pack("<I4I4I4dI8", tkmb_peaks.VERSION, count, data.channels or 1, data.length or 0, source_size or 0))
        handle:write(table.concat(body))
    end)
    handle:close()
    return ok
end

function tkmb_peaks.read(path, source_size)
    local _, file_path = tkmb_peaks.file_path(path)
    local handle = io.open(file_path, "rb")
    if not handle then return nil end
    local header = handle:read(tkmb_peaks.HEADER_BYTES)
    if not header or #header < tkmb_peaks.HEADER_BYTES or header:sub(1, 4) ~= tkmb_peaks.MAGIC then
        handle:close()
        return nil
    end
    local ok, version, count, channels, length, stored_size = pcall(string.unpack, "<I4I4I4dI8", header, 5)
    if not ok or version ~= tkmb_peaks.VERSION or not count or count <= 0 or count > 65536 then
        handle:close()
        return nil
    end
    if source_size and stored_size ~= 0 and stored_size ~= source_size then
        handle:close()
        return nil
    end
    local blob = handle:read(count * 8)
    handle:close()
    if not blob or #blob < count * 8 then return nil end
    local mins, maxs = {}, {}
    local pos = 1
    for index = 1, count do
        mins[index], maxs[index], pos = string.unpack("<ff", blob, pos)
    end
    return { mins = mins, maxs = maxs, count = count, channels = channels, length = length }
end

function tkmb_peaks.open(path)
    local source = r.PCM_Source_CreateFromFile(path)
    if not source then return nil end
    local length = r.GetMediaSourceLength(source)
    if not length or length <= 0 then
        r.PCM_Source_Destroy(source)
        return nil
    end
    local channels = r.GetMediaSourceNumChannels(source) or 1
    if channels < 1 then channels = 1 end
    return source, length, channels
end

-- One read of REAPER's peaks at the cache resolution. GetPeaks hands back the
-- maxima first and the minima after them, so both halves are already there and
-- keeping them apart costs nothing extra. A second return value reports whether
-- anything but silence came back, which is how a file whose peaks REAPER has not
-- built yet announces itself.
function tkmb_peaks.read_source(source, length, channels)
    local count = tkmb_peaks.CACHE_PX
    local buffer = r.new_array(count * channels * 2)
    buffer.clear()
    local returned = r.PCM_Source_GetPeaks(source, count / length, 0, channels, count, 0, buffer)
    -- The low 20 bits carry the sample count, and a plain truthiness test passes
    -- on 0 in Lua, so an empty read has to be checked numerically.
    local filled = math.floor((tonumber(returned) or 0) % 0x100000)
    if filled > count then filled = count end
    local base = count * channels
    local mins, maxs = {}, {}
    local has_signal = false
    for index = 1, filled do
        local lo, hi = 0, 0
        for channel = 1, channels do
            local pos = ((index - 1) * channels) + channel
            local high = buffer[pos] or 0
            local low = buffer[base + pos] or 0
            if high > hi then hi = high end
            if low < lo then lo = low end
        end
        mins[index], maxs[index] = lo, hi
        if hi ~= 0 or lo ~= 0 then has_signal = true end
    end
    buffer.clear()
    if filled <= 0 then return nil, false end
    return { mins = mins, maxs = maxs, count = filled, channels = channels, length = length }, has_signal
end

-- A file REAPER has no peaks for yet reads back as silence. BuildPeaks is not a
-- single call that does the work: mode 0 starts it, mode 1 has to be called
-- again and again until it reports it is finished, and mode 2 closes it off.
-- Asking with mode 0 and reading straight away - which is what this did at first
-- - always came back empty, and the peaks only turned up later because playing
-- the file made REAPER build them anyway. So the build is carried across frames
-- here, one file at a time, on a millisecond budget.
function tkmb_peaks.begin_build(path, source, length, channels, source_size)
    if not r.PCM_Source_BuildPeaks then
        r.PCM_Source_Destroy(source)
        tkmb_peaks.failed[path] = tkmb_peaks.now()
        return
    end
    r.PCM_Source_BuildPeaks(source, 0)
    tkmb_peaks.job = {
        path = path,
        source = source,
        length = length,
        channels = channels,
        source_size = source_size,
        started = tkmb_peaks.now(),
    }
end

function tkmb_peaks.pump()
    local job = tkmb_peaks.job
    if not job then return end
    local deadline = tkmb_peaks.now() + (tkmb_peaks.BUILD_PUMP_MS / 1000)
    local finished = false
    for _ = 1, tkmb_peaks.BUILD_PUMP_ITERS do
        if r.PCM_Source_BuildPeaks(job.source, 1) == 0 then
            finished = true
            break
        end
        if tkmb_peaks.now() >= deadline then break end
    end
    if not finished and (tkmb_peaks.now() - job.started) < tkmb_peaks.JOB_TIMEOUT then return end

    r.PCM_Source_BuildPeaks(job.source, 2)
    local data = finished and tkmb_peaks.read_source(job.source, job.length, job.channels) or nil
    r.PCM_Source_Destroy(job.source)
    tkmb_peaks.job = nil
    if data then
        -- The build ran to completion, so a flat envelope means the file really
        -- is silent. Cache that rather than asking again for ever.
        tkmb_peaks.write(job.path, data, job.source_size)
        tkmb_peaks.store(job.path, data)
    else
        tkmb_peaks.failed[job.path] = tkmb_peaks.now()
    end
end

function tkmb_peaks.trim()
    if tkmb_peaks.data_count <= tkmb_peaks.MEM_MAX then return end
    local entries = {}
    for path, data in pairs(tkmb_peaks.data) do
        entries[#entries + 1] = { path = path, used = data.used or 0 }
    end
    table.sort(entries, function(left, right) return left.used < right.used end)
    for index = 1, #entries - tkmb_peaks.MEM_MIN do
        local path = entries[index].path
        tkmb_peaks.data[path] = nil
        for key in pairs(tkmb_peaks.view) do
            if key:sub(1, #path + 1) == path .. "|" then tkmb_peaks.view[key] = nil end
        end
    end
    tkmb_peaks.data_count = tkmb_peaks.MEM_MIN
end

function tkmb_peaks.store(path, data)
    tkmb_peaks.failed[path] = nil
    data.used = tkmb_peaks.now()
    if not tkmb_peaks.data[path] then
        tkmb_peaks.data_count = tkmb_peaks.data_count + 1
    end
    tkmb_peaks.data[path] = data
    tkmb_peaks.trim()
    return data
end

-- Memory, then disk, then REAPER. Only the last of those is expensive, and it
-- happens once per file for as long as the cache file survives. Reports which of
-- those it took, so the caller can charge the right budget: "read" off the disk
-- cache, "build" straight out of REAPER's existing peaks, "job" handed to the
-- pump because there are no peaks yet, "defer" left alone because the pump is
-- already busy with another file.
function tkmb_peaks.load(path, allow_build)
    local source_size = tkmb_peaks.source_size(path)
    local data = tkmb_peaks.read(path, source_size)
    if data then
        tkmb_peaks.store(path, data)
        return "read"
    end
    if not allow_build then return "defer" end
    local source, length, channels = tkmb_peaks.open(path)
    if not source then
        tkmb_peaks.failed[path] = tkmb_peaks.now()
        return "fail"
    end
    local built, has_signal = tkmb_peaks.read_source(source, length, channels)
    if built and has_signal then
        r.PCM_Source_Destroy(source)
        tkmb_peaks.write(path, built, source_size)
        tkmb_peaks.store(path, built)
        return "build"
    end
    tkmb_peaks.begin_build(path, source, length, channels, source_size)
    return "job"
end

-- Stored resolution to drawn resolution. Widening the column re-runs this over
-- numbers already in memory instead of touching a file.
function tkmb_peaks.resample(data, width)
    local count = data.count
    if count <= 0 or width <= 0 then return nil end
    local mins, maxs = {}, {}
    for index = 1, width do
        local first = math.floor((index - 1) * count / width) + 1
        local last = math.max(first, math.floor(index * count / width))
        if last > count then last = count end
        local lo, hi = 0, 0
        for pos = first, last do
            local low, high = data.mins[pos], data.maxs[pos]
            if low and low < lo then lo = low end
            if high and high > hi then hi = high end
        end
        mins[index], maxs[index] = lo, hi
    end
    return { mins = mins, maxs = maxs, count = width, length = data.length }
end

function tkmb_peaks.view_for(path, width)
    local key = path .. "|" .. tostring(width)
    local cached = tkmb_peaks.view[key]
    if cached then return cached end
    local data = tkmb_peaks.data[path]
    if not data then return nil end
    data.used = tkmb_peaks.now()
    local view = tkmb_peaks.resample(data, width)
    if view then tkmb_peaks.view[key] = view end
    return view
end

-- Scroll position, not the clipper's range: the clipper can step more than once
-- per frame with a different range each time, which would read as permanent
-- movement and stall loading for good. Scroll is one stable number per frame.
-- If the build of ReaImGui has no GetScrollY, this reads as never scrolling,
-- which loads eagerly rather than not at all.
function tkmb_peaks.note_scroll(scroll_y)
    local rounded = math.floor((tonumber(scroll_y) or 0) + 0.5)
    if tkmb_peaks.last_scroll ~= rounded then
        tkmb_peaks.last_scroll = rounded
        tkmb_peaks.last_scroll_time = tkmb_peaks.now()
    end
end

function tkmb_peaks.idle()
    return (tkmb_peaks.now() - tkmb_peaks.last_scroll_time) >= tkmb_peaks.IDLE_SECONDS
end

function tkmb_peaks.enqueue(path)
    if tkmb_peaks.queued[path] or tkmb_peaks.data[path] then return end
    if tkmb_peaks.enqueued_this_frame >= tkmb_peaks.ENQUEUE_PER_FRAME then return end
    local failed_at = tkmb_peaks.failed[path]
    if failed_at and (tkmb_peaks.now() - failed_at) < tkmb_peaks.RETRY_SECONDS then return end
    tkmb_peaks.queue[#tkmb_peaks.queue + 1] = path
    tkmb_peaks.queued[path] = true
    tkmb_peaks.enqueued_this_frame = tkmb_peaks.enqueued_this_frame + 1
end

-- Called once per frame from loop(). The budgets are what keep a folder full of
-- unseen files from stalling the UI: a cached folder lands within a few frames,
-- an uncached one fills in over a second or two instead of blocking on the first
-- frame that shows it.
function tkmb_peaks.process()
    tkmb_peaks.enqueued_this_frame = 0
    tkmb_peaks.pump()
    if #tkmb_peaks.queue == 0 then return end
    if not tkmb_peaks.idle() then return end
    local reads, builds = 0, 0
    local deferred = {}
    while #tkmb_peaks.queue > 0
        and reads < tkmb_peaks.READS_PER_FRAME
        and builds < tkmb_peaks.BUILDS_PER_FRAME do
        local path = table.remove(tkmb_peaks.queue, 1)
        local result = tkmb_peaks.load(path, tkmb_peaks.job == nil)
        if result == "defer" then
            -- A build is already running. This one still cost a look at the disk
            -- cache, so it counts against the read budget rather than spinning
            -- through the whole queue in one frame.
            deferred[#deferred + 1] = path
            reads = reads + 1
        else
            tkmb_peaks.queued[path] = nil
            if result == "read" then reads = reads + 1 else builds = builds + 1 end
            if result == "job" then break end
        end
    end
    for index = 1, #deferred do
        tkmb_peaks.queue[#tkmb_peaks.queue + 1] = deferred[index]
    end
end

function tkmb_peaks.forget(path)
    if tkmb_peaks.data[path] then
        tkmb_peaks.data[path] = nil
        tkmb_peaks.data_count = math.max(0, tkmb_peaks.data_count - 1)
    end
    for key in pairs(tkmb_peaks.view) do
        if key:sub(1, #path + 1) == path .. "|" then tkmb_peaks.view[key] = nil end
    end
    tkmb_peaks.failed[path] = nil
    local _, file_path = tkmb_peaks.file_path(path)
    os.remove(file_path)
end

-- One unantialiased rect per column, drawn between the true minimum and maximum.
-- Columns stay crisp where overlapping antialiased lines would smear, and the
-- row keeps its normal height so switching the column on does not change how
-- dense the list reads. ctx and the colour come in as arguments because this
-- table is built before either of them exists.
function tkmb_peaks.draw_cell(ctx, path, is_audio, color)
    local avail_w = r.ImGui_GetContentRegionAvail(ctx)
    local width = math.floor(avail_w or 0)
    if width < 8 then return end
    local height = math.floor(r.ImGui_GetTextLineHeight(ctx))
    local x, y = r.ImGui_GetCursorScreenPos(ctx)
    r.ImGui_Dummy(ctx, width, height)
    if not is_audio then return end

    local view = tkmb_peaks.view_for(path, width)
    if not view then
        if tkmb_peaks.idle() then tkmb_peaks.enqueue(path) end
        return
    end

    local draw_list = r.ImGui_GetWindowDrawList(ctx)
    local mid = y + height * 0.5
    local half = height * 0.45
    for index = 1, view.count do
        local top = mid - math.min(1, view.maxs[index] or 0) * half
        local bottom = mid - math.max(-1, view.mins[index] or 0) * half
        if bottom - top < 1 then bottom = top + 1 end
        r.ImGui_DrawList_AddRectFilled(draw_list, x + index - 1, top, x + index, bottom, color)
    end
end

-- Loop / one-shot ------------------------------------------------------------
-- Three kinds of evidence, and they cost wildly different amounts, so they are
-- kept in tiers and the cheapest one that can decide gets to.
--
--   1 name and folder - free. Both are already in the flat file cache for every
--     file in a location, so a whole library can be sorted without touching a
--     single one of them. Libraries are named and filed consistently enough that
--     this alone settles most of it: 01 Bass Loops next to 02 Bass Hits.
--   2 bar length - needs the duration and the tempo, which means opening the
--     file, so it is only used where that is already known. A loop is a whole
--     number of beats long and a one-shot practically never is, which makes this
--     the most convincing evidence of the three when it is available.
--   3 envelope shape - free once a file has a waveform cached, which is every
--     file scrolled past with the Wave column on. A loop carries sound all the
--     way to its last sample because it has to meet its own start; a one-shot
--     peaks early and decays into silence.
--
-- A verdict is kept with the tier it came from, so passing better evidence in
-- later replaces a guess instead of being ignored. Files nothing can settle stay
-- "unknown" on purpose and are shown under both filters: quietly hiding a file
-- the browser was unsure about is worse than showing one too many.
tkmb_shape = {
    mode = "all",             -- "all" | "loop" | "oneshot"
    cache = {},
    filter_key = nil,
    filter_cache = nil,
    dirty = false,
    next_refresh = 0,
    BEAT_TOLERANCE = 0.015,   -- how far off a whole number of beats may land
    TAIL_LOOP = 0.25,         -- tail still this loud against the peak reads as a loop
    TAIL_SHOT = 0.06,         -- tail this quiet reads as a one-shot
}

tkmb_shape.SHOT_WORDS = { "one shot", "oneshot", "one shots", "oneshots", "os", "hit", "hits", "stab", "stabs", "single", "shot", "shots" }
tkmb_shape.LOOP_WORDS = { "loop", "loops", "looped", "break", "breaks", "breakbeat", "groove", "grooves", "riff", "riffs", "phrase", "phrases", "pattern", "patterns", "construction", "fill", "fills" }
-- FX that are single events by convention: a riser or an impact is one gesture
-- however long it lasts, and only counts as a loop when something calls it one.
tkmb_shape.FX_WORDS = { "impact", "stinger", "riser", "uplifter", "downlifter", "whoosh", "sweep", "transition", "boom", "braam", "slam", "drop" }

-- Grouped so that plurals and synonyms count once. What matters is how many
-- different instruments a name mentions: one hit is one instrument, so a file
-- calling itself Kicks_Hats_Perc is a bar of music whatever else it says.
tkmb_shape.INSTRUMENTS = {
    -- An 808 is the kick, and in trap it is the bass as well, so these are three
    -- words for one instrument rather than three instruments. Kept together, a
    -- name like Trap-Kick-808 counts once and stays a hit; apart, it counted
    -- twice and every one of them came out as a loop.
    { "kick", "kicks", "bd", "808", "808s", "bass", "sub", "subbass" },
    -- A rimshot is a way of hitting a snare, not a second instrument alongside
    -- it, so it belongs in this group and not with the percussion below.
    { "snare", "snares", "sd", "rimshot", "rimshots" },
    { "clap", "claps" },
    -- "hh" is two characters, so it only ever matches as a whole word, which is
    -- what a name like ESWTR808 HH Closed 04 needs.
    { "hihat", "hihats", "hat", "hats", "openhat", "closedhat", "hh" },
    { "tom", "toms" },
    { "crash", "ride", "cymbal", "cymbals" },
    { "rim", "clave", "claves", "cowbell", "shaker", "tambourine", "conga", "congas", "bongo", "bongos", "block" },
    { "perc", "percussion" },
    { "snap", "snaps", "stick", "sticks" },
}

function tkmb_shape.normalise(text)
    return " " .. tostring(text or ""):lower():gsub("[_%-%.%(%)%[%]/\\]", " "):gsub("%s+", " ") .. " "
end

function tkmb_shape.has_word(text, words)
    for index = 1, #words do
        if text:find(" " .. words[index] .. " ", 1, true) then return words[index] end
    end
    return nil
end

-- Short words have to match whole, because "hat" lives inside "whatever" and
-- "rim" inside "trimmed". Longer ones are distinctive enough to be found inside
-- a token, which is what it takes to read Kick8, modkick2 and 808spec1 - names
-- that glue the instrument to a number and would otherwise say nothing at all.
-- The exceptions are the ones that hide in ordinary words: ride in override,
-- tom in custom, sub in subtle.
tkmb_shape.NO_SUBSTRING = { ride = true, hat = true, hats = true, tom = true, toms = true,
    sub = true, rim = true, sd = true, bd = true, os = true, block = true }

function tkmb_shape.has_part(text, words)
    for index = 1, #words do
        local word = words[index]
        if text:find(" " .. word .. " ", 1, true) then return word end
        if #word >= 3 and not tkmb_shape.NO_SUBSTRING[word] then
            -- A name made of digits has to open a word and end where the digits
            -- do. 8081 is the file's number rather than an 808, and the 808 in
            -- ESWTR808 is the pack's name, not the instrument in the file -
            -- which matters, because reading it as one turns every ESWTR808
            -- Clap into two instruments and therefore a loop. Letters have no
            -- such trouble and Kick8 has to keep working, so only numeric names
            -- are held to it.
            local numeric = word:match("^%d+$") ~= nil
            local from = 1
            while true do
                local starts, ends = text:find(word, from, true)
                if not starts then break end
                if not numeric then return word end
                local before = (starts > 1) and text:sub(starts - 1, starts - 1) or " "
                local after = (ends < #text) and text:sub(ends + 1, ends + 1) or " "
                if before == " " and not after:match("%d") then return word end
                from = starts + 1
            end
        end
    end
    return nil
end

function tkmb_shape.count_instruments(text)
    local found, first = 0, nil
    for group = 1, #tkmb_shape.INSTRUMENTS do
        local word = tkmb_shape.has_part(text, tkmb_shape.INSTRUMENTS[group])
        if word then
            found = found + 1
            first = first or word
        end
    end
    return found, first
end

-- A bare number where a tempo would sit. Packs write ALL_110_Dub_Kick and mean
-- 110 BPM by it, and a one-shot carries no tempo. Two digits minimum and inside
-- a musical range, so that 808 does not read as a tempo.
--
-- Position is what separates a tempo from a file's number, and getting this
-- wrong is expensive: a folder of claps numbered up to 301 had every one
-- between 60 and 200 called a loop. A tempo is stated early, before what the
-- file is - ALL_110_Dub_Kick - while a number that comes last is counting the
-- files - Clap 100.wav. So the final slot is never read as a tempo.
function tkmb_shape.has_tempo(text)
    if text:find("%d%s*bpm") then return true end
    local tokens = {}
    for token in text:gmatch("%S+") do tokens[#tokens + 1] = token end
    if #tokens == 0 then return false end
    -- Names end in an extension and folders do not, so the counting slot is the
    -- token before a trailing "wav" and the last token otherwise.
    local last = tokens[#tokens]
    local counting = (last:match("^%a%a?%a?%a?$") and #tokens > 1) and (#tokens - 1) or #tokens
    for index = 1, #tokens do
        local token = tokens[index]
        local value = tonumber(token)
        if value and #token >= 2 and value >= 60 and value <= 200 and index ~= counting then
            return true
        end
    end
    return false
end

-- Whole words rather than substrings, because "hat" lives inside "whatever" and
-- "os" inside almost everything.
function tkmb_shape.from_text(name, folder)
    local in_name = tkmb_shape.normalise(name)
    local in_folder = tkmb_shape.normalise(folder)

    local word = tkmb_shape.has_word(in_name, tkmb_shape.SHOT_WORDS)
    if word then return "oneshot", "name says " .. word end
    word = tkmb_shape.has_word(in_name, tkmb_shape.LOOP_WORDS)
    if word then return "loop", "name says " .. word end

    -- Two instruments in one name means both are playing, and that is a bar of
    -- music rather than a hit. This has to come before the single-instrument
    -- reading below, which would otherwise call Kicks_Hats_Perc a one-shot.
    local instruments, instrument = tkmb_shape.count_instruments(in_name)
    if instruments >= 2 then
        return "loop", string.format("names %d instruments", instruments)
    end
    if tkmb_shape.has_tempo(in_name) then return "loop", "tempo in name" end

    word = tkmb_shape.has_word(in_folder, tkmb_shape.SHOT_WORDS)
    if word then return "oneshot", "folder says " .. word end
    word = tkmb_shape.has_word(in_folder, tkmb_shape.LOOP_WORDS)
    if word then return "loop", "folder says " .. word end
    if tkmb_shape.has_tempo(in_folder) then return "loop", "tempo in folder" end

    word = tkmb_shape.has_word(in_name, tkmb_shape.FX_WORDS)
    if word then return "oneshot", word .. " is a single gesture" end
    -- One instrument, with nothing anywhere calling it a loop, is a hit.
    if instruments == 1 then
        return "oneshot", instrument .. " alone, no loop marking"
    end
    return nil
end

-- At least a full bar, because two beats is a short enough target that a hit
-- with a long tail lands on it by accident, and packs tag every file with the
-- pack tempo whether it is a loop or not.
function tkmb_shape.from_bars(seconds, bpm)
    seconds = tonumber(seconds) or 0
    bpm = tonumber(bpm) or 0
    if seconds < 1.0 or bpm < 40 or bpm > 300 then return nil end
    local beats = seconds * bpm / 60
    if beats < 4 then return nil end
    local nearest = math.floor(beats + 0.5)
    if math.abs(beats - nearest) / nearest > tkmb_shape.BEAT_TOLERANCE then return nil end
    return "loop", string.format("%d beats at %g BPM", nearest, bpm)
end

-- What separates the two is repetition, not length: a one-shot is a single
-- event and a loop contains several. Counting attacks says that directly, and it
-- is the only reading that gets a long crash or an 808 ringing out for eight
-- seconds right - those are one hit that happens to decay slowly, and judging
-- them on how much sound is left at the end calls every one of them a loop.
-- Level at the end only helps where there are no attacks to count at all.
--
-- The second return value marks a reading as decisive. One attack, or several
-- evenly spaced ones, is a stronger statement about a file than anything a name
-- or a bar count can offer, so those outrank the other tiers; the rest defer.
function tkmb_shape.from_envelope(data)
    local count = data and data.count or 0
    if count < 64 then return nil end
    local amp = {}
    local peak = 0
    for index = 1, count do
        local high = data.maxs[index] or 0
        local low = data.mins[index] or 0
        if low < 0 then low = -low end
        local value = high > low and high or low
        amp[index] = value
        if value > peak then peak = value end
    end
    if peak <= 0.001 then return nil end

    -- Attacks have to be counted on the outline of the sound, not on the wave
    -- itself. A kick or an 808 is a sine of around fifty hertz, and at a
    -- thousand columns for a short file every one of its cycles lands in its own
    -- column - so the raw envelope rises and falls with the waveform, and each
    -- cycle reads as an attack. That is what turned a single 808 into "8
    -- attacks, evenly spaced": a sine is nothing if not evenly spaced.
    --
    -- A follower with an instant attack and a slow release fixes it. Between
    -- cycles it holds its level instead of falling back, so a pitched tail
    -- climbs no further, while a real hit still jumps the moment it arrives. The
    -- release is set in time rather than columns, at 50 ms, which is longer than
    -- a cycle of anything with a pitch and shorter than the gap between two
    -- musical events.
    local seconds = tonumber(data.length) or 0
    local per_second = (seconds > 0) and (count / seconds) or 0
    local release_columns = (per_second > 0) and (per_second * 0.05) or (count / 64)
    if release_columns < 2 then release_columns = 2 end
    if release_columns > count / 8 then release_columns = count / 8 end
    local release = math.exp(-1 / release_columns)
    local level = 0
    for index = 1, count do
        local value = amp[index]
        if value > level then
            level = value
        else
            level = level * release + value * (1 - release)
        end
        amp[index] = level
    end

    local window = math.max(4, math.floor(count / 48))
    if per_second > 0 then
        local spacing = math.floor(per_second * 0.08)
        if spacing > window then window = spacing end
        if window > math.floor(count / 6) then window = math.floor(count / 6) end
    end
    local onsets, last_onset, previous = 0, -count, nil
    local gaps, gap_total = 0, 0
    local gap_list = {}
    local opening = 0
    for index = 1, window do
        if amp[index] > opening then opening = amp[index] end
    end
    if opening >= peak * 0.5 then
        onsets, previous, last_onset = 1, 1, 1
    end
    for index = 2, count do
        if amp[index] > peak * 0.2
            and (amp[index] - amp[index - 1]) > peak * 0.22
            and (index - last_onset) > window then
            onsets = onsets + 1
            if previous then
                gaps = gaps + 1
                gap_list[gaps] = index - previous
                gap_total = gap_total + (index - previous)
            end
            previous = index
            last_onset = index
        end
    end
    -- A loop keeps hitting all the way through; a burst of attacks bunched at
    -- the start and then nothing is one gesture, however many transients it has.
    local spread = last_onset >= count * 0.5

    -- How much of the opening level is still there at the end. A loop holds its
    -- level because it has to meet its own start; a one-shot falls away.
    local quarter = math.max(1, math.floor(count / 4))
    local head, tail = 0, 0
    for index = 1, quarter do head = head + amp[index] end
    for index = count - quarter + 1, count do tail = tail + amp[index] end
    head, tail = head / quarter, tail / quarter
    local sustain = head > 0 and (tail / head) or 0

    -- Evenly spaced attacks are a bar of music; ragged ones are one busy noise.
    local regular = false
    if gaps >= 2 then
        local mean_gap = gap_total / gaps
        local variance = 0
        for index = 1, gaps do
            local difference = gap_list[index] - mean_gap
            variance = variance + difference * difference
        end
        regular = mean_gap > 0 and (math.sqrt(variance / gaps) / mean_gap) <= 0.4
    end

    -- One attack is one sound, however long it rings. Where it also dies away
    -- that is settled; where it holds its level to the end it could be a drone
    -- cut to loop, so the reading stands but yields to a name that says so.
    if onsets == 1 and sustain <= 0.5 then
        return "oneshot", "one attack, however long it rings", true
    end
    if onsets == 1 then
        return "oneshot", "one attack, level held", false
    end
    if onsets >= 3 and spread and (regular or sustain >= 0.45) then
        return "loop", string.format("%d attacks%s", onsets, regular and ", evenly spaced" or ""), true
    end
    if onsets >= 3 and not spread then
        return "oneshot", string.format("%d attacks, all at the start", onsets), true
    end
    if onsets >= 3 then
        return "oneshot", string.format("%d ragged attacks, then gone", onsets), false
    end
    if onsets == 2 then
        if sustain >= 0.6 then return "loop", "two attacks, level held", false end
        return "oneshot", "two attacks, then gone", false
    end
    -- Nothing to count: a drone or pad that keeps its level is a loop, anything
    -- that fades out is a single sound.
    if sustain >= 0.6 then return "loop", "sustained to the end", false end
    if sustain <= 0.25 then return "oneshot", "fades away, no repeat", false end
    return nil
end

-- Cheapest evidence first, and a later call carrying better evidence upgrades a
-- verdict that was reached on a weaker tier.
function tkmb_shape.classify(path, name, folder, seconds, bpm)
    local held = tkmb_shape.cache[path]
    if held and held.tier >= 3 then return held.kind, held.why end

    local peaks = tkmb_peaks.data[path]
    local soft_kind, soft_why = nil, nil
    if peaks then
        local kind, why, decisive = tkmb_shape.from_envelope(peaks)
        -- A decisive shape outranks everything else. One attack means one sound
        -- whatever the name suggests and whatever the length works out to, and a
        -- pack that tags its one-shots with the pack tempo would otherwise turn
        -- every long hit into a loop.
        if kind and decisive then
            -- A waveform arriving later can overturn what the name suggested, so
            -- the filtered list has to be told it is out of date.
            if held and held.kind ~= kind then tkmb_shape.dirty = true end
            tkmb_shape.cache[path] = { kind = kind, why = why, tier = 3 }
            return kind, why
        end
        soft_kind, soft_why = kind, why
        -- The envelope also hands over an exact length for nothing, which is
        -- what the bar test needs and what nobody has otherwise.
        local bar_kind, bar_why = tkmb_shape.from_bars(seconds or peaks.length, bpm)
        if bar_kind then
            tkmb_shape.cache[path] = { kind = bar_kind, why = bar_why, tier = 3 }
            return bar_kind, bar_why
        end
    end

    if held and held.tier >= 2 then return held.kind, held.why end
    local kind, why = tkmb_shape.from_bars(seconds, bpm)
    if kind then
        tkmb_shape.cache[path] = { kind = kind, why = why, tier = 2 }
        return kind, why
    end

    if held then return held.kind, held.why end
    kind, why = tkmb_shape.from_text(name, folder)
    if kind then
        tkmb_shape.cache[path] = { kind = kind, why = why, tier = 1 }
        return kind, why
    end
    -- A shape that was not decisive still beats having nothing at all.
    if soft_kind then
        tkmb_shape.cache[path] = { kind = soft_kind, why = soft_why, tier = 3 }
        return soft_kind, soft_why
    end
    tkmb_shape.cache[path] = { kind = "unknown", why = "nothing to go on", tier = 1 }
    return "unknown", "nothing to go on"
end

function tkmb_shape.reset()
    tkmb_shape.cache = {}
    tkmb_shape.filter_key = nil
    tkmb_shape.filter_cache = nil
end

-- The sorted list and the filtered list ------------------------------------
-- Sorting is done over the whole scan, so the sorted list predates whatever the
-- category buttons and the search box have since narrowed the filtered list down
-- to. Drawing straight from it brought every sample back after a restart, with
-- the category still lit, until touching a filter cleared the sort cache and let
-- the narrowed list through again.
--
-- Keeping the sort order but only the entries that survived fixes that once for
-- all of them: the category filter, the search box, and anything else that
-- narrows the list, without repeating any of their logic here. Both lists come
-- in as arguments because this sits above where they are declared.
tkmb_display = { key = nil, cache = nil }

-- Search. Typing used to lag after every letter in a large library: each letter
-- filtered the whole location twice (once in the search bar, once in the list),
-- lower-cased every folder name again on each pass, and loop() copied the full
-- list on every frame. Now the filter waits for a short pause in typing, runs
-- once, keeps the lower-cased folder names, and narrows the previous result when
-- the new term only adds to the old one ("ki" -> "kic" searches the "ki" hits).
-- Requested on the forum.
tkmb_search = {
    DELAY = 0.18,                                  -- seconds of quiet before filtering
    text = nil, applied = nil, due = nil,          -- what is in the box vs what is filtered
    parent_lower = setmetatable({}, { __mode = "k" }),
    inc_base = nil, inc_term = nil, inc_result = nil,
    vis_key = nil,
}

function tkmb_search.parent_of(file)
    local lower = tkmb_search.parent_lower[file]
    if not lower then
        lower = string.lower(file.parent_folder or "")
        tkmb_search.parent_lower[file] = lower
    end
    return lower
end

-- files matching term (case-insensitive, name or folder), in the order of files.
-- base names the list being searched; when it is the same list as last time and
-- the new term contains the old one, only the previous hits can still match.
function tkmb_search.match(files, term, base)
    local lower = string.lower(term or "")
    base = tostring(base) .. "\0" .. tostring(files) .. "\0" .. #files
    local source = files
    local prev = tkmb_search.inc_term
    if tkmb_search.inc_base == base and prev and prev ~= "" and tkmb_search.inc_result
        and lower ~= prev and string.find(lower, prev, 1, true) then
        source = tkmb_search.inc_result
    end
    local hits = {}
    local find = string.find
    for index = 1, #source do
        local file = source[index]
        local name_lower = file.name_lower
        if not name_lower then
            name_lower = string.lower(file.name or "")
            file.name_lower = name_lower
        end
        if find(name_lower, lower, 1, true) or find(tkmb_search.parent_of(file), lower, 1, true) then
            hits[#hits + 1] = file
        end
    end
    tkmb_search.inc_base, tkmb_search.inc_term, tkmb_search.inc_result = base, lower, hits
    return hits
end

function tkmb_display.list(sorted, narrowed)
    if not sorted or #sorted == 0 then return narrowed or {} end
    if not narrowed or #narrowed == 0 or #narrowed >= #sorted then return sorted end
    local key = table.concat({
        tostring(#sorted), tostring(#narrowed),
        tostring(sorted[1] and sorted[1].full_path),
        tostring(narrowed[1] and narrowed[1].full_path),
    }, "\0")
    if tkmb_display.key == key and tkmb_display.cache then return tkmb_display.cache end
    local allowed = {}
    for index = 1, #narrowed do
        local file = narrowed[index]
        if file and file.full_path then allowed[file.full_path] = true end
    end
    local kept = {}
    for index = 1, #sorted do
        local file = sorted[index]
        if file and allowed[file.full_path] then kept[#kept + 1] = file end
    end
    tkmb_display.key = key
    tkmb_display.cache = kept
    return kept
end

-- Only the text tier is free for every file, so that is all the filter leans on
-- for a location it has never drawn. Everything already known refines it as you
-- go, and unknowns are kept in view rather than dropped.
function tkmb_shape.filter(files)
    local mode = tkmb_shape.mode
    if mode ~= "loop" and mode ~= "oneshot" then return files end
    local first = files[1] and files[1].full_path or ""
    local key = mode .. "\0" .. tostring(#files) .. "\0" .. first
    -- Rebuilding is a pass over the whole location, so a verdict changing under
    -- us does not rebuild on the spot: it is coalesced into one refresh a moment
    -- later, by which time a screenful of waveforms has usually landed together.
    local now = r.time_precise and r.time_precise() or os.clock()
    local stale = tkmb_shape.dirty and now >= (tkmb_shape.next_refresh or 0)
    if tkmb_shape.filter_key == key and tkmb_shape.filter_cache and not stale then
        return tkmb_shape.filter_cache
    end
    if stale then
        tkmb_shape.dirty = false
        tkmb_shape.next_refresh = now + 0.4
    end
    local kept = {}
    for index = 1, #files do
        local file = files[index]
        local kind = tkmb_shape.classify(file.full_path, file.name, file.parent_folder)
        if kind == mode or kind == "unknown" then
            kept[#kept + 1] = file
        end
    end
    tkmb_shape.filter_key = key
    tkmb_shape.filter_cache = kept
    -- Kept so the file count can say what it is holding back. A search that
    -- turns up matches you cannot see is worth explaining rather than leaving
    -- as an empty list.
    tkmb_shape.filtered_from = #files
    return kept
end

local ctx = r.ImGui_CreateContext('TK Media Browser')

-- The arrow keys walk the file list through handle_keyboard_navigation alone.
-- With ImGui's keyboard navigation on as well, two cursors moved at once: in Tree
-- view the file you had just left won the selection back for a frame and its first
-- transient played, the arrows also wandered over the folder pane and the buttons,
-- and ImGui's blue focus frame ran out of step with the selected row. Whether keys
-- reach REAPER is decided separately (SetNextFrameWantCaptureKeyboard at the end of
-- loop), so switching this off does not hand the arrows or Space to REAPER.
function tkmb_no_keyboard_nav(context)
    if not (r.ImGui_GetConfigVar and r.ImGui_SetConfigVar and r.ImGui_ConfigVar_Flags
        and r.ImGui_ConfigFlags_NavEnableKeyboard) then return end
    local flags = math.floor(r.ImGui_GetConfigVar(context, r.ImGui_ConfigVar_Flags()) or 0)
    r.ImGui_SetConfigVar(context, r.ImGui_ConfigVar_Flags(), flags & ~r.ImGui_ConfigFlags_NavEnableKeyboard())
end
tkmb_no_keyboard_nav(ctx)

local font_size = 13
local medium_font_size = 11  
local small_font_size = 9

local normal_font = nil
local medium_font = nil
local small_font = nil

ImGui_Knob_drag_y = ImGui_Knob_drag_y or {}
local BUTTON_WIDTH = 40

-- Playback State
local playback = {
    current_playing_file = "",
    selected_file = "",
    last_displayed_file = "",
    is_paused = false,
    paused_position = 0,
    playing_source = nil,
    playing_preview = nil,
    playing_path = nil,
    state = "stopped",
    auto_play = true,
    loop_play = true,
    random_play = false,
    auto_progress = false,
    min_display_time = 0,
    preview_started_at = 0,
    auto_advance_pending = false,
    auto_advance_due = 0,
    loop_start = 0,
    loop_end = 0,
    current_pitch = 0,
    current_playrate = 1.0,
    effective_playrate = 1.0,
    preview_volume = 1.0,
    use_original_speed = true,
    tape_speed = false,
    stop_on_insert = true,
    link_transport = false,
    link_start_from_editcursor = false,
    last_transport_state = 0,
    speed_manually_changed = false,
    prev_play_cursor = nil,
    pending_sync_refresh = false,
    last_sync_reference = nil,
    video_preview_track = nil,
    video_preview_item = nil,
    is_video_playback = false,
    is_midi_playback = false,
    saved_solo_states = {},
    use_exclusive_solo = true,
    sync_wait_for_next_measure = false,
    sync_start_division = "bar",
    force_beat_timebase = false,
    skip_first_silence = false,
    skip_first_silence_threshold_db = -60,
    skip_first_silence_max_scan_seconds = 10.0,
    auto_trim_silence = false,
    auto_trim_silence_threshold_db = -48,
    auto_trim_silence_padding_ms = 8,
    lufs_normalize_target = -18.0,
    preview_normalize = false,
    preview_normalize_mode = "peak",
    preview_peak_target = -3.0,
    pending_autoplay_file = nil,
    pending_autoplay_time = 0
}

lufs_cache = {}
lufs_analysis = {
    queue = {},
    active = false,
    status = "",
    last_error = ""
}

-- File & Location Management
local file_location = {
    locations = {},
    current_location = "",
    selected_location_index = 1,
    remember_last_location = true,
    current_files = {},
    last_folder_location = "",
    last_folder_index = 1,
    selected_files = {},
    last_selected_index = nil,
    flat_view = false,
    search_all = false,
    saved_folder_flat_view = false,
    custom_folder_names = {},  
    custom_folder_colors = {},
    custom_folder_images = {},
    rename_popup_location = nil,
    rename_popup_initialized = false,
    renaming_location = nil,
    renaming_initialized = false,
    collections_tree = {
        items = {},
        group_meta = {},
        subgroup_meta = {},
        subgroup2_meta = {},
        group_order = {},
        subgroup_order = {},
        subgroup2_order = {}
    },
    collections_selected_group = nil,
    collections_selected_subgroup = nil,
    collections_selected_subgroup2 = nil
}

-- Waveform & Visualization
local waveform = {
    cache = {},
    cache_file = "",
    oscilloscope_cache = {},
    oscilloscope_cache_file = "",
    spectral_cache = {},
    spectral_cache_file = "",
    spectral_store = {},
    spectral_store_loaded = false,
    spectral_store_dirty = false,
    leading_silence_cache = {},
    silence_trim_cache = {},
    peak_build_pending = {},
    peak_refresh_pending = {},
    show_spectral_view = false,
    midi_notes = {},
    midi_notes_file = "",
    midi_length = 0,
    midi_info_message = nil,  
    selection_start = 0,
    selection_end = 0,
    is_dragging = false,
    selection_active = false,
    selection_auto = false,
    monitor_sel_start = 0,
    monitor_sel_end = 0,
    monitor_file_path = "",
    normalized_sel_start = 0,
    normalized_sel_end = 0,
    grid_overlay = false,
    play_cursor_position = 0,  
    cached_length = 0,
    cached_length_file = "",
    zoom_level = 1.0,  
    scroll_offset = 0.0, 
    vertical_zoom = 1.0,
    current_pitch_hz = nil,
    current_pitch_note = nil,
    last_pitch_update = 0,
    pitch_history = {},  -- For smoothing
    stable_pitch_timer = 0,  -- Timer for how long pitch has been stable
    stable_pitch_ready = false,
    pitch_confidence = 0,
    pitch_max_deviation = 0,
    pitch_file = nil,
    slices = {},
    slice_file_path = "",
    slice_dragging = nil,
    slice_press_time = 0,
    slice_press_x = 0,
    slice_press_index = nil,
    slice_did_drag = false,
    slice_reverse = false,
    slice_no_fades = false,
    slice_selected_index = nil,
    slice_random_order = nil,
    osc_last_segment = {},
    osc_fade_start = nil,
}

OSC_FADE_TIME = 0.45

function osc_store_segment(seg)
    waveform.osc_last_segment = seg
    waveform.osc_fade_start = nil
end

function osc_fade_amount()
    if not waveform.osc_fade_start then
        waveform.osc_fade_start = r.time_precise()
    end
    local elapsed = r.time_precise() - waveform.osc_fade_start
    if elapsed >= OSC_FADE_TIME then return 0 end
    local t = 1 - (elapsed / OSC_FADE_TIME)
    return t * t
end

function draw_osc_points(draw_list, pos_x, pos_y, width, height, color, seg, scale)
    local count = seg and #seg or 0
    local center_y = pos_y + height / 2
    if count < 2 or scale <= 0.001 then
        r.ImGui_DrawList_AddLine(draw_list, pos_x, center_y, pos_x + width, center_y, color, 1)
        return
    end
    local step = width / (count - 1)
    for i = 1, count - 1 do
        local y1 = center_y + (seg[i] or 0) * scale * height / 2
        local y2 = center_y + (seg[i + 1] or 0) * scale * height / 2
        r.ImGui_DrawList_AddLine(draw_list, pos_x + (i - 1) * step, y1, pos_x + i * step, y2, color, 1)
    end
end

function draw_osc_idle(draw_list, pos_x, pos_y, width, height, color)
    draw_osc_points(draw_list, pos_x, pos_y, width, height, color, waveform.osc_last_segment, osc_fade_amount())
end

local waveform_resize_debounce = { last_pixels = -1, change_time = 0, threshold = 0.15 }

local function waveform_width_stable(pixels)
    local now = r.time_precise()
    if waveform_resize_debounce.last_pixels ~= pixels then
        waveform_resize_debounce.last_pixels = pixels
        waveform_resize_debounce.change_time = now
        return false
    end
    return (now - waveform_resize_debounce.change_time) >= waveform_resize_debounce.threshold
end

-- UI State & View Control
local ui = {
    window_x = 100,
    window_y = 100,
    remember_window_position = true,
    position_applied = false,
    last_move_time = 0,
    visible_files = {},
    selected_index = 1,
    show_oscilloscope = true,
    waveform_grid_overlay = false,
    current_view_mode = "folders",  
    list_clipper = nil,
    scroll_to_top = false,
    scroll_selected_file = false,
    reveal_tree_file = nil,
    last_playback_scroll_time = 0,
    follow_scroll_interval = 0.10,
    pitch_detection_enabled = true,
    auto_selected_category = "All",
    auto_source_location = "",
    auto_source_index = 0,
    image_viewer_open = false,
    image_viewer_path = "",
    cover_art_preview_full = false,
    waveform_preview_height = 92,
    -- Strip layout only: the nav pane and the scope get an explicit height there,
    -- because stacked regions cannot each claim 'whatever is left'.
    strip_nav_height = 160,
    folder_expanded = {},
    strip_osc_height = 110,
    is_dragging_waveform_divider = false,
    left_panel_width = 200,
    is_dragging_left_divider = false,
}

-- Available fonts (cross-platform compatible)
local available_fonts = {
    "Arial",
    "Consolas",
    "Courier New",
    "Georgia",
    "Helvetica",
    "Roboto",
    "Times New Roman",
    "Trebuchet MS",
    "Verdana",
    "Comic Sans MS",
    "Impact",
    "Lucida Console",
    "Tahoma"
}

local font_objects = {}  

-- Search & Filter
local search_filter = {
    search_history = {},
    max_search_history = 10,
    search_term = "",
    filtered_files = {},
    cached_flat_files = {},
    cached_location = "",
    last_sort_column = -1,
    last_sort_direction = 0,
    sorted_files = {},
    remembered_sort_column = -1,
    remembered_sort_direction = 0,
    _presorted = false
}

local function clear_sort_cache()
    search_filter.sorted_files = {}
    search_filter.last_sort_column = -1
    search_filter.last_sort_direction = 0
    search_filter._presorted = false
    search_filter._search_render_key = nil
    search_filter._search_render_cache = nil
end

local saved_searches = {
    items = {},
    renaming_index = nil,
    renaming_initialized = false,
    pending_save_popup = false,
    pending_save_name = "",
    pending_commit = false,
    previous_view_mode = nil
}

-- Cache Management
local cache_mgmt = {
    scan_message = "",
    message_timer = nil,
    loading_files = false,
    scan_progress = 0,
    last_scan_time = 0,
    total_files = 0,
    processed_files = 0,
    show_progress = false
}

local cached_metadata = {}
local table_reset_id = 0
local table_columns_fitted = false

local insert_state = {
    current_item_length = 0,
    current_item_start = 0,
    disable_fades = true,
    is_dragging = false,
    drop_file = nil,
    drop_track = nil,
    drop_lane = nil,
    drop_new_lane = false,
    is_midi = false,
    native_drag_started = false,
    native_hover_hwnd = nil,
    native_hover_since = nil,
    win_rect = nil
}

-- Plugin/Tool State
local plugin_state = {
    use_reasynth = false,
    use_numa_player = false,
    numa_player_installed = false,
    is_random_pitch_active = false,
    random_pitch_timer = 0,
    random_speed = 10,
    TKFXB_state = false
}

-- UI Settings & Appearance
local ui_settings = {
    -- Layout & Dimensions
    BASE_HEIGHT = 110,
    OSCILLOSCOPE_HEIGHT = 60,
    SLIDERS_HEIGHT = 78,
    browser_width = 400,
    browser_height = 530,
    column1 = 0,
    column2 = 80,
    column3 = 150,
    column4 = 200,
    column5 = 220,
    
    file_browser_open = false,
    browser_position_left = true,
    right_click_location = nil,
    rename_popup_open = false,
    new_name = "",
    rename_inline_text = "",
    
    dark_gray = 0x303030FF,
    hover_gray = 0x606060FF,
    active_gray = 0x404040FF,
    light_gray = 0xA0A0A0FF,
    
    window_bg_brightness = 0.12,
    window_opacity = 0.94,
    text_brightness = 1.0,
    grid_brightness = 1.0,
    button_brightness = 0.25,
    button_text_brightness = 1.0,
    waveform_hue = 0.55,
    waveform_thickness = 1.0,
    waveform_resolution_multiplier = 2.0,
    accent_hue = 0.55,
    selection_hue = 0.16,
    selection_saturation = 1.0,
    follow_tk_theme = false,
    show_cover_art = true,
    show_waveform_bg = true,
    show_folder_add_buttons = true,
    flatten_search_results = false,
    folder_pane_match_results = true,
    folder_pane_left_align = false,
    group_by_folder = false,
    show_progress_bar = true,
    show_waveform_panel = true,
    double_click_insert = true,
    show_tag_strip = true,
    tag_strip_open = true,
    folder_grid = false,
    folder_tile_size = 96,
    strip_layout = false,
    time_display_compact = false,
    hide_scrollbar = false,  
    pass_keys_to_reaper = false,
    compact_view = false,
    selected_font = "Arial",  
    button_height = 25,
    use_numaplayer = false,
    numaplayer_preset = "",
    use_selected_track_for_midi = false,
    use_selected_track_for_audio = false,
    slice_sensitivity = 0.5,
    saved_search_no_jump = true,
    pitch_stability_time_sec = 0.6,
    pitch_update_interval_sec = 0.2,
    pitch_consistency_tolerance = 0.15,
    pitch_history_size = 5,
    pitch_note_change_tolerance = 0.05,
    
    pushed_color = 0,
    audio_buffer = {},
    buffer_size = 2048,
    last_audio_update = 0,
    
    visible_columns = {
        name = true,
        wave = false,
        category = false,
        type = true,
        size = true,
        duration = true,
        sample_rate = true,
        channels = true,
        bpm = true,
        lufs = false,
        key = true,
        artist = false,
        album = false,
        title = false,
        track = false,
        year = false,
        genre = false,
        comment = false,
        composer = false,
        publisher = false,
        timesignature = false,
        bitrate = false,
        bitspersample = false,
        encoder = false,
        copyright = false,
        desc = false,
        originator = false,
        originatorref = false,
        date = false,
        time = false,
        umid = false
    },

    filter_audio = true,
    filter_midi = true,
    filter_video = false,
    filter_image = false
}

local FOLDER_ICON = ""
local FILE_ICON = ""
local file_types = {
    wav = "REAPER_MEDIAFOLDER",
    mp3 = "REAPER_MEDIAFOLDER",
    midi = "REAPER_MEDIAFOLDER",
    mid = "REAPER_MEDIAFOLDER",
    aif = "REAPER_MEDIAFOLDER",
    aiff = "REAPER_MEDIAFOLDER",
    flac = "REAPER_MEDIAFOLDER",
    ogg = "REAPER_MEDIAFOLDER",
    wma = "REAPER_MEDIAFOLDER",
    m4a = "REAPER_MEDIAFOLDER",
    aac = "REAPER_MEDIAFOLDER",
    mp4 = "REAPER_VIDEOFOLDER",
    mov = "REAPER_VIDEOFOLDER",
    avi = "REAPER_VIDEOFOLDER",
    wmv = "REAPER_VIDEOFOLDER",
    mkv = "REAPER_VIDEOFOLDER",
    gif = "REAPER_VIDEOFOLDER",  
    jpg = "REAPER_IMAGEFOLDER",
    jpeg = "REAPER_IMAGEFOLDER",
    png = "REAPER_IMAGEFOLDER",
    bmp = "REAPER_IMAGEFOLDER"
}
local texture_cache = {}
local cover_data_cache = {}
local cover_path_cache = {}
local bad_cover_cache = {}
local last_cover_img = nil
local last_cover_path = nil

function cover_file_stat(file_path)
    if r.JS_File_Stat then
        local ok, size, mode, atime, mtime = r.JS_File_Stat(file_path)
        if ok then
            return size or 0, mtime or 0
        end
    end
    local file = io.open(file_path, "rb")
    if not file then return 0, 0 end
    local size = file:seek("end") or 0
    file:close()
    return size, 0
end

function cover_hash(value)
    local hash = 5381
    for i = 1, #value do
        hash = ((hash * 33) + value:byte(i)) % 2147483647
    end
    return string.format("%08x", hash)
end

function cover_cache_key(file_path)
    local size, mtime = cover_file_stat(file_path)
    return cover_hash(file_path .. "|" .. tostring(size) .. "|" .. tostring(mtime))
end

function read_be32_str(data, pos)
    if not data or pos + 3 > #data then return nil end
    local b1, b2, b3, b4 = data:byte(pos, pos + 3)
    return b1 * 16777216 + b2 * 65536 + b3 * 256 + b4
end

function read_le32_file(file)
    local data = file:read(4)
    if not data or #data < 4 then return nil end
    local b1, b2, b3, b4 = data:byte(1, 4)
    return b1 + b2 * 256 + b3 * 65536 + b4 * 16777216
end

function read_syncsafe_str(data, pos)
    if not data or pos + 3 > #data then return nil end
    local b1, b2, b3, b4 = data:byte(pos, pos + 3)
    return b1 * 2097152 + b2 * 16384 + b3 * 128 + b4
end

function cover_image_ext(mime, data)
    if data and data:sub(1, 8) == "\137PNG\r\n\26\n" then return ".png" end
    if data and data:sub(1, 2) == "\255\216" then return ".jpg" end
    if mime and mime:lower():find("png", 1, true) then return ".png" end
    if mime and mime:lower():find("jpeg", 1, true) then return ".jpg" end
    if mime and mime:lower():find("jpg", 1, true) then return ".jpg" end
    return nil
end

function is_valid_cover_image_file(path)
    local file = io.open(path, "rb")
    if not file then return false end
    local header = file:read(8) or ""
    file:close()
    return header:sub(1, 8) == "\137PNG\r\n\26\n" or header:sub(1, 2) == "\255\216"
end

function parse_id3_apic(tag_data, version)
    if not tag_data then return nil, nil end
    local pos = 1
    local len = #tag_data
    while pos + 10 <= len do
        local frame_id = tag_data:sub(pos, pos + 3)
        if frame_id == "\0\0\0\0" then break end
        local frame_size = version == 4 and read_syncsafe_str(tag_data, pos + 4) or read_be32_str(tag_data, pos + 4)
        if not frame_size or frame_size <= 0 or pos + 10 + frame_size > len + 1 then break end
        if frame_id == "APIC" then
            local frame = tag_data:sub(pos + 10, pos + 10 + frame_size - 1)
            local rest = frame:sub(2)
            local mime_end = rest:find("\0", 1, true)
            if mime_end then
                local mime = rest:sub(1, mime_end - 1)
                local after_mime = rest:sub(mime_end + 1)
                local search_area = after_mime:sub(2)
                local jpg_pos = search_area:find("\255\216", 1, true)
                local png_pos = search_area:find("\137PNG", 1, true)
                local img_pos = nil
                if jpg_pos and png_pos then
                    img_pos = math.min(jpg_pos, png_pos)
                else
                    img_pos = jpg_pos or png_pos
                end
                if img_pos then
                    local data = search_area:sub(img_pos)
                    local ext = cover_image_ext(mime, data)
                    if ext then
                        return ext == ".png" and "image/png" or "image/jpeg", data
                    end
                end
            end
        end
        pos = pos + 10 + frame_size
    end
    return nil, nil
end

function get_wav_id3_chunk(file_path)
    local file = io.open(file_path, "rb")
    if not file then return nil end
    if file:read(4) ~= "RIFF" then file:close() return nil end
    file:read(4)
    if file:read(4) ~= "WAVE" then file:close() return nil end
    local file_size = file:seek("end") or 0
    file:seek("set", 12)
    while file:seek() < file_size do
        local chunk_id = file:read(4)
        if not chunk_id or #chunk_id < 4 then break end
        local chunk_size = read_le32_file(file)
        if not chunk_size then break end
        if chunk_id == "ID3 " or chunk_id == "id3 " then
            local data = file:read(chunk_size)
            file:close()
            return data
        end
        file:seek("cur", chunk_size)
        if chunk_size % 2 ~= 0 then file:seek("cur", 1) end
    end
    file:close()
    return nil
end

function extract_id3_cover(file_path)
    local file = io.open(file_path, "rb")
    if not file then return nil, nil end
    local header = file:read(10) or ""
    file:close()
    local tag_data = nil
    if #header >= 10 and header:sub(1, 3) == "ID3" then
        local tag_size = read_syncsafe_str(header, 7)
        if tag_size and tag_size > 0 then
            file = io.open(file_path, "rb")
            if file then
                tag_data = file:read(10 + tag_size)
                file:close()
            end
        end
    elseif header:sub(1, 4) == "RIFF" then
        tag_data = get_wav_id3_chunk(file_path)
    end
    if tag_data and #tag_data >= 10 and tag_data:sub(1, 3) == "ID3" then
        local version = tag_data:byte(4)
        local tag_size = read_syncsafe_str(tag_data, 7)
        if tag_size and tag_size > 0 then
            return parse_id3_apic(tag_data:sub(11, 10 + tag_size), version)
        end
    end
    return nil, nil
end

function extract_flac_cover(file_path)
    local file = io.open(file_path, "rb")
    if not file then return nil, nil end
    if file:read(4) ~= "fLaC" then file:close() return nil, nil end
    while true do
        local header = file:read(4)
        if not header or #header < 4 then break end
        local b1, b2, b3, b4 = header:byte(1, 4)
        local is_last = b1 >= 128
        local block_type = b1 % 128
        local size = b2 * 65536 + b3 * 256 + b4
        local data = file:read(size) or ""
        if block_type == 6 then
            local pos = 5
            local mime_len = read_be32_str(data, pos)
            if not mime_len then break end
            pos = pos + 4
            local mime = data:sub(pos, pos + mime_len - 1)
            pos = pos + mime_len
            local desc_len = read_be32_str(data, pos)
            if not desc_len then break end
            pos = pos + 4 + desc_len + 16
            local pic_len = read_be32_str(data, pos)
            if not pic_len then break end
            pos = pos + 4
            local image_data = data:sub(pos, pos + pic_len - 1)
            file:close()
            if cover_image_ext(mime, image_data) then
                return mime, image_data
            end
            return nil, nil
        end
        if is_last then break end
    end
    file:close()
    return nil, nil
end

function read_le32_str(data, pos)
    if not data or pos + 3 > #data then return nil end
    local b1, b2, b3, b4 = data:byte(pos, pos + 3)
    return b1 + b2 * 256 + b3 * 65536 + b4 * 16777216
end

function base64_decode(s)
    local b64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
    local dec = {}
    for i = 1, #b64 do dec[b64:sub(i, i)] = i - 1 end
    local out, acc, bits = {}, 0, 0
    for c in s:gmatch(".") do
        local v = dec[c]
        if v then
            acc = acc * 64 + v
            bits = bits + 6
            if bits >= 8 then
                bits = bits - 8
                out[#out + 1] = string.char(math.floor(acc / (2 ^ bits)) % 256)
            end
        end
    end
    return table.concat(out)
end

function extract_ogg_cover(file_path)
    local file = io.open(file_path, "rb")
    if not file then return nil, nil end
    if file:read(4) ~= "OggS" then file:close() return nil, nil end
    file:seek("set", 0)
    local target_serial = nil
    local packet_chunks = {}
    local comment_data = nil
    local bytes_read = 0
    while bytes_read < 10 * 1024 * 1024 do
        local capture = file:read(4)
        if not capture or capture ~= "OggS" then break end
        bytes_read = bytes_read + 4
        local hdr = file:read(23)
        if not hdr or #hdr < 23 then break end
        bytes_read = bytes_read + 23
        local serial = read_le32_str(hdr, 11)
        local nseg = hdr:byte(23) or 0
        if target_serial == nil then target_serial = serial end
        local segtab = file:read(nseg) or ""
        bytes_read = bytes_read + nseg
        local dsize = 0
        for i = 1, nseg do dsize = dsize + (segtab:byte(i) or 0) end
        local data = dsize > 0 and file:read(dsize) or ""
        bytes_read = bytes_read + dsize
        if serial == target_serial then
            local sp = 1
            for i = 1, nseg do
                local sl = segtab:byte(i) or 0
                packet_chunks[#packet_chunks + 1] = data:sub(sp, sp + sl - 1)
                sp = sp + sl
                if sl < 255 then
                    local pkt = table.concat(packet_chunks)
                    packet_chunks = {}
                    if pkt:sub(1, 8) == "OpusTags" then
                        comment_data = pkt:sub(9) break
                    elseif pkt:sub(1, 7) == "\x03vorbis" then
                        comment_data = pkt:sub(8) break
                    end
                end
            end
        end
        if comment_data then break end
    end
    file:close()
    if not comment_data or #comment_data < 8 then return nil, nil end
    local pos = 1
    local vlen = read_le32_str(comment_data, pos)
    if not vlen then return nil, nil end
    pos = pos + 4 + vlen
    if #comment_data < pos + 3 then return nil, nil end
    local count = read_le32_str(comment_data, pos)
    if not count then return nil, nil end
    pos = pos + 4
    for _ = 1, count do
        if #comment_data < pos + 3 then break end
        local tlen = read_le32_str(comment_data, pos)
        if not tlen then break end
        pos = pos + 4
        if tlen < 1 or pos + tlen - 1 > #comment_data then break end
        local tag = comment_data:sub(pos, pos + tlen - 1)
        pos = pos + tlen
        local eq = tag:find("=", 1, true)
        if eq and tag:sub(1, eq - 1):upper() == "METADATA_BLOCK_PICTURE" then
            local decoded = base64_decode(tag:sub(eq + 1))
            if decoded and #decoded > 32 then
                local p = 5
                local ml = read_be32_str(decoded, p)
                if ml then
                    p = p + 4
                    local mime = decoded:sub(p, p + ml - 1)
                    p = p + ml
                    local dl = read_be32_str(decoded, p)
                    if dl then
                        p = p + 4 + dl + 16
                        local il = read_be32_str(decoded, p)
                        if il then
                            p = p + 4
                            local image_data = decoded:sub(p, p + il - 1)
                            if cover_image_ext(mime, image_data) then
                                return mime, image_data
                            end
                        end
                    end
                end
            end
        end
    end
    return nil, nil
end

function save_cover_data_to_cache(file_path, mime, data)
    local ext = cover_image_ext(mime, data)
    if not ext then return nil end
    local out_path = cover_art_cache_dir .. cover_cache_key(file_path) .. ext
    if not r.file_exists(out_path) then
        local file = io.open(out_path, "wb")
        if not file then return nil end
        file:write(data)
        file:close()
    end
    if is_valid_cover_image_file(out_path) then
        return out_path
    end
    os.remove(out_path)
    return nil
end

function find_folder_cover(file_path)
    local dir = file_path:match("^(.*[/\\])") or ""
    if dir == "" then return nil end
    local names = {"cover.jpg", "cover.jpeg", "cover.png", "folder.jpg", "folder.jpeg", "folder.png"}
    for _, name in ipairs(names) do
        local path = dir .. name
        if r.file_exists(path) and is_valid_cover_image_file(path) then
            return path
        end
    end
    return nil
end

function get_cover_image_path(file_path)
    if not file_path or file_path == "" or bad_cover_cache[file_path] then return nil end
    if cover_path_cache[file_path] ~= nil then
        return cover_path_cache[file_path] or nil
    end
    local key = cover_cache_key(file_path)
    for _, ext in ipairs({".jpg", ".png"}) do
        local cached_path = cover_art_cache_dir .. key .. ext
        if r.file_exists(cached_path) and is_valid_cover_image_file(cached_path) then
            cover_path_cache[file_path] = cached_path
            return cached_path
        end
    end
    local mime, data = extract_id3_cover(file_path)
    if not data then mime, data = extract_flac_cover(file_path) end
    if not data then mime, data = extract_ogg_cover(file_path) end
    if data then
        cover_data_cache[file_path] = {mime = mime, data = data}
        local cached_path = save_cover_data_to_cache(file_path, mime, data)
        if cached_path then
            cover_path_cache[file_path] = cached_path
            return cached_path
        end
    end
    local folder_cover = find_folder_cover(file_path)
    if folder_cover then
        cover_path_cache[file_path] = folder_cover
        return folder_cover
    end
    cover_path_cache[file_path] = false
    return nil
end

function release_cover_image()
    if last_cover_img and r.ImGui_DestroyImage then
        r.ImGui_DestroyImage(last_cover_img)
    end
    last_cover_img = nil
    last_cover_path = nil
end

function load_cover_image(file_path)
    if not r.ImGui_CreateImage then return nil end
    local cover_path = get_cover_image_path(file_path)
    if not cover_path then
        release_cover_image()
        return nil
    end
    if last_cover_path ~= cover_path then
        release_cover_image()
        if not is_valid_cover_image_file(cover_path) then
            bad_cover_cache[file_path] = true
            return nil
        end
        local ok, image = pcall(r.ImGui_CreateImage, cover_path)
        if ok and image then
            last_cover_img = image
            last_cover_path = cover_path
            if r.ImGui_Attach then
                r.ImGui_Attach(ctx, image)
            end
        else
            bad_cover_cache[file_path] = true
            return nil
        end
    end
    return last_cover_img
end

-- Folder cover thumbnails. An ImGui texture is uncompressed: a 1500x1500 cover costs 9 MB,
-- and a grid of 32 locations full of those is a third of a gigabyte. So the grid never hands
-- ImGui an original - LICE scales each cover down once, the result is written to
-- CACHE/folder_thumbs, and only that is ever loaded. The cache key carries the source's size
-- and modification time, so replacing an image rebuilds its thumbnail on its own.
tkmb_thumb = {
    dir = cache_dir .. "folder_thumbs" .. sep,
    tex = {},      -- thumbnail path -> ImGui image, or false when it would not decode
    made = {},     -- source path -> thumbnail path, or false when it could not be made
    auto = {},     -- folder -> auto-detected cover, or false when the folder has none
    budget = 0,
    SIZE = 192,
}
r.RecursiveCreateDirectory(tkmb_thumb.dir, 0)

-- What ReaImGui can actually turn into a texture: it decodes what stb_image decodes, and
-- there is no webp reader in it. Such a file has to be kept away from ImGui_CreateImage
-- entirely - a pcall around that call does not help, because the decode happens inside
-- ImGui after the call has returned, so the failure arrives as a ReaScript error dialog
-- rather than as a value this code could check. That is also why it repeats every frame the
-- thumbnail is on screen. Same list and same reasoning as TK Workbench's media browser.
tkmb_thumb.DISPLAYABLE = { png = true, jpg = true, jpeg = true, bmp = true }

function tkmb_thumb.can_display(path)
    if not path or path == "" then return false end
    return tkmb_thumb.DISPLAYABLE[(path:match("%.([%w]+)$") or ""):lower()] == true
end

function tkmb_thumb.can_scale()
    return (r.JS_LICE_CreateBitmap and r.JS_LICE_ScaledBlit and r.JS_LICE_WritePNG
        and r.JS_LICE_GetWidth and r.JS_LICE_GetHeight and r.JS_LICE_DestroyBitmap) and true or false
end

function tkmb_thumb.loader_for(src)
    local ext = (src:match("%.([%w]+)$") or ""):lower()
    if ext == "png" then return r.JS_LICE_LoadPNG end
    if ext == "jpg" or ext == "jpeg" then return r.JS_LICE_LoadJPG end
    return nil
end

-- Returns the thumbnail to draw, building it only while this frame still has budget.
-- Rescaling decodes the whole image, which is far too slow to do for a grid in one frame, so
-- a couple are made per frame and the rest fill in over the next few - the same drip the Wave
-- column uses for peaks. Formats LICE cannot read fall back to the original file.
function tkmb_thumb.path_for(src)
    if not src or src == "" then return nil end
    local known = tkmb_thumb.made[src]
    if known ~= nil then return known or nil end

    local loader = tkmb_thumb.can_scale() and tkmb_thumb.loader_for(src) or nil
    if not loader then
        -- Falling back to the original is only safe for what ImGui can decode itself.
        -- This is where a cover.webp used to slip through.
        if not tkmb_thumb.can_display(src) then
            tkmb_thumb.made[src] = false
            return nil
        end
        tkmb_thumb.made[src] = src
        return src
    end
    local out = tkmb_thumb.dir .. cover_cache_key(src) .. ".png"
    if r.file_exists(out) then
        tkmb_thumb.made[src] = out
        return out
    end
    if tkmb_thumb.budget <= 0 then return nil end
    tkmb_thumb.budget = tkmb_thumb.budget - 1

    local ok, bm = pcall(loader, src)
    if not ok or not bm then tkmb_thumb.made[src] = false return nil end
    local w = r.JS_LICE_GetWidth(bm) or 0
    local h = r.JS_LICE_GetHeight(bm) or 0
    local written = false
    if w >= 1 and h >= 1 then
        local scale = math.min(tkmb_thumb.SIZE / w, tkmb_thumb.SIZE / h, 1)
        local dw = math.max(1, math.floor(w * scale + 0.5))
        local dh = math.max(1, math.floor(h * scale + 0.5))
        local dst = r.JS_LICE_CreateBitmap(true, dw, dh)
        if dst then
            pcall(r.JS_LICE_ScaledBlit, dst, 0, 0, dw, dh, bm, 0, 0, w, h, 1.0, "COPY")
            pcall(r.JS_LICE_WritePNG, out, dst, false)
            written = r.file_exists(out)
            pcall(r.JS_LICE_DestroyBitmap, dst)
        end
    end
    pcall(r.JS_LICE_DestroyBitmap, bm)
    tkmb_thumb.made[src] = written and out or false
    return written and out or nil
end

function tkmb_thumb.texture(src)
    local path = tkmb_thumb.path_for(src)
    if not path then return nil end
    local cached = tkmb_thumb.tex[path]
    if cached == false then return nil end
    if cached then
        if not r.ImGui_ValidatePtr then return cached end
        local ok, valid = pcall(r.ImGui_ValidatePtr, cached, "ImGui_Image*")
        if ok and valid then return cached end
        tkmb_thumb.tex[path] = nil
    end
    if not r.ImGui_CreateImage then return nil end
    if not tkmb_thumb.can_display(path) then
        tkmb_thumb.tex[path] = false
        return nil
    end
    local ok, img = pcall(r.ImGui_CreateImage, path)
    if ok and img then
        if r.ImGui_Attach then pcall(r.ImGui_Attach, ctx, img) end
        tkmb_thumb.tex[path] = img
        return img
    end
    tkmb_thumb.tex[path] = false
    return nil
end

-- A file called cover.* in the folder is used unless an image was picked by hand, so packs
-- that ship their own artwork light up without anyone choosing anything.
function tkmb_thumb.cover_in(folder)
    if not r.EnumerateFiles or not folder or folder == "" then return nil end
    local rank = { png = 1, jpg = 2, jpeg = 3, bmp = 4, gif = 5 }
    local best, best_rank = nil, 99
    local i = 0
    while true do
        local fn = r.EnumerateFiles(folder, i)
        if not fn then break end
        local stem, ext = fn:match("^(.*)%.([%w]+)$")
        if stem and stem:lower() == "cover" then
            local rk = rank[ext:lower()]
            -- No catch-all rank: an unranked extension is one ImGui cannot decode, and
            -- picking it here is what put a cover.webp in front of ImGui_CreateImage.
            if rk and rk < best_rank then best, best_rank = folder .. sep .. fn, rk end
        end
        i = i + 1
    end
    return best
end

function tkmb_thumb.for_folder(location)
    local chosen = file_location.custom_folder_images[location]
    if chosen and chosen ~= "" then
        return tkmb_thumb.can_display(chosen) and chosen or nil
    end
    local found = tkmb_thumb.auto[location]
    if found == nil then
        found = tkmb_thumb.cover_in(location) or false
        tkmb_thumb.auto[location] = found
    end
    return found or nil
end

function tkmb_thumb.forget(location)
    local src = file_location.custom_folder_images[location]
    if src then tkmb_thumb.made[src] = nil end
    tkmb_thumb.auto[location] = nil
end

function draw_cover_art_preview(file_path)
    if not ui_settings.show_cover_art then return end
    local image = load_cover_image(file_path)
    if not image then return end
    local img_w, img_h = 1, 1
    if r.ImGui_Image_GetSize then
        local ok_size, w, h = pcall(r.ImGui_Image_GetSize, image)
        if ok_size then img_w, img_h = w, h end
    end
    if not img_w or not img_h or img_w <= 0 or img_h <= 0 then
        img_w, img_h = 1, 1
    end
    local avail_w = r.ImGui_GetContentRegionAvail(ctx)
    local max_size = math.min(130, math.max(40, avail_w))
    local aspect = img_w / img_h
    local draw_w, draw_h = max_size, max_size
    if aspect > 1 then
        draw_h = draw_w / aspect
    else
        draw_w = draw_h * aspect
    end
    local cursor_x = r.ImGui_GetCursorPosX(ctx)
    local offset_x = math.max(0, (avail_w - draw_w) * 0.5)
    if offset_x > 0 then
        r.ImGui_SetCursorPosX(ctx, cursor_x + offset_x)
    end
    -- A texture that cannot be drawn is dropped rather than allowed to raise: the cover is
    -- decoration, and losing the whole browser over it is the wrong trade.
    if not pcall(r.ImGui_Image, ctx, image, draw_w, draw_h) then
        release_cover_image()
        bad_cover_cache[file_path] = true
    end
    r.ImGui_SetCursorPosX(ctx, cursor_x)
    r.ImGui_Spacing(ctx)
end

function open_image_viewer(path)
    if not path or path == "" then return end
    ui.image_viewer_open = true
    ui.image_viewer_path = path
end

function draw_cover_art_overlay(draw_list, file_path, x, y, w, h)
    if not ui_settings.show_cover_art or not r.ImGui_DrawList_AddImage then ui.cover_art_preview_full = false return false end
    local image = load_cover_image(file_path)
    if not image then ui.cover_art_preview_full = false return false end
    local img_w, img_h = 1, 1
    if r.ImGui_Image_GetSize then
        local ok_size, w, h = pcall(r.ImGui_Image_GetSize, image)
        if ok_size then img_w, img_h = w, h end
    end
    if not img_w or not img_h or img_w <= 0 or img_h <= 0 then
        img_w, img_h = 1, 1
    end
    local mx, my = r.ImGui_GetMousePos(ctx)
    local clicked = r.ImGui_IsMouseClicked(ctx, 0)
    local aspect = img_w / img_h
    if ui.cover_art_preview_full then
        r.ImGui_DrawList_AddRectFilled(draw_list, x, y, x + w, y + h, 0x000000DD, 0)
        local pad = 8
        local max_w = math.max(1, w - pad * 2)
        local max_h = math.max(1, h - pad * 2)
        local draw_w, draw_h = max_w, max_w / aspect
        if draw_h > max_h then
            draw_h = max_h
            draw_w = draw_h * aspect
        end
        local draw_x = x + (w - draw_w) * 0.5
        local draw_y = y + (h - draw_h) * 0.5
        r.ImGui_DrawList_AddImage(draw_list, image, draw_x, draw_y, draw_x + draw_w, draw_y + draw_h, 0, 0, 1, 1, 0xFFFFFFFF)
        local btn_size = 16
        local btn_x = x + w - btn_size - 5
        local btn_y = y + 5
        local hovered = mx >= btn_x and mx <= btn_x + btn_size and my >= btn_y and my <= btn_y + btn_size
        local zoom_x = btn_x - btn_size - 4
        local zoom_hovered = mx >= zoom_x and mx <= zoom_x + btn_size and my >= btn_y and my <= btn_y + btn_size
        r.ImGui_DrawList_AddRectFilled(draw_list, zoom_x, btn_y, zoom_x + btn_size, btn_y + btn_size, zoom_hovered and 0xFFFFFF44 or 0x00000088, 3)
        r.ImGui_DrawList_AddRect(draw_list, zoom_x, btn_y, zoom_x + btn_size, btn_y + btn_size, 0xFFFFFFFF, 3, 0, 1)
        local icon_col = zoom_hovered and 0xFFFFFFFF or 0xDDDDDDFF
        r.ImGui_DrawList_AddCircle(draw_list, zoom_x + 7, btn_y + 7, 4, icon_col, 0, 1.3)
        r.ImGui_DrawList_AddLine(draw_list, zoom_x + 10, btn_y + 10, zoom_x + 13, btn_y + 13, icon_col, 1.3)
        r.ImGui_DrawList_AddRectFilled(draw_list, btn_x, btn_y, btn_x + btn_size, btn_y + btn_size, hovered and 0xFFFFFF44 or 0x00000088, 3)
        r.ImGui_DrawList_AddRect(draw_list, btn_x, btn_y, btn_x + btn_size, btn_y + btn_size, 0xFFFFFFFF, 3, 0, 1)
        r.ImGui_DrawList_AddLine(draw_list, btn_x + 4, btn_y + 8, btn_x + 12, btn_y + 8, 0xFFFFFFFF, 1.5)
        if zoom_hovered and clicked then
            open_image_viewer(last_cover_path or get_cover_image_path(file_path))
        elseif hovered and clicked then
            ui.cover_art_preview_full = false
        end
        return true
    end
    local box = math.min(64, math.max(32, math.min(w * 0.24, h - 10)))
    local box_x = x + w - box - 6
    local box_y = y + h - box - 6
    local hovered = mx >= box_x and mx <= box_x + box and my >= box_y and my <= box_y + box
    r.ImGui_DrawList_AddRectFilled(draw_list, box_x - 2, box_y - 2, box_x + box + 2, box_y + box + 2, hovered and 0x000000CC or 0x00000099, 4)
    local draw_w, draw_h = box, box / aspect
    if draw_h > box then
        draw_h = box
        draw_w = draw_h * aspect
    end
    local draw_x = box_x + (box - draw_w) * 0.5
    local draw_y = box_y + (box - draw_h) * 0.5
    r.ImGui_DrawList_AddImage(draw_list, image, draw_x, draw_y, draw_x + draw_w, draw_y + draw_h, 0, 0, 1, 1, 0xFFFFFFFF)
    r.ImGui_DrawList_AddRect(draw_list, box_x - 2, box_y - 2, box_x + box + 2, box_y + box + 2, hovered and 0xFFFFFFFF or 0xFFFFFFAA, 4, 0, 1)
    if hovered and clicked then
        ui.cover_art_preview_full = true
    end
    return false
end

function draw_cover_art_for_preview(draw_list, x, y, w, h)
    local file_path = playback.current_playing_file
    if not file_path or file_path == "" then ui.cover_art_preview_full = false return false end
    local ext = file_path:match("%.([^%.]+)$")
    if not ext then ui.cover_art_preview_full = false return false end
    ext = ext:lower()
    if ext == "mid" or ext == "midi" or file_types[ext] ~= "REAPER_MEDIAFOLDER" then ui.cover_art_preview_full = false return false end
    return draw_cover_art_overlay(draw_list, file_path, x, y, w, h)
end

local function hsv_to_color(hue, saturation, value, alpha)
    saturation = saturation or 1.0
    value = value or 1.0
    alpha = alpha or 1.0
    if tkmb_tk.on and hue == tkmb_tk.acc_h then
        -- following TK Theme: full strength is the theme's own accent, not a pure hue
        saturation = saturation * tkmb_tk.acc_s
        value = value * tkmb_tk.acc_v
    end
    
    local red, green, blue
    local i = math.floor(hue * 6)
    local f = hue * 6 - i
    local p = value * (1 - saturation)
    local q = value * (1 - f * saturation)
    local t = value * (1 - (1 - f) * saturation)
    
    i = i % 6
    if i == 0 then red, green, blue = value, t, p
    elseif i == 1 then red, green, blue = q, value, p
    elseif i == 2 then red, green, blue = p, value, t
    elseif i == 3 then red, green, blue = p, q, value
    elseif i == 4 then red, green, blue = t, p, value
    else red, green, blue = value, p, q
    end
    
    return r.ImGui_ColorConvertDouble4ToU32(red, green, blue, alpha)
end

-- TK Theme: its colours, when "Follow TK Theme" is on (Settings, GUI Styling).
-- TK Theme's settings window writes them by role to Data/TK Theme/palette.txt and counts
-- each change in an ExtState, so the browser follows a new look, accent or colour live.
-- The browser keeps its own black-to-white model: following puts the brightness of the
-- theme's colours in the five brightness settings and the accent's hue in the two hues,
-- and every grey drawn from them is tinted along the theme's own colours (grey()).
-- Your own values are kept and saved as they were; off again, they come back.
tkmb_tk = { on = false, rev = nil, started = false, own = {}, set = {}, curve = nil,
            acc_h = -1, acc_s = 1, acc_v = 1 }
tkmb_tk.roles = {
    window_bg_brightness = "panel", text_brightness = "text", grid_brightness = "soft",
    button_brightness = "raised", button_text_brightness = "text",
}
tkmb_tk.hues = { "accent_hue", "selection_hue" }

function tkmb_tk.read()
    local f = io.open(r.GetResourcePath() .. "/Data/TK Theme/palette.txt", "rb")
    if not f then return nil end
    local text = f:read("a")
    f:close()
    local p = {}
    for k, hex in text:gmatch("([%w_]+)=#(%x%x%x%x%x%x)") do p[k] = tonumber(hex, 16) end
    if not (p.panel and p.base and p.raised and p.glass and p.ink and p.text and p.accent) then return nil end
    p.soft = p.soft or p.text
    p.dim = p.dim or p.text
    return p
end

function tkmb_tk.lum(c)
    return (((c >> 16) & 255) * 0.299 + ((c >> 8) & 255) * 0.587 + (c & 255) * 0.114) / 255
end

function tkmb_tk.mix(a, b, t)
    local out = 0
    for sh = 16, 0, -8 do
        local x, y = (a >> sh) & 255, (b >> sh) & 255
        out = out | (math.floor(x + (y - x) * t + 0.5) << sh)
    end
    return out
end

-- A grey of brightness v, 0..1. Following TK Theme, the theme's colour of that brightness:
-- each role sits at its own brightness on a line from black to white, and a grey between
-- two of them is mixed from those two. The brightness settings hold exactly those
-- brightnesses, so the window, text and buttons get the theme's colours unchanged.
function tkmb_tk.grey(v, a)
    a = a or 1.0
    if not tkmb_tk.on then return r.ImGui_ColorConvertDouble4ToU32(v, v, v, a) end
    v = math.max(0, math.min(1, v))
    local pts = tkmb_tk.curve
    local c
    if v <= pts[1].l then
        c = tkmb_tk.mix(0, pts[1].c, pts[1].l > 0 and v / pts[1].l or 1)
    elseif v >= pts[#pts].l then
        local l = pts[#pts].l
        c = tkmb_tk.mix(pts[#pts].c, 0xFFFFFF, l < 1 and (v - l) / (1 - l) or 0)
    else
        for i = 1, #pts - 1 do
            local lo, hi = pts[i], pts[i + 1]
            if v <= hi.l then
                c = tkmb_tk.mix(lo.c, hi.c, (v - lo.l) / (hi.l - lo.l))
                break
            end
        end
    end
    return (c << 8) | math.floor(math.max(0, math.min(1, a)) * 255 + 0.5)
end

-- What save_options writes: your own value while the theme's is showing.
function tkmb_tk.saved(key)
    if tkmb_tk.on and tkmb_tk.own[key] ~= nil then return tkmb_tk.own[key] end
    return ui_settings[key]
end

function tkmb_tk.restore()
    for k, v in pairs(tkmb_tk.own) do ui_settings[k] = v end
    tkmb_tk.on = false
end

-- Each frame before the window is drawn: one GetExtState, a rebuild only on a change.
function tkmb_tk.apply(force)
    if not tkmb_tk.started then
        tkmb_tk.started = true
        force = true
    end
    if not ui_settings.follow_tk_theme then
        if tkmb_tk.on then tkmb_tk.restore() end
        return
    end
    if tkmb_tk.on then
        -- a preset, Reset or reload changed a colour while following: that is your own now
        for k, v in pairs(tkmb_tk.set) do
            if ui_settings[k] ~= v then
                tkmb_tk.own[k] = ui_settings[k]
                force = true
            end
        end
    end
    local rev = r.GetExtState("TK Theme Palette", "rev")
    if not force and tkmb_tk.on and rev == tkmb_tk.rev then return end
    tkmb_tk.rev = rev
    local p = tkmb_tk.read()
    if not p then
        if tkmb_tk.on then tkmb_tk.restore() end
        return
    end
    if not tkmb_tk.on then
        tkmb_tk.own = {}
        for k in pairs(tkmb_tk.roles) do tkmb_tk.own[k] = ui_settings[k] end
        for _, k in ipairs(tkmb_tk.hues) do tkmb_tk.own[k] = ui_settings[k] end
    end
    local pts = {}
    for _, role in ipairs({ "glass", "base", "panel", "raised", "dim", "soft", "text", "ink" }) do
        pts[#pts + 1] = { l = tkmb_tk.lum(p[role]), c = p[role] }
    end
    table.sort(pts, function(x, y) return x.l < y.l end)
    local curve = { pts[1] }
    for i = 2, #pts do
        if pts[i].l > curve[#curve].l then curve[#curve + 1] = pts[i] end
    end
    tkmb_tk.curve = curve
    tkmb_tk.well = (tkmb_tk.mix(p.panel, p.glass, 0.6) << 8) | 0xFF
    tkmb_tk.set = {}
    for k, role in pairs(tkmb_tk.roles) do
        tkmb_tk.set[k] = tkmb_tk.lum(p[role])
        ui_settings[k] = tkmb_tk.set[k]
    end
    -- the accent as hue, saturation and value; hsv_to_color gives it back at full strength
    local red, green, blue = ((p.accent >> 16) & 255) / 255, ((p.accent >> 8) & 255) / 255, (p.accent & 255) / 255
    local mx, mn = math.max(red, green, blue), math.min(red, green, blue)
    local h = 0
    if mx > mn then
        local d = mx - mn
        if mx == red then h = ((green - blue) / d) % 6
        elseif mx == green then h = (blue - red) / d + 2
        else h = (red - green) / d + 4 end
        h = h / 6
    end
    tkmb_tk.acc_h = h
    tkmb_tk.acc_s = mx > 0 and (mx - mn) / mx or 0
    tkmb_tk.acc_v = mx
    for _, k in ipairs(tkmb_tk.hues) do
        tkmb_tk.set[k] = h
        ui_settings[k] = h
    end
    tkmb_tk.on = true
end

local function rgb_to_hsv(r, g, b)
    local max = math.max(r, g, b)
    local min = math.min(r, g, b)
    local h, s, v = 0, 0, max
    
    local d = max - min
    s = max == 0 and 0 or d / max
    
    if max == min then
        h = 0
    else
        if max == r then
            h = (g - b) / d + (g < b and 6 or 0)
        elseif max == g then
            h = (b - r) / d + 2
        else
            h = (r - g) / d + 4
        end
        h = h / 6
    end
    
    return h, s, v
end

local function get_font(font_name, size)
    local key = font_name .. "_" .. tostring(size)
    if not font_objects[key] then
        font_objects[key] = r.ImGui_CreateFont(font_name, size)
        r.ImGui_Attach(ctx, font_objects[key])
    end
    return font_objects[key]
end

local function update_fonts()
    normal_font = get_font(ui_settings.selected_font, font_size)
    medium_font = get_font(ui_settings.selected_font, medium_font_size)
    small_font = get_font(ui_settings.selected_font, small_font_size)
end

local video_image_extensions = {
    mp4 = true, mov = true, avi = true, wmv = true, mkv = true,
    mpg = true, mpeg = true, flv = true, webm = true, m4v = true,
    gif = true, jpg = true, jpeg = true, png = true, bmp = true
}

local function is_video_or_image_file(filename)
    local ext = string.lower(string.match(filename, "%.([^%.]+)$") or "")
    return video_image_extensions[ext] or false
end

local function detect_pitch_autocorrelation(audio_buffer, sample_rate)
    local buffer_len = audio_buffer and #audio_buffer or 0
    if buffer_len < 200 then
        waveform.pitch_debug = "Buf too small"
        return nil
    end

    local energy = 0
    for i = 1, buffer_len do
        local sample = audio_buffer[i]
        energy = energy + sample * sample
    end
    energy = math.sqrt(energy / buffer_len)

    if energy < 0.02 then
        waveform.pitch_debug = string.format("Silence (%.4f)", energy)
        return nil
    end

    local min_freq = 40
    local max_freq = 1200

    local min_period = math.floor(sample_rate / max_freq)
    local max_period = math.min(math.floor(sample_rate / min_freq), math.floor(buffer_len / 3))
    if max_period <= min_period then
        waveform.pitch_debug = "Range too small"
        return nil
    end

    local abs = math.abs
    local fine_samples = math.min(buffer_len - max_period, 2048)
    if fine_samples < 128 then fine_samples = 128 end
    local coarse_samples = math.min(fine_samples, 512)
    local coarse_step = math.floor((max_period - min_period) / 96)
    if coarse_step < 1 then coarse_step = 1 end

    local best_correlation = -1
    local best_period = 0

    for period = min_period, max_period, coarse_step do
        local sum_diff = 0
        for i = 1, coarse_samples do
            sum_diff = sum_diff + abs(audio_buffer[i] - audio_buffer[i + period])
        end
        local correlation = 1 - (sum_diff / coarse_samples)
        if correlation > best_correlation then
            best_correlation = correlation
            best_period = period
        end
    end

    if best_period <= 0 then
        waveform.pitch_debug = "No period"
        return nil
    end

    local fine_start = math.max(min_period, best_period - coarse_step)
    local fine_end = math.min(max_period, best_period + coarse_step)
    best_correlation = -1
    for period = fine_start, fine_end do
        local sum_diff = 0
        for i = 1, fine_samples do
            sum_diff = sum_diff + abs(audio_buffer[i] - audio_buffer[i + period])
        end
        local correlation = 1 - (sum_diff / fine_samples)
        if correlation > best_correlation then
            best_correlation = correlation
            best_period = period
        end
    end

    local energy_threshold = 0.55 - (energy - 0.02) * 2
    energy_threshold = math.max(0.3, math.min(0.7, energy_threshold))

    if best_period > 0 and best_correlation > energy_threshold then
        local frequency = sample_rate / best_period
        frequency = frequency / 2

        if frequency >= min_freq and frequency <= max_freq then
            waveform.pitch_debug = string.format("SR:%.0f C:%.3f E:%.3f T:%.1f P:%.1f F:%.0f", sample_rate, best_correlation, energy, energy_threshold, best_period, frequency)
            return frequency
        end
    end

    waveform.pitch_debug = string.format("Low C:%.3f", best_correlation)
    return nil
end

local function detect_slices(file_path, sensitivity)
    if not file_path or file_path == "" then return {} end
    local source = r.PCM_Source_CreateFromFile(file_path)
    if not source then return {} end
    local length = r.GetMediaSourceLength(source)
    if not length or length <= 0 then
        r.PCM_Source_Destroy(source)
        return {}
    end

    local peakrate = 200
    local total_peaks = math.floor(length * peakrate)
    if total_peaks < 4 then
        r.PCM_Source_Destroy(source)
        return { 0 }
    end
    local max_peaks = 200000
    if total_peaks > max_peaks then
        peakrate = math.floor(max_peaks / length)
        if peakrate < 50 then peakrate = 50 end
        total_peaks = math.floor(length * peakrate)
    end

    local buf = r.new_array(total_peaks * 2)
    buf.clear()
    local ok = r.PCM_Source_GetPeaks(source, peakrate, 0, 1, total_peaks, 0, buf)
    r.PCM_Source_Destroy(source)
    if not ok then return {} end

    local amps = {}
    for i = 1, total_peaks do
        local mx = buf[i] or 0
        local mn = buf[total_peaks + i] or 0
        local a = math.abs(mx)
        local b = math.abs(mn)
        amps[i] = (a > b) and a or b
    end

    local sens = sensitivity or 0.5
    if sens < 0 then sens = 0 elseif sens > 1 then sens = 1 end
    local thresh_factor = 0.05 + (1 - sens) * 1.2
    local abs_floor = 0.005 + (1 - sens) * 0.05

    local avg_window = math.max(5, math.floor(peakrate * 0.05))
    local retrigger_peaks = math.max(4, math.floor(peakrate * 0.05))

    local slices = { 0 }
    local last_slice_peak = -retrigger_peaks
    local running_sum = 0
    local running_count = 0

    for i = 1, total_peaks do
        local cur = amps[i]
        if i > avg_window then
            running_sum = running_sum - (amps[i - avg_window] or 0)
            running_count = running_count - 1
        end
        running_sum = running_sum + cur
        running_count = running_count + 1
        local avg = (running_count > 0) and (running_sum / running_count) or 0

        if i - last_slice_peak >= retrigger_peaks
            and cur > abs_floor
            and cur > avg * (1 + thresh_factor)
        then
            local t = (i - 1) / peakrate
            if t > 0.02 then
                table.insert(slices, t)
                last_slice_peak = i
            end
        end
    end

    return slices
end

local function freq_to_note(freq)
    if not freq or freq <= 0 then
        return nil
    end

    local note_names = {"C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"}

    local a4 = 440.0

    local c0 = a4 * (2 ^ -4.75)

    local half_steps = 12 * (math.log(freq / c0) / math.log(2))

    local note_index = math.floor((half_steps % 12) + 0.5) % 12 + 1
    local octave = math.floor(half_steps / 12)

    if octave < 0 or octave > 9 then
        return nil
    end

    return note_names[note_index] .. octave
end

local function get_meta_first(source, keys)
    for _, key in ipairs(keys) do
        local retval, value = r.GetMediaFileMetadata(source, key)
        if retval and value and value ~= "" then
            return value
        end
    end
    return nil
end

-- Get script version from metadata
local script_version = "0.0.0"
local function get_script_version()
    if script_version ~= "0.0.0" then
        return script_version
    end
    
    -- Read from current file to extract version
    local script_file = debug.getinfo(1, "S").source:match("@?(.*)")
    if script_file then
        local file = io.open(script_file, "r")
        if file then
            for line in file:lines() do
                local version = line:match("^%-%-%s*@version%s+(.+)")
                if version then
                    script_version = version:gsub("%s+", "")
                    file:close()
                    return script_version
                end
                -- Stop after first 10 lines (metadata should be at top)
                if line:match("^%-%-%-%-") or line:match("^local ") then
                    break
                end
            end
            file:close()
        end
    end
    return script_version
end

-- Initialize version on load
script_version = get_script_version()

local function load_midi_notes(file_path)
    local notes = {}
    local midi_length = 0
    local temp_track = r.GetTrack(0, 0)
    if temp_track then
        local num_items_before = r.CountTrackMediaItems(temp_track)
        local temp_item = r.AddMediaItemToTrack(temp_track)
        if temp_item then
            local take = r.AddTakeToMediaItem(temp_item)
            if take then
                local source = r.PCM_Source_CreateFromFile(file_path)
                if source then
                    r.SetMediaItemTake_Source(take, source)
                    local length = r.GetMediaSourceLength(source)
                    if length and length > 0 then
                        r.SetMediaItemLength(temp_item, length, false)
                        r.UpdateItemInProject(temp_item)
                        
                        local retval, notecnt = r.MIDI_CountEvts(take)
                        if retval and notecnt > 0 then
                            for i = 0, notecnt - 1 do
                                local retval, selected, muted, startppq, endppq, chan, pitch, vel = r.MIDI_GetNote(take, i)
                                if retval then
                                    local start_time = r.MIDI_GetProjTimeFromPPQPos(take, startppq)
                                    local end_time = r.MIDI_GetProjTimeFromPPQPos(take, endppq)
                                    table.insert(notes, {
                                        start = start_time,
                                        end_time = end_time,
                                        pitch = pitch,
                                        velocity = vel,
                                        channel = chan
                                    })
                                end
                            end
                        end
                    end
                end
            end
            r.DeleteTrackMediaItem(temp_track, temp_item)
        end
    end
    return notes, midi_length
end

local function get_file_metadata(file_path)
    local metadata = {
        name = file_path:match("([^/\\]+)$") or "",
        type = "",
        size = "",
        size_bytes = 0,
        duration = "",
        duration_seconds = 0,
        sample_rate = "",
        sample_rate_hz = 0,
        channels = "",
        channels_num = 0,
        bpm = "",
        bpm_num = 0,
        key = "",
        artist = "",
        album = "",
        title = "",
        track = "",
        year = "",
        genre = "",
        comment = "",
        composer = "",
        publisher = "",
        timesignature = "",
        bitrate = "",
        bitrate_num = 0,
        bitspersample = "",
        bitspersample_num = 0,
        encoder = "",
        copyright = "",
        desc = "",
        originator = "",
        originatorref = "",
        date = "",
        time = "",
        umid = ""
    }
    local ext = string.lower(string.match(file_path, "%.([^%.]+)$") or "")
    
    metadata.type = ext:upper()
    
    local file = io.open(file_path, "rb")
    if file then
        local size_bytes = file:seek("end")
        file:close()
        if size_bytes then
            metadata.size_bytes = size_bytes
            if size_bytes < 1024 then
                metadata.size = string.format("%d B", size_bytes)
            elseif size_bytes < 1024 * 1024 then
                metadata.size = string.format("%.1f KB", size_bytes / 1024)
            elseif size_bytes < 1024 * 1024 * 1024 then
                metadata.size = string.format("%.1f MB", size_bytes / (1024 * 1024))
            else
                metadata.size = string.format("%.2f GB", size_bytes / (1024 * 1024 * 1024))
            end
        end
    end
    local video_exts = {mp4=true, mov=true, avi=true, wmv=true, mkv=true, mpg=true, mpeg=true, flv=true, webm=true, m4v=true}
    local image_exts = {gif=true, jpg=true, jpeg=true, png=true, bmp=true}
    local is_video = video_exts[ext] or false
    local is_image = image_exts[ext] or false
    
    if is_video then
        local source = r.PCM_Source_CreateFromFile(file_path)
        if source then
            local length = r.GetMediaSourceLength(source)
            if length then
                metadata.duration_seconds = length
                if length < 60 then
                    metadata.duration = string.format("%.2fs", length)
                else
                    local mins = math.floor(length / 60)
                    local secs = math.floor(length % 60)
                    metadata.duration = string.format("%d:%02d", mins, secs)
                end
            end
            r.PCM_Source_Destroy(source)
        end
        for key in pairs(metadata) do
            if key ~= "name" and key ~= "type" and key ~= "size" and 
               key ~= "duration" and key ~= "duration_seconds" and 
               key ~= "size_bytes" and type(metadata[key]) == "string" then
                metadata[key] = "--"
            end
        end
    elseif is_image then
        for key in pairs(metadata) do
            if key ~= "name" and key ~= "type" and key ~= "size" and 
               key ~= "size_bytes" and type(metadata[key]) == "string" then
                metadata[key] = "--"
            end
        end
    else
        local source = r.PCM_Source_CreateFromFile(file_path)
        if source then
            local length = r.GetMediaSourceLength(source)
            
            local is_midi_file = (ext == "mid" or ext == "midi")
            if is_midi_file and length then
                length = length / 2
            end
            
            local sr = r.GetMediaSourceSampleRate(source)
            local ch = r.GetMediaSourceNumChannels(source)
            
            if length then
                metadata.duration_seconds = length  
                if length < 60 then
                    metadata.duration = string.format("%.2fs", length)
                else
                    local mins = math.floor(length / 60)
                    local secs = math.floor(length % 60)
                    metadata.duration = string.format("%d:%02d", mins, secs)
                end
            end
            
            if sr then
                metadata.sample_rate_hz = sr  
                metadata.sample_rate = string.format("%.0f", sr / 1000) .. "k"
            end
            
            if ch then
                metadata.channels_num = ch  
                metadata.channels = ch == 1 and "Mono" or (ch == 2 and "Stereo" or tostring(ch))
            end
            
            local bpm_str = get_meta_first(source, {"XMP:dm/tempo", "ID3:TBPM", "VORBIS:BPM", "RIFF:ACID:tempo", "tempo"})
            if bpm_str then
                local bpm_val = tonumber(bpm_str) or 0
                metadata.bpm_num = bpm_val
                metadata.bpm = string.format("%.0f", bpm_val)
            end
            
            local key_str = get_meta_first(source, {"XMP:dm/key", "ID3:TKEY", "RIFF:IKEY", "VORBIS:KEY", "RIFF:ACID:key", "key"})
            if key_str then
                metadata.key = key_str
            end
            
            local artist_str = get_meta_first(source, {"ID3:TPE1", "VORBIS:ARTIST", "RIFF:IART", "XMP:dm/artist", "artist"})
            if artist_str then
                metadata.artist = artist_str
            end
            
            local album_str = get_meta_first(source, {"ID3:TALB", "VORBIS:ALBUM", "RIFF:IPRD", "XMP:dm/album", "album"})
            if album_str then
                metadata.album = album_str
            end
            
            local title_str = get_meta_first(source, {"ID3:TIT2", "VORBIS:TITLE", "RIFF:INAM", "XMP:dc/title", "title"})
            if title_str then
                metadata.title = title_str
            end
            
            local track_str = get_meta_first(source, {"ID3:TRCK", "VORBIS:TRACKNUMBER", "RIFF:IPRT", "track"})
            if track_str then
                metadata.track = track_str
            end
            
            local year_str = get_meta_first(source, {"ID3:TDRC", "ID3:TYER", "VORBIS:DATE", "RIFF:ICRD", "year"})
            if year_str then
                metadata.year = year_str
            end
            
            local genre_str = get_meta_first(source, {"XMP:dm/genre", "ID3:TCON", "VORBIS:GENRE", "RIFF:IGNR", "genre"})
            if genre_str then
                metadata.genre = genre_str
            end
            
            local comment_str = get_meta_first(source, {"XMP:dm/logComment", "ID3:COMM", "VORBIS:COMMENT", "RIFF:ICMT", "comment"})
            if comment_str then
                metadata.comment = comment_str
            end
            
            local composer_str = get_meta_first(source, {"ID3:TCOM", "VORBIS:COMPOSER", "RIFF:IMUS", "composer"})
            if composer_str then
                metadata.composer = composer_str
            end
            
            local publisher_str = get_meta_first(source, {"ID3:TPUB", "VORBIS:PUBLISHER", "publisher"})
            if publisher_str then
                metadata.publisher = publisher_str
            end
            
            local timesig_str = get_meta_first(source, {"ID3:TSIG", "VORBIS:TIMESIGNATURE", "timesignature"})
            if timesig_str then
                metadata.timesignature = timesig_str
            end
            
            local bitrate_str = get_meta_first(source, {"bitrate"})
            if bitrate_str then
                local bitrate_val = tonumber(bitrate_str) or 0
                metadata.bitrate_num = bitrate_val
                metadata.bitrate = string.format("%.0f", bitrate_val / 1000) .. "k"
            end
            
            local bps_str = get_meta_first(source, {"bitspersample"})
            if bps_str then
                local bps_val = tonumber(bps_str) or 0
                metadata.bitspersample_num = bps_val
                metadata.bitspersample = bps_val .. "-bit"
            end
            
            local encoder_str = get_meta_first(source, {"ID3:TENC", "VORBIS:ENCODER", "RIFF:ISFT", "encoder"})
            if encoder_str then
                metadata.encoder = encoder_str
            end
            
            local copyright_str = get_meta_first(source, {"ID3:TCOP", "VORBIS:COPYRIGHT", "RIFF:ICOP", "copyright"})
            if copyright_str then
                metadata.copyright = copyright_str
            end
            
            local desc_str = get_meta_first(source, {"BWF:Description", "RIFF:IDESC", "RIFF:ICMT", "desc"})
            if desc_str then
                metadata.desc = desc_str
            end
            
            local orig_str = get_meta_first(source, {"BWF:Originator", "originator"})
            if orig_str then
                metadata.originator = orig_str
            end
            
            local origref_str = get_meta_first(source, {"BWF:OriginatorReference", "originatorref"})
            if origref_str then
                metadata.originatorref = origref_str
            end
            
            local date_str = get_meta_first(source, {"BWF:OriginationDate", "XMP:xmp/CreateDate", "ID3:TDRC", "VORBIS:DATE", "RIFF:ICRD", "date"})
            if date_str then
                metadata.date = date_str
            end
            
            local time_str = get_meta_first(source, {"BWF:OriginationTime", "time"})
            if time_str then
                metadata.time = time_str
            end
            
            local umid_str = get_meta_first(source, {"BWF:UMID", "umid"})
            if umid_str then
                metadata.umid = umid_str
            end
            
            r.PCM_Source_Destroy(source)
        end
    end
    
    return metadata
end

-- Auto Key -------------------------------------------------------------------
-- Pick a target key on the little keyboard and everything you preview or insert
-- is transposed to land on it, so a library in mixed keys lines up with the
-- track. Three decisions are baked in on purpose:
--   * The tonic decides the shift and the mode does not. Pick C and every
--     sample's root ends up on C, which is predictable; letting the mode alter
--     the amount would make the same click mean different things per file.
--   * The shift always takes the shortest way round the octave, never more than
--     six semitones, so A minor to C minor is +3 rather than -9. Nine semitones
--     of pitch shift does not sound like music.
--   * A file whose key cannot be established is left alone rather than guessed
--     at. A wrongly transposed sample is worse than an untransposed one.
--
-- Everything lives on this one table on purpose: the main chunk of this file is
-- close to Lua's ceiling of 200 locals, so a dozen loose ones would break the
-- script outright. AK.save is filled in further down, once save_options exists.
local AK = {
    enabled = false,
    tonic = 0,
    mode = "minor",
    skip_percussive = true,
    from_filename = true,
    bare_letters = false,
    detect_audio = false,
    min_confidence = 0.8,
    audition_on_click = true,
    cache = {},
    save = nil,
    note_names = { "C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B" },
    pitch_class = {
        c = 0, ["c#"] = 1, db = 1, d = 2, ["d#"] = 3, eb = 3, e = 4, ["e#"] = 5, fb = 4,
        f = 5, ["f#"] = 6, gb = 6, g = 7, ["g#"] = 8, ab = 8, a = 9, ["a#"] = 10,
        bb = 10, b = 11, cb = 11, ["b#"] = 0
    },
    white_pc = { 0, 2, 4, 5, 7, 9, 11 },
    white_name = { "C", "D", "E", "F", "G", "A", "B" },
    black = { { after = 1, pc = 1 }, { after = 2, pc = 3 }, { after = 4, pc = 6 }, { after = 5, pc = 8 }, { after = 6, pc = 10 } },
    percussive = {}
}

-- Whole words only: a substring test would call "custom" percussive because it
-- contains "tom", and "Ambient" a key because it starts with A.
for _, word in ipairs({
    "drum", "drums", "drumloop", "perc", "percs", "percussion", "kick", "kicks",
    "snare", "snares", "hat", "hats", "hihat", "hihats", "openhat", "closedhat",
    "clap", "claps", "cymbal", "cymbals", "crash", "ride", "tom", "toms", "rim",
    "rimshot", "shaker", "shakers", "tambourine", "conga", "bongo", "cowbell",
    "woodblock", "riser", "downlifter", "uplifter", "impact", "whoosh", "noise",
    "fx", "sfx", "foley", "click", "tick", "beep", "sweep", "transition"
}) do AK.percussive[word] = true end

function AK.label(tonic, mode)
    local name = AK.note_names[(math.floor(tonic or 0) % 12) + 1] or "C"
    return mode == "minor" and (name .. "m") or name
end

-- Accepts "Am", "A min", "F#minor", "Bb maj", "C", "Ebm". Returns tonic, mode.
-- Anything it does not fully understand returns nil, so "Am7" and "A dorian" are
-- refused rather than half read.
function AK.parse(text)
    if type(text) ~= "string" then return nil end
    local cleaned = text:gsub("\226\153\175", "#"):gsub("\226\153\173", "b")
    cleaned = cleaned:gsub("^%s+", ""):gsub("%s+$", "")
    if cleaned == "" then return nil end
    local letter, rest = cleaned:match("^([A-Ga-g][#b]?)%s*(.*)$")
    if not letter then return nil end
    local tonic = AK.pitch_class[letter:lower()]
    if not tonic then return nil end
    rest = rest:gsub("[%s%-_]", "")
    local lowered = rest:lower()
    local mode
    if rest == "" then mode = "major"
    elseif lowered:match("^min") then mode = "minor"
    elseif lowered:match("^maj") then mode = "major"
    elseif rest == "m" then mode = "minor"
    elseif rest == "M" then mode = "major"
    else return nil end
    return tonic, mode
end

-- Returns tonic, mode, assumed. `assumed` means the mode was not written down
-- and got filled in as major; harmless, since only the tonic moves the sample.
--
-- A standalone note is the awkward case. "F#" or "Bb" on its own is safe, because
-- nothing else in a filename looks like that. A bare "A" is not: it is a take or
-- a variation letter at least as often as a key, and guessing wrong transposes
-- the sample. So accidentals are always read and plain letters only when asked.
function AK.from_name(name)
    local base = tostring(name or ""):gsub("%.[^%.]+$", "")
    -- A note in brackets is a key annotation and nothing else, so "(C)" and "(F#)"
    -- are trusted even as bare letters where a loose "_C_" is not. Anything in
    -- there that is not a key still falls through: "(Bass)", "(Dry)" and "(Gtr)"
    -- all start on a note letter but carry no mode, so AK.parse refuses them.
    for group in base:gmatch("[%(%[]([^%)%]]+)[%)%]]") do
        local tonic, mode = AK.parse(group)
        if tonic then
            local bare = group:gsub("%s", ""):match("^[A-Ga-g][#b]?$") ~= nil
            return tonic, mode, bare
        end
    end
    base = base:gsub("[%s%-%(%)%[%]%.,]+", "_")
    local tokens = {}
    for token in base:gmatch("[^_]+") do tokens[#tokens + 1] = token end
    for index, token in ipairs(tokens) do
        local letter, rest = token:match("^([A-Ga-g][#b]?)(.*)$")
        if letter then
            if rest ~= "" then
                local tonic, mode = AK.parse(token)
                if tonic then return tonic, mode, false end
            else
                -- "Bb maj" and "F# minor" spell the mode as a word of its own
                if tokens[index + 1] then
                    local tonic, mode = AK.parse(letter .. tokens[index + 1])
                    if tonic then return tonic, mode, false end
                end
                if #letter == 2 or AK.bare_letters then
                    local tonic = AK.pitch_class[letter:lower()]
                    if tonic then return tonic, "major", true end
                end
            end
        end
    end
    return nil
end

function AK.is_percussive(path, meta)
    local text = ((meta and meta.category or "") .. " " .. tostring(path or "")):lower()
    for word in text:gmatch("%a+") do
        if AK.percussive[word] then return true end
    end
    return false
end

-- Metadata first, filename second. Cached per path because reading metadata
-- opens the file, and this gets asked every frame while a preview runs.
function AK.source_key(path, meta)
    if not path or path == "" then return nil end
    local cached = AK.cache[path]
    if cached ~= nil then
        if cached ~= false then
            return cached.tonic, cached.mode, cached.origin, cached.assumed
        end
    else
        meta = meta or get_file_metadata(path)
        local tonic, mode = AK.parse(meta and meta.key)
        local origin, assumed = tonic and "metadata" or nil, false
        if not tonic and AK.from_filename then
            tonic, mode, assumed = AK.from_name(path:match("([^/\\]+)$") or path)
            if tonic then origin = "filename" end
            if not tonic then
                local folder = path:match("([^/\\]+)[/\\][^/\\]+$")
                if folder then
                    tonic, mode, assumed = AK.from_name(folder)
                    if tonic then origin = "folder" end
                end
            end
        end
        if tonic then
            AK.cache[path] = { tonic = tonic, mode = mode, origin = origin, assumed = assumed }
            return tonic, mode, origin, assumed
        end
        AK.cache[path] = false
    end
    if AK.detect_audio and waveform.stable_pitch_ready and waveform.pitch_file == path
        and (waveform.pitch_confidence or 0) >= AK.min_confidence and waveform.stable_pitch_hz then
        local midi_note = math.floor(69 + 12 * (math.log(waveform.stable_pitch_hz / 440) / math.log(2)) + 0.5)
        return midi_note % 12, "major", "detected", true
    end
    return nil
end

function AK.offset(path, meta)
    if not AK.enabled then return 0 end
    local tonic = AK.source_key(path, meta)
    if not tonic then return 0 end
    if AK.skip_percussive and AK.is_percussive(path, meta) then return 0 end
    local delta = (AK.tonic - tonic) % 12
    if delta > 6 then delta = delta - 12 end
    return delta
end

-- Preview reads this through tkmb_applied_pitch; the insert paths read it here so
-- every one of them picks up Auto Key without repeating the sum.
function AK.insert_pitch(path)
    return (playback.current_pitch or 0) + AK.offset(path)
end

-- Why a file is being left alone, for the readout next to the button.
function AK.status(path, meta)
    if not AK.enabled then return "off" end
    if not path or path == "" then return "no file" end
    local tonic, mode, origin, assumed = AK.source_key(path, meta)
    if not tonic then
        if AK.detect_audio and playback.current_playing_file == path then
            return "listening for a stable key, left alone"
        end
        return "key unknown, left alone"
    end
    if AK.skip_percussive and AK.is_percussive(path, meta) then
        return AK.label(tonic, mode) .. " - percussive, skipped"
    end
    local note = AK.label(tonic, mode) .. " -> " .. AK.label(AK.tonic, AK.mode)
    note = note .. string.format("  %+d st", AK.offset(path, meta))
    if assumed then
        note = note .. "  (mode not stated)"
    elseif mode ~= AK.mode then
        note = note .. "  (mode differs)"
    end
    -- Only say where the key came from when that is not obvious. Nearly nothing
    -- carries key metadata, so "filename" was on almost every file and told the
    -- reader nothing they could not see in the name itself.
    if origin == "metadata" then
        note = note .. "  (from metadata)"
    elseif origin == "folder" then
        note = note .. "  (from folder name)"
    elseif origin == "detected" then
        note = note .. string.format("  (audio %.0f%%)", (waveform.pitch_confidence or 0) * 100)
    end
    return note
end

-- One octave. White keys are a plain row; the black keys are drawn over them and
-- tested for a hit first, the way a real keyboard behaves.
function AK.draw_selector(ctx, width, height)
    local draw_list = r.ImGui_GetWindowDrawList(ctx)
    local x0, y0 = r.ImGui_GetCursorScreenPos(ctx)
    width = math.max(140, width or 220)
    height = math.max(40, height or 58)
    local white_w = width / 7
    local black_w = white_w * 0.62
    local black_h = height * 0.62
    r.ImGui_InvisibleButton(ctx, "##tkmb_key_selector", width, height)
    local active = r.ImGui_IsItemHovered(ctx)
    local mouse_x, mouse_y = r.ImGui_GetMousePos(ctx)
    local clicked = active and r.ImGui_IsMouseClicked(ctx, 0)
    local hit = nil
    for _, black in ipairs(AK.black) do
        local bx = x0 + black.after * white_w - black_w * 0.5
        if mouse_x >= bx and mouse_x <= bx + black_w and mouse_y >= y0 and mouse_y <= y0 + black_h then
            hit = black.pc
        end
    end
    if not hit and active then
        local index = math.floor((mouse_x - x0) / white_w) + 1
        hit = AK.white_pc[math.max(1, math.min(7, index))]
    end
    -- The keys stay white and black, because that is what makes it read as a
    -- keyboard; the selection and the hover are what follow the theme accent.
    local accent = hsv_to_color(ui_settings.accent_hue, 0.8, 0.9)
    local accent_soft = hsv_to_color(ui_settings.accent_hue, 0.45, 0.95)
    local accent_dark = hsv_to_color(ui_settings.accent_hue, 0.6, 0.45)
    for index = 1, 7 do
        local wx = x0 + (index - 1) * white_w
        local selected = AK.tonic == AK.white_pc[index]
        local hovered = active and hit == AK.white_pc[index]
        local fill = selected and accent or (hovered and accent_soft or 0xEDEDEDFF)
        r.ImGui_DrawList_AddRectFilled(draw_list, wx + 1, y0, wx + white_w - 1, y0 + height, fill, 3)
        r.ImGui_DrawList_AddRect(draw_list, wx + 1, y0, wx + white_w - 1, y0 + height, 0x00000088, 3, 0, 1)
        local name = AK.white_name[index]
        local text_w = r.ImGui_CalcTextSize(ctx, name)
        r.ImGui_DrawList_AddText(draw_list, wx + (white_w - text_w) * 0.5, y0 + height - 16,
            selected and 0xFFFFFFFF or 0x444444FF, name)
    end
    for _, black in ipairs(AK.black) do
        local bx = x0 + black.after * white_w - black_w * 0.5
        local selected = AK.tonic == black.pc
        local hovered = active and hit == black.pc
        local fill = selected and accent or (hovered and accent_dark or 0x1A1A1AFF)
        r.ImGui_DrawList_AddRectFilled(draw_list, bx, y0, bx + black_w, y0 + black_h, fill, 2)
        r.ImGui_DrawList_AddRect(draw_list, bx, y0, bx + black_w, y0 + black_h, 0x000000FF, 2, 0, 1)
    end
    if clicked and hit then
        AK.tonic = hit
        return true
    end
    return false
end

function AK.draw_popup(ctx)
    if not r.ImGui_BeginPopup(ctx, "TKMB Auto Key") then return end
    local dirty = false
    local enabled_changed, enabled_value = r.ImGui_Checkbox(ctx, "Auto Key", AK.enabled)
    if enabled_changed then AK.enabled = enabled_value; dirty = true end
    if r.ImGui_IsItemHovered(ctx) then
        r.ImGui_SetTooltip(ctx, "Transpose previews and inserts onto the chosen key")
    end
    r.ImGui_Separator(ctx)
    if AK.draw_selector(ctx, 252, 60) then
        dirty = true
        -- Clicking a key is a request to hear that key, so switch Auto Key on
        -- rather than leaving the click silent. The checkbox above shows it.
        if AK.audition_on_click ~= false then
            AK.enabled = true
            if AK.audition then AK.audition() end
        end
    end
    r.ImGui_Dummy(ctx, 0, 4)
    local minor = AK.mode == "minor"
    if r.ImGui_RadioButton(ctx, "Minor", minor) then AK.mode = "minor"; dirty = true end
    r.ImGui_SameLine(ctx)
    if r.ImGui_RadioButton(ctx, "Major", not minor) then AK.mode = "major"; dirty = true end
    r.ImGui_SameLine(ctx)
    r.ImGui_TextColored(ctx, hsv_to_color(ui_settings.accent_hue, 0.8, 0.95), "= " .. AK.label(AK.tonic, AK.mode))
    if r.ImGui_IsItemHovered(ctx) then
        r.ImGui_SetTooltip(ctx, "The mode is shown and reported, but only the tonic sets how far a sample moves")
    end
    r.ImGui_Separator(ctx)
    local skip_changed, skip_value = r.ImGui_Checkbox(ctx, "Leave percussion alone", AK.skip_percussive)
    if skip_changed then AK.skip_percussive = skip_value; dirty = true end
    if r.ImGui_IsItemHovered(ctx) then
        r.ImGui_SetTooltip(ctx, "Skips files whose category or name reads as drums, percussion or effects")
    end
    local name_changed, name_value = r.ImGui_Checkbox(ctx, "Read the key from the filename", AK.from_filename)
    if name_changed then
        AK.from_filename = name_value
        AK.cache = {}
        dirty = true
    end
    if r.ImGui_IsItemHovered(ctx) then
        r.ImGui_SetTooltip(ctx, "Used when the file carries no key metadata. Also checks the folder the file sits in.\nF# and Bb on their own are always read, and so are Am and F#min")
    end
    local bare_changed, bare_value = r.ImGui_Checkbox(ctx, "Trust a bare letter like _C_", AK.bare_letters)
    if bare_changed then
        AK.bare_letters = bare_value
        AK.cache = {}
        dirty = true
    end
    if r.ImGui_IsItemHovered(ctx) then
        r.ImGui_SetTooltip(ctx, "Reads a lone C or A as a key. Turn this on if your library is filed that way.\nOff by default, because in a name like Drum_Loop_A_01 that letter is a variation rather than a key")
    end
    local detect_changed, detect_value = r.ImGui_Checkbox(ctx, "Detect key from audio as fallback", AK.detect_audio)
    if detect_changed then AK.detect_audio = detect_value; dirty = true end
    if r.ImGui_IsItemHovered(ctx) then
        r.ImGui_SetTooltip(ctx, "Used only when metadata, filename and folder provide no key.\nApplies after a stable detection reaches 80% confidence")
    end
    local audition_changed, audition_value = r.ImGui_Checkbox(ctx, "Play the sample on a key click", AK.audition_on_click ~= false)
    if audition_changed then AK.audition_on_click = audition_value; dirty = true end
    if r.ImGui_IsItemHovered(ctx) then
        r.ImGui_SetTooltip(ctx, "Clicking a key auditions the selected sample in that key, and turns Auto Key on.\nAlready playing? The pitch moves without restarting")
    end
    r.ImGui_Separator(ctx)
    if r.ImGui_Button(ctx, "Forget detected keys", 160, 0) then AK.cache = {} end
    if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "Re-reads every file's key on next use") end
    if dirty and playback.playing_preview and AK.audition then AK.audition() end
    if dirty and AK.save then AK.save() end
    r.ImGui_EndPopup(ctx)
end

-- Lives on the transport row rather than inside the oscilloscope. The scope can be
-- switched off, and with it went the only way to reach Auto Key at all - including
-- switching it back off once it was on. The transport is the one region that is always
-- on screen, so the badge is always reachable there.
function AK.badge_size(ctx)
    local text = AK.enabled and AK.label(AK.tonic, AK.mode) or "key"
    return r.ImGui_CalcTextSize(ctx, text) + 8, r.ImGui_GetTextLineHeight(ctx) + 2, text
end

function AK.draw_badge(ctx, draw_list)
    -- A real item this time instead of hand-rolled mouse hit-testing: on a row full of
    -- other buttons it has to take part in ImGui's own hover and click ordering.
    local box_w, box_h, text = AK.badge_size(ctx)
    local box_x, box_y = r.ImGui_GetCursorScreenPos(ctx)
    r.ImGui_InvisibleButton(ctx, "##tk_auto_key", box_w, box_h)
    local hovered = r.ImGui_IsItemHovered(ctx)
    -- Deliberately quiet: no fill and no border while it is off, so it reads as a label
    -- rather than a button competing with the transport. The accent only appears once
    -- Auto Key is actually doing something.
    local label_color
    local style = AK.badge_style
    if style then
        -- Drawn by the transport: the same colours as the other labels on that row
        -- (the "off" of the minimum display time), so the two read as one set.
        label_color = AK.enabled and style.active or (hovered and style.hover or style.normal)
    elseif AK.enabled then
        label_color = hsv_to_color(ui_settings.accent_hue, hovered and 1.0 or 0.8, hovered and 1.0 or 0.9)
    else
        local dim = math.max(0, math.min(1, (ui_settings.text_brightness or 1) * 0.55))
        local level = hovered and math.min(1, dim * 1.7) or dim
        label_color = tkmb_tk.grey(level, 1.0)
    end
    if hovered then
        r.ImGui_DrawList_AddRectFilled(draw_list, box_x, box_y, box_x + box_w, box_y + box_h, 0x00000066, 3)
    end
    r.ImGui_DrawList_AddText(draw_list, box_x + 4, box_y + 1, label_color, text)
    if hovered then
        local tip = "Auto Key: transpose previews and inserts onto a chosen key"
        if AK.enabled then tip = tip .. "\n" .. AK.status(playback and playback.current_playing_file) end
        r.ImGui_SetTooltip(ctx, tip)
    end
    if r.ImGui_IsItemClicked(ctx, 0) then r.ImGui_OpenPopup(ctx, "TKMB Auto Key") end
    -- The transport draws the badge in its small font and calls the popup itself
    -- once that font is popped again, so the popup keeps its normal text size.
    if not style then AK.draw_popup(ctx) end
end

local save_fast_cache

local function save_file_cache_progressive(location, files, start_index)
    if start_index > #files then
        local valid_files = {}
        for _, file in ipairs(files) do
            if not file.scan_invalid then
                valid_files[#valid_files + 1] = file
            else
                cached_metadata[file.full_path] = nil
            end
        end
        files = valid_files
        
        local cache_file = cache_dir .. "file_cache_" .. location:gsub("[^%w]", "_") .. ".json"
        local file_timestamps = {}
        local has_js_api = reaper.JS_Dialog_BrowseForSaveFile ~= nil
        
        if has_js_api then
            for _, file in ipairs(files) do
                if file.full_path then
                    local retval, size, mtime = reaper.JS_File_Stat(file.full_path)
                    if retval then
                        file_timestamps[file.full_path] = mtime
                    end
                end
            end
        end
                
        local data = {
            location = location,
            files = files,
            cache_time = os.time(),
            file_count = #files,
            file_timestamps = file_timestamps,
            file_metadata = cached_metadata
        }
        local json_str = json.encode(data)
        local file = io.open(cache_file, "w")
        if file then
            file:write(json_str)
            file:close()
        end
        
        save_fast_cache(location, files)
        cache_mgmt.loading_files = false
        cache_mgmt.show_progress = false
        cache_mgmt.scan_message = string.format("Done! %d files found", #files)
        cache_mgmt.message_timer = os.time()
        
        search_filter.cached_flat_files = filter_visible_files(files)
        search_filter.cached_location = location
        search_filter.filtered_files = search_filter.cached_flat_files
        return
    end
    
    local batch_size = 15
    local end_index = math.min(start_index + batch_size - 1, #files)
    
    for i = start_index, end_index do
        local file = files[i]
        if file.full_path and not is_video_or_image_file(file.full_path) then
            local meta = get_file_metadata(file.full_path)
            cached_metadata[file.full_path] = meta
            if file.ext == "mid" or file.ext == "midi" then
                if not (meta.duration_seconds and meta.duration_seconds > 0) then
                    file.scan_invalid = true
                end
            else
                if not (meta.sample_rate_hz and meta.sample_rate_hz > 0) then
                    file.scan_invalid = true
                end
            end
            cache_mgmt.processed_files = cache_mgmt.processed_files + 1
        end
    end
    
    r.defer(function()
        save_file_cache_progressive(location, files, end_index + 1)
    end)
end

local function save_file_cache(location, files)
    local cache_file = cache_dir .. "file_cache_" .. location:gsub("[^%w]", "_") .. ".json"
    
    local file_timestamps = {}
    local file_metadata = {}
    local has_js_api = reaper.JS_Dialog_BrowseForSaveFile ~= nil
    
    if has_js_api then
        for _, file in ipairs(files) do
            if file.full_path then
                local retval, size, mtime = reaper.JS_File_Stat(file.full_path)
                if retval then
                    file_timestamps[file.full_path] = mtime
                end
            end
        end
        for _, file in ipairs(files) do
            if file.full_path then
                if not is_video_or_image_file(file.full_path) then
                    local meta = get_file_metadata(file.full_path)
                    file_metadata[file.full_path] = meta
                    cache_mgmt.processed_files = cache_mgmt.processed_files + 1
                end
            end
        end
    end
    
    local data = {
        location = location,
        files = files,
        cache_time = os.time(),
        file_count = #files,
        file_timestamps = file_timestamps,
        file_metadata = file_metadata
    }
    local json_str = json.encode(data)
    local file = io.open(cache_file, "w")
    if file then
        file:write(json_str)
        file:close()
        save_fast_cache(location, files)
        return true
    end
    return false
end

local function save_file_cache_with_timestamps(location, files, old_timestamps, old_metadata)
    local cache_file = cache_dir .. "file_cache_" .. location:gsub("[^%w]", "_") .. ".json"
    
    local file_timestamps = {}
    local file_metadata = {}
    local has_js_api = reaper.JS_Dialog_BrowseForSaveFile ~= nil
    
    if has_js_api then
        for _, file in ipairs(files) do
            if file.full_path then
                if old_timestamps and old_timestamps[file.full_path] then
                    file_timestamps[file.full_path] = old_timestamps[file.full_path]
                else
                    local retval, size, mtime = reaper.JS_File_Stat(file.full_path)
                    if retval then
                        file_timestamps[file.full_path] = mtime
                    end
                end
            end
        end
        for _, file in ipairs(files) do
            if file.full_path then
                if old_metadata and old_metadata[file.full_path] then
                    file_metadata[file.full_path] = old_metadata[file.full_path]
                else
                    if not is_video_or_image_file(file.full_path) then
                        local meta = get_file_metadata(file.full_path)
                        file_metadata[file.full_path] = meta
                    end
                end
            end
        end
    end
    
    local data = {
        location = location,
        files = files,
        cache_time = os.time(),
        file_count = #files,
        file_timestamps = file_timestamps,
        file_metadata = file_metadata
    }
    local json_str = json.encode(data)
    local file = io.open(cache_file, "w")
    if file then
        file:write(json_str)
        file:close()
        save_fast_cache(location, files)
        return true
    end
    return false
end

local supported_extensions = {
    [".wav"] = true, [".mp3"] = true, [".mid"] = true, [".midi"] = true,
    [".aif"] = true, [".aiff"] = true, [".flac"] = true, [".ogg"] = true,
    [".wma"] = true, [".m4a"] = true, [".aac"] = true, [".jpg"] = true, [".jpeg"] = true,
    [".png"] = true, [".gif"] = true, [".bmp"] = true, [".mp4"] = true,
    [".mov"] = true, [".avi"] = true, [".wmv"] = true, [".mkv"] = true
}

ext_groups = {
    wav  = "audio", mp3  = "audio", aif  = "audio", aiff = "audio",
    flac = "audio", ogg  = "audio", wma  = "audio", m4a  = "audio", aac = "audio",
    mid  = "midi",  midi = "midi",
    mp4  = "video", mov  = "video", avi  = "video", wmv  = "video", mkv = "video",
    jpg  = "image", jpeg = "image", png  = "image", gif  = "image", bmp = "image"
}

function get_ext_group(filename)
    if not filename then return nil end
    local ext = string.lower(string.match(filename, "%.([^%.]+)$") or "")
    if ext == "" then return nil end
    return ext_groups[ext]
end

function is_file_visible(filename)
    if filename:sub(1, 2) == "._" then return false end
    local g = get_ext_group(filename)
    if not g then return false end
    if g == "audio" then return ui_settings.filter_audio end
    if g == "midi"  then return ui_settings.filter_midi end
    if g == "video" then return ui_settings.filter_video end
    if g == "image" then return ui_settings.filter_image end
    return false
end

function filter_visible_files(list)
    local out = {}
    for i = 1, #list do
        local entry = list[i]
        local name = type(entry) == "table" and entry.name or nil
        if name and is_file_visible(name) then
            out[#out + 1] = entry
        end
    end
    return out
end

function tk_draw_filter_icon(dl, kind, x, y, size, col)
    local cx = x + size * 0.5
    local cy = y + size * 0.5
    if kind == "audio" then
        local steps = 18
        local prev_x, prev_y = x, cy
        for i = 1, steps do
            local t = i / steps
            local nx = x + t * size
            local ny = cy + math.sin(t * math.pi * 2) * (size * 0.30)
            r.ImGui_DrawList_AddLine(dl, prev_x, prev_y, nx, ny, col, 1.5)
            prev_x, prev_y = nx, ny
        end
    elseif kind == "midi" then
        r.ImGui_DrawList_AddCircleFilled(dl, x + size * 0.32, y + size * 0.72, size * 0.18, col)
        r.ImGui_DrawList_AddLine(dl, x + size * 0.50, y + size * 0.72, x + size * 0.50, y + size * 0.18, col, 1.6)
        r.ImGui_DrawList_AddLine(dl, x + size * 0.50, y + size * 0.18, x + size * 0.84, y + size * 0.32, col, 1.6)
        r.ImGui_DrawList_AddLine(dl, x + size * 0.50, y + size * 0.36, x + size * 0.84, y + size * 0.50, col, 1.6)
    elseif kind == "video" then
        local pad = size * 0.14
        r.ImGui_DrawList_AddRect(dl, x + pad, y + pad, x + size - pad, y + size - pad, col, 2, nil, 1.4)
        r.ImGui_DrawList_AddTriangleFilled(dl,
            cx - size * 0.12, cy - size * 0.18,
            cx - size * 0.12, cy + size * 0.18,
            cx + size * 0.20, cy, col)
    elseif kind == "image" then
        local pad = size * 0.14
        r.ImGui_DrawList_AddRect(dl, x + pad, y + pad, x + size - pad, y + size - pad, col, 2, nil, 1.4)
        r.ImGui_DrawList_AddCircleFilled(dl, x + size * 0.70, y + size * 0.34, size * 0.08, col)
        r.ImGui_DrawList_AddTriangle(dl,
            x + pad + 1,           y + size - pad - 1,
            x + size * 0.50,       y + size * 0.46,
            x + size - pad - 1,    y + size - pad - 1, col, 1.5)
    end
end

local tree_cache = {
    cache = {}  
}

local function get_cached_tree(path)
    local cached = tree_cache.cache[path]
    if cached then
        return cached
    end
    return nil
end

local function set_cached_tree(path, items)
    tree_cache.cache[path] = items
end

local function get_visible_column_count()
    local count = 0
    for _, visible in pairs(ui_settings.visible_columns) do
        if visible then count = count + 1 end
    end
    return count
end

local function get_column_name_by_index(visible_index)
    local column_order = {
        "name", "wave", "category", "type", "size", "duration", "sample_rate", "channels", "bpm", "lufs", "key",
        "artist", "album", "title", "track", "year", "genre", "comment",
        "composer", "publisher", "timesignature", "bitrate", "bitspersample",
        "encoder", "copyright", "desc", "originator", "originatorref",
        "date", "time", "umid"
    }
    
    local current_index = 0
    for _, col_name in ipairs(column_order) do
        if ui_settings.visible_columns[col_name] then
            if current_index == visible_index then
                return col_name
            end
            current_index = current_index + 1
        end
    end
    return nil
end

local function change_location(new_location)
    if file_location.current_location ~= new_location then
        file_location.current_location = new_location
        clear_sort_cache()
    end
end

local function has_supported_extension(filename)
    if filename:sub(1, 2) == "._" then return false end
    local ext = string.lower(string.match(filename, "%.([^%.]+)$") or "")
    if ext and ext ~= "" then
        return supported_extensions["." .. ext] or false
    end
    return false
end

local function build_flat_file_list(root_path)
    local result = {}
    local file_count = 0
    local max_files = 100000
    local dir_queue = {}
    table.insert(dir_queue, {path = root_path, relative = ""})
    while #dir_queue > 0 and file_count < max_files do
        local current = table.remove(dir_queue, 1)
        local dir_path = current.path
        local relative_path = current.relative
        local i = 0
        while file_count < max_files do
            local file = r.EnumerateFiles(dir_path, i)
            if not file then break end
            if has_supported_extension(file) then
                local parent_folder = relative_path:match("([^/\\]+)$") or ""
                local full_path
                if dir_path:sub(-1) == sep then
                    full_path = dir_path .. file
                else
                    full_path = dir_path .. sep .. file
                end
                
                local is_video_or_image = is_video_or_image_file(file)
                
                local is_valid = true
                if not is_video_or_image then
                    local source = r.PCM_Source_CreateFromFile(full_path)
                    if source then
                        local sample_rate = r.GetMediaSourceSampleRate(source)
                        r.PCM_Source_Destroy(source)
                        if sample_rate == 0 then
                            is_valid = false
                        end
                    end
                end
                
                if is_valid then
                    local ext = string.lower(string.match(file, "%.([^%.]+)$") or "")
                    table.insert(result, {
                        name = file,
                        is_dir = false,
                        full_path = full_path,
                        parent_folder = parent_folder,
                        ext = ext,
                        name_lower = string.lower(file)
                    })
                    file_count = file_count + 1
                end
            end
            i = i + 1
        end
        local j = 0
        while true do
            local subdir = r.EnumerateSubdirectories(dir_path, j)
            if not subdir then break end
            local new_path = dir_path .. sep .. subdir
            local new_relative = relative_path ~= "" and (relative_path .. sep .. subdir) or subdir
            table.insert(dir_queue, {path = new_path, relative = new_relative})
            j = j + 1
        end
    end
    table.sort(result, function(a, b)
        return a.name:lower() < b.name:lower()
    end)
    return result, file_count
end

local function load_file_cache(location)
    local cache_file = cache_dir .. "file_cache_" .. location:gsub("[^%w]", "_") .. ".json"
    local file = io.open(cache_file, "r")
    if file then
        local json_str = file:read("*all")
        file:close()
        local data = json.decode(json_str)
        if data and data.location == location and data.files then
            return data.files, data.file_timestamps or {}, data.cache_time or 0, data.file_metadata or {}
        end
    end
    return nil, {}, 0, {}
end

save_fast_cache = function(location, files)
    local fast_file = cache_dir .. "fast_cache_" .. location:gsub("[^%w]", "_") .. ".lua"
    local f = io.open(fast_file, "w")
    if not f then return false end
    f:write("return {\n")
    for _, entry in ipairs(files) do
        f:write(string.format(
            '{name=%q,is_dir=false,full_path=%q,parent_folder=%q,ext=%q,name_lower=%q},\n',
            entry.name or "",
            entry.full_path or "",
            entry.parent_folder or "",
            entry.ext or "",
            entry.name_lower or string.lower(entry.name or "")
        ))
    end
    f:write("}\n")
    f:close()
    return true
end

local function load_fast_cache(location)
    local fast_file = cache_dir .. "fast_cache_" .. location:gsub("[^%w]", "_") .. ".lua"
    local chunk, err = loadfile(fast_file)
    if chunk then
        local ok, result = pcall(chunk)
        if ok and type(result) == "table" and #result > 0 then
            return result
        end
    end
    return nil
end

local function incremental_update_cache(location)
    local cached_files, cached_timestamps, cache_time, cached_metadata_table = load_file_cache(location)
    if not cached_files then
        cache_mgmt.scan_message = "Full scan..."
        return nil
    end
    
    local has_js_api = reaper.JS_Dialog_BrowseForSaveFile ~= nil
    if not has_js_api then
        cache_mgmt.scan_message = "Full scan (JS API not available)..."
        return nil
    end
    
    local existing_files = {}
    for _, file in ipairs(cached_files) do
        existing_files[file.full_path] = file
    end
    
    local updated_files = {}
    local changes_found = false
    local new_count = 0
    local modified_count = 0
    local removed_count = 0
    
    local function scan_directory(dir_path, relative_path)
        local i = 0
        while true do
            local filename = r.EnumerateFiles(dir_path, i)
            if not filename then break end
            
            if has_supported_extension(filename) then
                local full_path
                if dir_path:sub(-1) == sep then
                    full_path = dir_path .. filename
                else
                    full_path = dir_path .. sep .. filename
                end
                
                local cached_file = existing_files[full_path]
                if cached_file then
                    local retval, size, mtime = reaper.JS_File_Stat(full_path)
                    if retval and cached_timestamps[full_path] then
                        local current_mtime = tonumber(mtime) or 0
                        local cached_mtime = tonumber(cached_timestamps[full_path]) or 0
                        
                        if (current_mtime - cached_mtime) > 1 then
                            local is_video_or_image = is_video_or_image_file(filename)
                            
                            local is_valid = true
                            if not is_video_or_image then
                                local source = r.PCM_Source_CreateFromFile(full_path)
                                if source then
                                    local sample_rate = r.GetMediaSourceSampleRate(source)
                                    r.PCM_Source_Destroy(source)
                                    if sample_rate == 0 then
                                        is_valid = false
                                    end
                                end
                            end
                            
                            if is_valid then
                                table.insert(updated_files, cached_file)
                                modified_count = modified_count + 1
                                changes_found = true
                                cached_timestamps[full_path] = nil
                                if is_video_or_image then
                                    cached_metadata_table[full_path] = nil
                                else
                                    cached_metadata_table[full_path] = get_file_metadata(full_path)
                                end
                            else
                                removed_count = removed_count + 1
                                changes_found = true
                                cached_metadata_table[full_path] = nil
                            end
                        else
                            table.insert(updated_files, cached_file)
                        end
                    else
                        table.insert(updated_files, cached_file)
                    end
                    existing_files[full_path] = nil
                else
                    local parent_folder = relative_path:match("([^/\\]+)$") or ""
                    local is_video_or_image = is_video_or_image_file(filename)
                    
                    local is_valid = true
                    if not is_video_or_image then
                        local source = r.PCM_Source_CreateFromFile(full_path)
                        if source then
                            local sample_rate = r.GetMediaSourceSampleRate(source)
                            r.PCM_Source_Destroy(source)
                            if sample_rate == 0 then
                                is_valid = false
                            end
                        end
                    end
                    
                    if is_valid then
                        local ext = string.lower(string.match(filename, "%.([^%.]+)$") or "")
                        table.insert(updated_files, {
                            name = filename,
                            is_dir = false,
                            full_path = full_path,
                            parent_folder = parent_folder,
                            ext = ext,
                            name_lower = string.lower(filename)
                        })
                        new_count = new_count + 1
                        changes_found = true
                        if not is_video_or_image then
                            cached_metadata_table[full_path] = get_file_metadata(full_path)
                        else
                            cached_metadata_table[full_path] = nil
                        end
                    end
                end
            end
            i = i + 1
        end
        
        local j = 0
        while true do
            local subdir = r.EnumerateSubdirectories(dir_path, j)
            if not subdir then break end
            local new_path = dir_path .. sep .. subdir
            local new_relative = relative_path ~= "" and (relative_path .. sep .. subdir) or subdir
            scan_directory(new_path, new_relative)
            j = j + 1
        end
    end
    
    scan_directory(location, "")
    
    for path, _ in pairs(existing_files) do
        removed_count = removed_count + 1
        changes_found = true
        cached_metadata_table[path] = nil
    end
    
    if not changes_found then
        cache_mgmt.scan_message = "No changes - cache up-to-date"
        cache_mgmt.message_timer = os.time()
        return cached_files
    end
    
    table.sort(updated_files, function(a, b)
        return a.name:lower() < b.name:lower()
    end)
    
    local status_parts = {}
    if new_count > 0 then
        table.insert(status_parts, string.format("+%d new", new_count))
    end
    if modified_count > 0 then
        table.insert(status_parts, string.format("~%d modified", modified_count))
    end
    if removed_count > 0 then
        table.insert(status_parts, string.format("-%d removed", removed_count))
    end
    
    cache_mgmt.scan_message = table.concat(status_parts, ", ")
    cache_mgmt.message_timer = os.time()
    
    save_file_cache_with_timestamps(location, updated_files, cached_timestamps, cached_metadata_table)
    
    return updated_files
end

local function refresh_file_cache(location)
    local cache_file = cache_dir .. "file_cache_" .. location:gsub("[^%w]", "_") .. ".json"
    
    if cache_mgmt.loading_files then
        return
    end
    
    cache_mgmt.scan_message = "Scanning for changes..."
    cache_mgmt.message_timer = os.time()
    
    local updated_files = incremental_update_cache(location)
    
    if updated_files then
        search_filter.cached_flat_files = filter_visible_files(updated_files)
        search_filter.cached_location = location
        search_filter.filtered_files = search_filter.cached_flat_files
    else
        os.remove(cache_file)
        search_filter.cached_location = ""
        search_filter.cached_flat_files = {}
        cache_mgmt.loading_files = true
        cache_mgmt.show_progress = true
        cache_mgmt.processed_files = 0
        cache_mgmt.total_files = 0
        cached_metadata = {}
        category_cache = tkmb_catfix.fresh()
        cached_cat_counts = {}
        cached_cat_counts_loc = ""
        cached_cat_filter = {}
        cached_cat_filter_key = ""
        
        cache_mgmt.scan_message = "Counting files..."
        cache_mgmt.message_timer = os.time()
        
        r.defer(function()
            local scan_state = {
                dir_queue = {{path = location, relative = ""}},
                files = {},
                file_count = 0,
                phase = "counting",
                active_dir = nil,
                active_relative = "",
                active_file_index = 0
            }
            
            local function process_batch()
                local batch_size = 500
                local processed = 0
                
                if scan_state.phase == "counting" then
                    while processed < batch_size do
                        if not scan_state.active_dir then
                            if #scan_state.dir_queue == 0 then break end
                            local current = table.remove(scan_state.dir_queue, 1)
                            scan_state.active_dir = current.path
                            scan_state.active_relative = current.relative
                            scan_state.active_file_index = 0
                        end
                        
                        local dir_path = scan_state.active_dir
                        local relative_path = scan_state.active_relative
                        local filename = r.EnumerateFiles(dir_path, scan_state.active_file_index)
                        
                        if not filename then
                            local j = 0
                            while true do
                                local subdir = r.EnumerateSubdirectories(dir_path, j)
                                if not subdir then break end
                                local new_path = dir_path .. sep .. subdir
                                local new_relative = relative_path ~= "" and (relative_path .. sep .. subdir) or subdir
                                table.insert(scan_state.dir_queue, {path = new_path, relative = new_relative})
                                j = j + 1
                            end
                            scan_state.active_dir = nil
                        else
                            scan_state.active_file_index = scan_state.active_file_index + 1
                            
                            if has_supported_extension(filename) then
                                local parent_folder = relative_path:match("([^/\\]+)$") or ""
                                local full_path
                                if dir_path:sub(-1) == sep then
                                    full_path = dir_path .. filename
                                else
                                    full_path = dir_path .. sep .. filename
                                end
                                
                                local ext = string.lower(string.match(filename, "%.([^%.]+)$") or "")
                                
                                table.insert(scan_state.files, {
                                    name = filename,
                                    is_dir = false,
                                    full_path = full_path,
                                    parent_folder = parent_folder,
                                    ext = ext,
                                    name_lower = string.lower(filename)
                                })
                                scan_state.file_count = scan_state.file_count + 1
                                processed = processed + 1
                            end
                        end
                    end
                    
                    cache_mgmt.scan_message = string.format("Found %d files...", scan_state.file_count)
                    
                    if not scan_state.active_dir and #scan_state.dir_queue == 0 then
                        table.sort(scan_state.files, function(a, b)
                            return a.name:lower() < b.name:lower()
                        end)
                        
                        local non_video_count = 0
                        for _, file in ipairs(scan_state.files) do
                            if file.full_path and not is_video_or_image_file(file.full_path) then
                                non_video_count = non_video_count + 1
                            end
                        end
                        cache_mgmt.total_files = non_video_count
                        cache_mgmt.processed_files = 0
                        scan_state.phase = "metadata"
                        scan_state.current_index = 1
                    end
                    
                    r.defer(process_batch)
                elseif scan_state.phase == "metadata" then
                    save_file_cache_progressive(location, scan_state.files, scan_state.current_index)
                end
            end
            
            process_batch()
        end)
    end
end

local function clear_all_cache_files()
    local deleted_count = 0
    local i = 0
    
    while true do
        local file = r.EnumerateFiles(cache_dir, i)
        if not file then break end
        
        if file ~= "lufs_cache.json" and (file:match("%.json$") or file:match("^fast_cache_.*%.lua$")) then
            local file_path = cache_dir .. file
            local success = os.remove(file_path)
            if success then
                deleted_count = deleted_count + 1
            end
        end
        i = i + 1
    end
    
    search_filter.cached_location = ""
    search_filter.cached_flat_files = {}
    tree_cache.cache = {}
    cover_data_cache = {}
    cover_path_cache = {}
    bad_cover_cache = {}
    release_cover_image()
    
    cache_mgmt.scan_message = string.format("Cleared %d cache file(s)", deleted_count)
    cache_mgmt.message_timer = os.time()
    
    return deleted_count
end

local refresh_all_state = { active = false, queue = {}, total = 0, done = 0 }

local function process_refresh_all_queue()
    if not refresh_all_state.active then return end
    if cache_mgmt.loading_files then
        r.defer(process_refresh_all_queue)
        return
    end
    if #refresh_all_state.queue == 0 then
        refresh_all_state.active = false
        cache_mgmt.scan_message = string.format("Refreshed %d folder(s)", refresh_all_state.total)
        cache_mgmt.message_timer = os.time()
        return
    end
    local loc = table.remove(refresh_all_state.queue, 1)
    refresh_all_state.done = refresh_all_state.done + 1
    local progress_msg = string.format("Refreshing folder %d/%d...", refresh_all_state.done, refresh_all_state.total)
    cache_mgmt.scan_message = progress_msg
    cache_mgmt.message_timer = os.time()
    refresh_file_cache(loc)
    if not cache_mgmt.loading_files then
        cache_mgmt.scan_message = progress_msg
        cache_mgmt.message_timer = os.time()
    end
    r.defer(process_refresh_all_queue)
end

local function refresh_all_locations()
    if refresh_all_state.active then return 0 end
    if cache_mgmt.loading_files then return 0 end
    tree_cache.cache = {}
    refresh_all_state.queue = {}
    for _, loc in ipairs(file_location.locations or {}) do
        if loc and loc ~= "" then
            table.insert(refresh_all_state.queue, loc)
        end
    end
    refresh_all_state.total = #refresh_all_state.queue
    refresh_all_state.done = 0
    if refresh_all_state.total == 0 then return 0 end
    refresh_all_state.active = true
    process_refresh_all_queue()
    return refresh_all_state.total
end

-- Multi-selection. Shift+click selects a range, Ctrl+click toggles, Ctrl+A takes
-- everything in view, and Alt+click or a double-click inserts. Shift+click used to
-- insert; it was moved because every other browser uses it for ranges. A range
-- is worked out from the order the files are on screen in, so in Grouped view it
-- skips closed folders and in Tree view it follows the open branches. The tree
-- has no list of its own, so it hands its files in as it draws them and the
-- order of the previous frame is used. Grouped in one table: the chunk is close
-- to Lua's 200 local limit.
tkmb_sel = {
    anchor = nil,
    list = nil, plan = nil,            -- this frame's flat list, if one is drawn
    last_list = nil, last_plan = nil,
    tree_fill = {}, last_tree = {},    -- tree paths in drawing order
    set = {}, set_src = nil, set_n = -1,
}

function tkmb_sel.frame()
    tkmb_sel.last_list, tkmb_sel.last_plan = tkmb_sel.list, tkmb_sel.plan
    tkmb_sel.list, tkmb_sel.plan = nil, nil
    tkmb_sel.last_tree = tkmb_sel.tree_fill
    tkmb_sel.tree_fill = {}
end

-- TK select protocol: tells other TK scripts which file is selected here ("TK Theme Bit: replace samples"
-- reads it). "media_browser" = when it was selected or last clicked, and its path; "media_browser_beat"
-- shows that this window is open. Called once a frame, inside the ImGui frame.
function tkmb_sel.share()
    if not r.SetExtState then return end
    local now = r.time_precise()
    local path = playback.current_playing_file or ""
    local clicked = path ~= "" and r.ImGui_IsMouseClicked(ctx, 0)
        and r.ImGui_IsWindowHovered(ctx, r.ImGui_HoveredFlags_AnyWindow() | r.ImGui_HoveredFlags_AllowWhenBlockedByActiveItem())
    if path ~= tkmb_sel.shared or clicked then
        tkmb_sel.shared = path
        r.SetExtState("TK_SELECT", "media_browser", path ~= "" and ("%.3f|%s"):format(now, path) or "", false)
    end
    if now - (tkmb_sel.shared_at or 0) > 0.5 then
        tkmb_sel.shared_at = now
        r.SetExtState("TK_SELECT", "media_browser_beat", ("%.3f"):format(now), false)
    end
end

function tkmb_sel.lookup()
    local sel = file_location.selected_files
    if tkmb_sel.set_src ~= sel or tkmb_sel.set_n ~= #sel then
        local set = {}
        for _, path in ipairs(sel) do set[path] = true end
        tkmb_sel.set, tkmb_sel.set_src, tkmb_sel.set_n = set, sel, #sel
    end
    return tkmb_sel.set
end

function tkmb_sel.ordered_paths()
    local list = tkmb_sel.list or tkmb_sel.last_list
    local plan = tkmb_sel.list and tkmb_sel.plan or tkmb_sel.last_plan
    if list then
        local out = {}
        if plan then
            for _, row in ipairs(plan.rows) do
                local file = type(row) == "number" and list[row] or nil
                if file and not file.is_dir and file.full_path then out[#out + 1] = file.full_path end
            end
        else
            for _, file in ipairs(list) do
                if not file.is_dir and file.full_path then out[#out + 1] = file.full_path end
            end
        end
        return out
    end
    return tkmb_sel.last_tree
end

function tkmb_sel.select_all()
    local paths = tkmb_sel.ordered_paths()
    if #paths == 0 then return end
    local sel = {}
    for index, path in ipairs(paths) do sel[index] = path end
    file_location.selected_files = sel
end

-- Ctrl or Shift held on a click. The file that was highlighted before counts as
-- part of the selection, the way it does everywhere else.
function tkmb_sel.modifier_click(path, ctrl, shift)
    local current = playback.current_playing_file
    if #file_location.selected_files == 0 and current and current ~= "" and current ~= path then
        table.insert(file_location.selected_files, current)
    end
    if not shift then
        local set = tkmb_sel.lookup()
        if set[path] then
            for index, selected in ipairs(file_location.selected_files) do
                if selected == path then table.remove(file_location.selected_files, index) break end
            end
        else
            table.insert(file_location.selected_files, path)
        end
        tkmb_sel.anchor = path
        return
    end
    local order = tkmb_sel.ordered_paths()
    local from, to
    for index, p in ipairs(order) do
        if p == tkmb_sel.anchor then from = index end
        if p == path then to = index end
    end
    if not from then
        for index, p in ipairs(order) do
            if p == current then from = index break end
        end
    end
    if not to then return end
    from = from or to
    if from > to then from, to = to, from end
    if not ctrl then file_location.selected_files = {} end
    local set = tkmb_sel.lookup()
    for index = from, to do
        if not set[order[index]] then
            table.insert(file_location.selected_files, order[index])
            set[order[index]] = true
        end
    end
end

-- What a right-click acts on: the selection when the clicked file is part of
-- it, otherwise just the clicked file.
function tkmb_sel.targets(path)
    if #file_location.selected_files > 0 and tkmb_sel.lookup()[path] then
        return file_location.selected_files
    end
    return { path }
end

function tkmb_sel.insert(path)
    local track = r.GetSelectedTrack(0, 0)
    if not track then return false end
    insert_media_on_track(path, track, playback.use_original_speed, playback.current_playrate, AK.insert_pitch(path))
    return true
end

-- The selection in the order it is on screen, whatever order it was clicked
-- in. Files that have scrolled out of the list keep their place at the end.
function tkmb_sel.in_list_order(paths)
    local wanted, out = {}, {}
    for _, path in ipairs(paths) do wanted[path] = true end
    for _, path in ipairs(tkmb_sel.ordered_paths()) do
        if wanted[path] then
            out[#out + 1] = path
            wanted[path] = nil
        end
    end
    for _, path in ipairs(paths) do
        if wanted[path] then out[#out + 1] = path end
    end
    return out
end

-- Several files at once. "sequence" lays them end to end on the selected track
-- from the edit cursor; "tracks" puts each on a new track of its own below the
-- selected one, all starting at the edit cursor. Either way it is one undo
-- step, and the edit cursor ends up after the last of them.
function tkmb_sel.insert_many(paths, mode)
    local track = r.GetSelectedTrack(0, 0)
    if not track or #paths == 0 then return false end
    paths = tkmb_sel.in_list_order(paths)
    local start = r.GetCursorPosition()
    local finish = start
    r.Undo_BeginBlock()
    r.PreventUIRefresh(1)
    r.Main_OnCommand(40289, 0) -- unselect all items, so the new ones end up selected
    local next_index = math.floor(r.GetMediaTrackInfo_Value(track, "IP_TRACKNUMBER"))
    local pos = start
    for _, path in ipairs(paths) do
        local target = track
        if mode == "tracks" then
            r.InsertTrackAtIndex(next_index, true)
            target = r.GetTrack(0, next_index)
            next_index = next_index + 1
            local name = (path:match("([^/\\]+)$") or path):gsub("%.[^%.]+$", "")
            r.GetSetMediaTrackInfo_String(target, "P_NAME", name, true)
        end
        r.SetEditCurPos(mode == "tracks" and start or pos, false, false)
        local item = insert_media_on_track(path, target, playback.use_original_speed, playback.current_playrate, AK.insert_pitch(path))
        if item then
            local item_end = r.GetMediaItemInfo_Value(item, "D_POSITION") + r.GetMediaItemInfo_Value(item, "D_LENGTH")
            if mode ~= "tracks" then pos = item_end end
            if item_end > finish then finish = item_end end
        end
    end
    if mode == "tracks" then
        -- The selected track stays the one you picked, not the last new one.
        r.SetOnlyTrackSelected(track)
    end
    r.SetEditCurPos(finish, false, false)
    r.PreventUIRefresh(-1)
    r.UpdateArrange()
    r.TrackList_AdjustWindows(false)
    r.Undo_EndBlock(string.format("TK Media Browser: insert %d files%s", #paths, mode == "tracks" and " on separate tracks" or ""), -1)
    return true
end

-- Alt+click: on a file that is part of a multi-selection the whole selection
-- goes in, end to end; otherwise just that file. A double-click always means
-- one file, because the first click of it has already cleared the selection.
function tkmb_sel.alt_insert(path)
    if #file_location.selected_files > 1 and tkmb_sel.lookup()[path] then
        return tkmb_sel.insert_many(file_location.selected_files, "sequence")
    end
    return tkmb_sel.insert(path)
end

-- The insert entries at the top of a file's right-click menu.
function tkmb_sel.insert_menu(path, targets)
    local track = r.GetSelectedTrack(0, 0)
    if not track then return end
    if r.ImGui_MenuItem(ctx, "Insert at Edit Cursor") then
        insert_media_on_track(path, track, playback.use_original_speed, playback.current_playrate, AK.insert_pitch(path))
    end
    if targets and #targets > 1 then
        if r.ImGui_MenuItem(ctx, string.format("Insert %d files in sequence", #targets)) then
            tkmb_sel.insert_many(targets, "sequence")
        end
        if r.ImGui_MenuItem(ctx, string.format("Insert %d files on separate tracks", #targets)) then
            tkmb_sel.insert_many(targets, "tracks")
        end
    end
    r.ImGui_Separator(ctx)
end

-- A double-click without modifiers on the item just drawn.
function tkmb_sel.double_clicked()
    if not ui_settings.double_click_insert then return false end
    if not (r.ImGui_IsItemHovered(ctx) and r.ImGui_IsMouseDoubleClicked(ctx, 0)) then return false end
    return not (r.ImGui_IsKeyDown(ctx, r.ImGui_Mod_Ctrl()) or r.ImGui_IsKeyDown(ctx, r.ImGui_Mod_Shift()) or r.ImGui_IsKeyDown(ctx, r.ImGui_Mod_Alt()))
end

local function is_file_selected(file_path)
    return tkmb_sel.lookup()[file_path] == true
end

local function toggle_file_selection(file_path)
    for i, selected_path in ipairs(file_location.selected_files) do
        if selected_path == file_path then
            table.remove(file_location.selected_files, i)
            return
        end
    end
    table.insert(file_location.selected_files, file_path)
end

local function clear_file_selection()
    file_location.selected_files = {}
    file_location.last_selected_index = nil
end

local function select_file_range(start_index, end_index, files_list)
    if start_index > end_index then
        start_index, end_index = end_index, start_index
    end
    
    for i = start_index, end_index do
        if files_list[i] and not files_list[i].is_dir then
            local file_path = files_list[i].full_path
            if not is_file_selected(file_path) then
                table.insert(file_location.selected_files, file_path)
            end
        end
    end
end

local function read_directory_recursive(root_path)
    local cached, timestamps, cache_time = load_file_cache(root_path)
    if cached then
        return cached
    end
    local files = build_flat_file_list(root_path)
    save_file_cache(root_path, files)
    return files
end
local function apply_style()
end
local function update_monitor_positions()
    if waveform.normalized_sel_start >= 0 and waveform.normalized_sel_end > waveform.normalized_sel_start and waveform.monitor_file_path ~= "" then
        local source = r.PCM_Source_CreateFromFile(waveform.monitor_file_path)
        if source then
            local file_length = r.GetMediaSourceLength(source)
            r.PCM_Source_Destroy(source)
            if file_length and file_length > 0 then
                waveform.monitor_sel_start = waveform.normalized_sel_start * file_length / (playback.effective_playrate or 1.0)
                waveform.monitor_sel_end = waveform.normalized_sel_end * file_length / (playback.effective_playrate or 1.0)
            end
        end
    end
end
local function remove_style()
end
local function button_is_active(state_value)
    return state_value == true
end
local function draw_styled_button(label, width, is_active, callback)
    local result = false
    if is_active then
        result = reaper.ImGui_Button(ctx, label, width)
    else
        result = reaper.ImGui_Button(ctx, label, width)
    end
    if result then
        if callback then
            callback()
        end
    end
    return result
end
local function serialize(val, name, skipnewlines, depth)
    skipnewlines = skipnewlines or false
    depth = depth or 0
    local indent = string.rep(" ", depth)
    local function format_key(k)
        local t = type(k)
        if t == "number" then
            return "[" .. tostring(k) .. "]"
        elseif t == "string" then
            if k:match("^[_%a][_%w]*$") then
                return k
            else
                return "[" .. string.format("%q", k) .. "]"
            end
        else
            return "[" .. string.format("%q", tostring(k)) .. "]"
        end
    end
    local out = indent
    if name ~= nil then
        out = out .. format_key(name) .. " = "
    end
    local tv = type(val)
    if tv == "table" then
        out = out .. "{" .. (not skipnewlines and "\n" or "")
        for k, v in pairs(val) do
            out = out .. serialize(v, k, skipnewlines, depth + 1) .. "," .. (not skipnewlines and "\n" or "")
        end
        out = out .. string.rep(" ", depth) .. "}"
    elseif tv == "number" then
        out = out .. tostring(val)
    elseif tv == "string" then
        out = out .. string.format("%q", val)
    elseif tv == "boolean" then
        out = out .. (val and "true" or "false")
    else
        out = out .. string.format("%q", "[inserializeable datatype:" .. tv .. "]")
    end
    return out
end
local function LoadTexture(path)
    if texture_cache[path] then
        return texture_cache[path]
    end
    
    local ext = path:match("%.([^%.]+)$")
    if ext then ext = ext:lower() end
    
    local source_image = nil
    if ext == "png" then
        source_image = r.JS_LICE_LoadPNG(path)
    elseif ext == "jpg" or ext == "jpeg" then
        source_image = r.JS_LICE_LoadJPG(path)
    elseif ext == "bmp" then
        source_image = r.JS_LICE_LoadBMP(path)
    elseif ext == "gif" then
        return nil
    end
    
    if not source_image then return nil end
    
    local orig_width = r.JS_LICE_GetWidth(source_image)
    local orig_height = r.JS_LICE_GetHeight(source_image)
    
    local max_width = 800  
    local max_height = 120 
    
    local scale_x = max_width / orig_width
    local scale_y = max_height / orig_height
    local scale = math.min(scale_x, scale_y, 1.0)
    
    local target_width = math.floor(orig_width * scale)
    local target_height = math.floor(orig_height * scale)
    
    local scaled_image = r.JS_LICE_CreateBitmap(true, target_width, target_height)
    r.JS_LICE_ScaledBlit(scaled_image, 0, 0, target_width, target_height,
                         source_image, 0, 0, orig_width, orig_height,
                         1.0, "QUICKBLIT")
    
    local pixels = {}
    for y = 0, target_height - 1 do
        for x = 0, target_width - 1 do
            local color = r.JS_LICE_GetPixel(scaled_image, x, y)
            table.insert(pixels, color)
        end
    end
    r.JS_LICE_DestroyBitmap(source_image)
    r.JS_LICE_DestroyBitmap(scaled_image)
    
    texture_cache[path] = {
        pixels = pixels,
        width = target_width,
        height = target_height
    }
    return texture_cache[path]
end

local function LoadTextureHiRes(path)
    local cache_key = path .. "##hires"
    if texture_cache[cache_key] then
        return texture_cache[cache_key]
    end

    local ext = path:match("%.([^%.]+)$")
    if ext then ext = ext:lower() end

    local source_image = nil
    if ext == "png" then
        source_image = r.JS_LICE_LoadPNG(path)
    elseif ext == "jpg" or ext == "jpeg" then
        source_image = r.JS_LICE_LoadJPG(path)
    elseif ext == "bmp" then
        source_image = r.JS_LICE_LoadBMP(path)
    end
    if not source_image then return nil end

    local orig_width = r.JS_LICE_GetWidth(source_image)
    local orig_height = r.JS_LICE_GetHeight(source_image)

    local max_dim = 1024
    local scale = math.min(max_dim / orig_width, max_dim / orig_height, 1.0)
    local target_width = math.floor(orig_width * scale)
    local target_height = math.floor(orig_height * scale)

    local scaled_image = r.JS_LICE_CreateBitmap(true, target_width, target_height)
    r.JS_LICE_ScaledBlit(scaled_image, 0, 0, target_width, target_height,
                         source_image, 0, 0, orig_width, orig_height,
                         1.0, "QUICKBLIT")

    local pixels = {}
    for y = 0, target_height - 1 do
        for x = 0, target_width - 1 do
            local color = r.JS_LICE_GetPixel(scaled_image, x, y)
            table.insert(pixels, color)
        end
    end
    r.JS_LICE_DestroyBitmap(source_image)
    r.JS_LICE_DestroyBitmap(scaled_image)

    texture_cache[cache_key] = {
        pixels = pixels,
        width = target_width,
        height = target_height
    }
    return texture_cache[cache_key]
end

local function LoadVideoThumbnail(path)
    if texture_cache[path] then
        return texture_cache[path]
    end
    
    return nil
end

local function save_browser_position()
    local value = ui_settings.browser_position_left and "left" or "right"
    r.SetExtState("TK_MEDIA_BROWSER", "browser_position", value, true)
end
local function load_browser_position()
    local value = r.GetExtState("TK_MEDIA_BROWSER", "browser_position")
    if value ~= "" then
        ui_settings.browser_position_left = (value == "left")
    end
end
local function save_options()
    local file = io.open(r.GetResourcePath() .. "/Scripts/TK_media_browser_options.txt", "w")
    if file then
        local options = {
            auto_play = playback.auto_play,
            loop_play = playback.loop_play,
            random_play = playback.random_play,
            auto_progress = playback.auto_progress,
            min_display_time = playback.min_display_time,
            use_original_speed = playback.use_original_speed,
            tape_speed = playback.tape_speed,
            stop_on_insert = playback.stop_on_insert,
            link_transport = playback.link_transport,
            link_start_from_editcursor = playback.link_start_from_editcursor,
            use_exclusive_solo = playback.use_exclusive_solo,
            preview_volume = playback.preview_volume,
            sync_wait_for_next_measure = playback.sync_wait_for_next_measure,
            sync_start_division = playback.sync_start_division,
            force_beat_timebase = playback.force_beat_timebase,
            skip_first_silence = playback.skip_first_silence,
            skip_first_silence_threshold_db = playback.skip_first_silence_threshold_db,
            skip_first_silence_max_scan_seconds = playback.skip_first_silence_max_scan_seconds,
            auto_trim_silence = playback.auto_trim_silence,
            auto_trim_silence_threshold_db = playback.auto_trim_silence_threshold_db,
            auto_trim_silence_padding_ms = playback.auto_trim_silence_padding_ms,
            lufs_normalize_target = playback.lufs_normalize_target,
            preview_normalize = playback.preview_normalize,
            preview_normalize_mode = playback.preview_normalize_mode,
            preview_peak_target = playback.preview_peak_target,
            current_db = current_db,
            remember_last_location = file_location.remember_last_location,
            last_location_index = file_location.selected_location_index,
            show_oscilloscope = ui.show_oscilloscope,
            waveform_grid_overlay = ui.waveform_grid_overlay,
            current_view_mode = ui.current_view_mode,
            last_folder_location = file_location.last_folder_location,
            last_folder_index = file_location.last_folder_index,
            flat_view = file_location.flat_view,
            search_all = file_location.search_all,
            remember_window_position = ui.remember_window_position,
            window_x = ui.window_x,
            window_y = ui.window_y,
            file_browser_open = ui_settings.file_browser_open,
            browser_position_left = ui_settings.browser_position_left,
            window_bg_brightness = tkmb_tk.saved("window_bg_brightness"),
            window_opacity = ui_settings.window_opacity,
            text_brightness = tkmb_tk.saved("text_brightness"),
            grid_brightness = tkmb_tk.saved("grid_brightness"),
            button_brightness = tkmb_tk.saved("button_brightness"),
            button_text_brightness = tkmb_tk.saved("button_text_brightness"),
            waveform_hue = ui_settings.waveform_hue,
            waveform_thickness = ui_settings.waveform_thickness,
            waveform_resolution_multiplier = ui_settings.waveform_resolution_multiplier,
            accent_hue = tkmb_tk.saved("accent_hue"),
            follow_tk_theme = ui_settings.follow_tk_theme,
            selection_hue = tkmb_tk.saved("selection_hue"),
            selection_saturation = ui_settings.selection_saturation,
            show_cover_art = ui_settings.show_cover_art,
            show_waveform_bg = ui_settings.show_waveform_bg,
            show_folder_add_buttons = ui_settings.show_folder_add_buttons,
            flatten_search_results = ui_settings.flatten_search_results,
            folder_pane_match_results = ui_settings.folder_pane_match_results,
            folder_pane_left_align = ui_settings.folder_pane_left_align,
            group_by_folder = ui_settings.group_by_folder,
            show_progress_bar = ui_settings.show_progress_bar,
            show_waveform_panel = ui_settings.show_waveform_panel,
            double_click_insert = ui_settings.double_click_insert,
            show_tag_strip = ui_settings.show_tag_strip,
            tag_strip_open = ui_settings.tag_strip_open,
            folder_grid = ui_settings.folder_grid,
            folder_tile_size = ui_settings.folder_tile_size,
            folder_expanded = ui.folder_expanded,
            strip_layout = ui_settings.strip_layout,
            hide_scrollbar = ui_settings.hide_scrollbar,
            pass_keys_to_reaper = ui_settings.pass_keys_to_reaper,
            compact_view = ui_settings.compact_view,
            selected_font = ui_settings.selected_font,
            button_height = ui_settings.button_height,
            use_numaplayer = ui_settings.use_numaplayer,
            numaplayer_preset = ui_settings.numaplayer_preset,
            use_selected_track_for_midi = ui_settings.use_selected_track_for_midi,
            use_selected_track_for_audio = ui_settings.use_selected_track_for_audio,
            slice_sensitivity = ui_settings.slice_sensitivity,
            pitch_detection_enabled = ui.pitch_detection_enabled,
            custom_folder_names = file_location.custom_folder_names,
            custom_folder_colors = file_location.custom_folder_colors,
            custom_folder_images = file_location.custom_folder_images,
            visible_columns = ui_settings.visible_columns,
            show_spectral_view = waveform.show_spectral_view,
            auto_selected_category = ui.auto_selected_category,
            shape_filter = tkmb_shape.mode,
            auto_source_location = ui.auto_source_location,
            auto_source_index = ui.auto_source_index,
            waveform_preview_height = ui.waveform_preview_height,
            strip_nav_height = ui.strip_nav_height,
            strip_osc_height = ui.strip_osc_height,
            left_panel_width = ui.left_panel_width,
            filter_audio = ui_settings.filter_audio,
            filter_midi = ui_settings.filter_midi,
            filter_video = ui_settings.filter_video,
            filter_image = ui_settings.filter_image,
            saved_search_no_jump = ui_settings.saved_search_no_jump,
            pitch_stability_time_sec = ui_settings.pitch_stability_time_sec,
            pitch_update_interval_sec = ui_settings.pitch_update_interval_sec,
            pitch_consistency_tolerance = ui_settings.pitch_consistency_tolerance,
            pitch_history_size = ui_settings.pitch_history_size,
            pitch_note_change_tolerance = ui_settings.pitch_note_change_tolerance,
            auto_key_enabled = AK.enabled,
            auto_key_tonic = AK.tonic,
            auto_key_mode = AK.mode,
            auto_key_skip_percussive = AK.skip_percussive,
            auto_key_from_filename = AK.from_filename,
            auto_key_bare_letters = AK.bare_letters,
            auto_key_detect_audio = AK.detect_audio,
            auto_key_audition = AK.audition_on_click
        }
        file:write(serialize(options))
        file:close()
    end
end
AK.save = save_options

function apply_filter_change()
    search_filter.cached_flat_files = {}
    search_filter.cached_location = ""
    search_filter.filtered_files = {}
    tree_cache.cache = {}
    category_cache = tkmb_catfix.fresh()
    cached_cat_counts = {}
    cached_cat_counts_loc = ""
    cached_cat_filter = {}
    cached_cat_filter_key = ""
    clear_sort_cache()
    save_options()
end

-- Preset management functions
local function get_settings_table()
    return {
        auto_play = playback.auto_play,
        loop_play = playback.loop_play,
        random_play = playback.random_play,
        auto_progress = playback.auto_progress,
        min_display_time = playback.min_display_time,
        use_original_speed = playback.use_original_speed,
        tape_speed = playback.tape_speed,
        stop_on_insert = playback.stop_on_insert,
        link_transport = playback.link_transport,
        link_start_from_editcursor = playback.link_start_from_editcursor,
        use_exclusive_solo = playback.use_exclusive_solo,
        preview_volume = playback.preview_volume,
        sync_wait_for_next_measure = playback.sync_wait_for_next_measure,
        sync_start_division = playback.sync_start_division,
        force_beat_timebase = playback.force_beat_timebase,
        skip_first_silence = playback.skip_first_silence,
        skip_first_silence_threshold_db = playback.skip_first_silence_threshold_db,
        skip_first_silence_max_scan_seconds = playback.skip_first_silence_max_scan_seconds,
        auto_trim_silence = playback.auto_trim_silence,
        auto_trim_silence_threshold_db = playback.auto_trim_silence_threshold_db,
        auto_trim_silence_padding_ms = playback.auto_trim_silence_padding_ms,
        lufs_normalize_target = playback.lufs_normalize_target,
        preview_normalize = playback.preview_normalize,
        preview_normalize_mode = playback.preview_normalize_mode,
        preview_peak_target = playback.preview_peak_target,
        show_oscilloscope = ui.show_oscilloscope,
        waveform_grid_overlay = ui.waveform_grid_overlay,
        flat_view = file_location.flat_view,
        file_browser_open = ui_settings.file_browser_open,
        browser_position_left = ui_settings.browser_position_left,
        window_bg_brightness = tkmb_tk.saved("window_bg_brightness"),
        window_opacity = ui_settings.window_opacity,
        text_brightness = tkmb_tk.saved("text_brightness"),
        grid_brightness = tkmb_tk.saved("grid_brightness"),
        button_brightness = tkmb_tk.saved("button_brightness"),
        button_text_brightness = tkmb_tk.saved("button_text_brightness"),
        waveform_hue = ui_settings.waveform_hue,
        waveform_thickness = ui_settings.waveform_thickness,
        waveform_resolution_multiplier = ui_settings.waveform_resolution_multiplier,
        accent_hue = tkmb_tk.saved("accent_hue"),
        selection_hue = tkmb_tk.saved("selection_hue"),
        selection_saturation = ui_settings.selection_saturation,
        show_cover_art = ui_settings.show_cover_art,
        show_waveform_bg = ui_settings.show_waveform_bg,
        show_folder_add_buttons = ui_settings.show_folder_add_buttons,
        flatten_search_results = ui_settings.flatten_search_results,
        folder_pane_match_results = ui_settings.folder_pane_match_results,
        folder_pane_left_align = ui_settings.folder_pane_left_align,
        group_by_folder = ui_settings.group_by_folder,
        show_progress_bar = ui_settings.show_progress_bar,
        show_waveform_panel = ui_settings.show_waveform_panel,
        double_click_insert = ui_settings.double_click_insert,
        show_tag_strip = ui_settings.show_tag_strip,
        tag_strip_open = ui_settings.tag_strip_open,
        folder_grid = ui_settings.folder_grid,
        folder_tile_size = ui_settings.folder_tile_size,
        strip_layout = ui_settings.strip_layout,
        hide_scrollbar = ui_settings.hide_scrollbar,
        pass_keys_to_reaper = ui_settings.pass_keys_to_reaper,
        compact_view = ui_settings.compact_view,
        selected_font = ui_settings.selected_font,
        button_height = ui_settings.button_height,
        visible_columns = ui_settings.visible_columns,
        show_spectral_view = waveform.show_spectral_view,
        pitch_detection_enabled = ui.pitch_detection_enabled,
        waveform_preview_height = ui.waveform_preview_height,
        strip_nav_height = ui.strip_nav_height,
        strip_osc_height = ui.strip_osc_height,
        left_panel_width = ui.left_panel_width,
        filter_audio = ui_settings.filter_audio,
        filter_midi = ui_settings.filter_midi,
        filter_video = ui_settings.filter_video,
        filter_image = ui_settings.filter_image
    }
end

local function apply_settings_from_table(settings)
    if not settings then return false end
    
    playback.auto_play = settings.auto_play
    playback.loop_play = settings.loop_play
    playback.random_play = settings.random_play or false
    playback.auto_progress = settings.auto_progress or false
    playback.min_display_time = (settings.min_display_time or 0) > 0 and 1.0 or 0
    playback.use_original_speed = settings.use_original_speed
    playback.tape_speed = settings.tape_speed or false
    playback.stop_on_insert = settings.stop_on_insert ~= false
    playback.link_transport = settings.link_transport or false
    playback.link_start_from_editcursor = settings.link_start_from_editcursor or false
    playback.use_exclusive_solo = settings.use_exclusive_solo ~= nil and settings.use_exclusive_solo or true
    playback.preview_volume = settings.preview_volume
    playback.sync_wait_for_next_measure = settings.sync_wait_for_next_measure or false
    playback.sync_start_division = settings.sync_start_division or "bar"
    playback.force_beat_timebase = settings.force_beat_timebase or false
    playback.skip_first_silence = settings.skip_first_silence or false
    playback.skip_first_silence_threshold_db = settings.skip_first_silence_threshold_db or -60
    playback.skip_first_silence_max_scan_seconds = settings.skip_first_silence_max_scan_seconds or 10.0
    playback.auto_trim_silence = settings.auto_trim_silence or false
    playback.auto_trim_silence_threshold_db = math.max(-96, math.min(-12, tonumber(settings.auto_trim_silence_threshold_db) or -48))
    playback.auto_trim_silence_padding_ms = math.max(0, math.min(250, tonumber(settings.auto_trim_silence_padding_ms) or 8))
    playback.lufs_normalize_target = settings.lufs_normalize_target or -18.0
    playback.preview_normalize = settings.preview_normalize and true or false
    playback.preview_normalize_mode = (settings.preview_normalize_mode == "lufs") and "lufs" or "peak"
    playback.preview_peak_target = math.max(-24, math.min(0, tonumber(settings.preview_peak_target) or -3.0))
    waveform.leading_silence_cache = {}
    ui.show_oscilloscope = settings.show_oscilloscope
    ui.waveform_grid_overlay = settings.waveform_grid_overlay or false
    waveform.show_spectral_view = settings.show_spectral_view or false
    file_location.flat_view = settings.flat_view ~= nil and settings.flat_view or false
    ui_settings.file_browser_open = settings.file_browser_open ~= nil and settings.file_browser_open or false
    ui_settings.browser_position_left = settings.browser_position_left ~= nil and settings.browser_position_left or true
    ui_settings.window_bg_brightness = settings.window_bg_brightness ~= nil and settings.window_bg_brightness or 0.12
    ui_settings.window_opacity = settings.window_opacity ~= nil and settings.window_opacity or 0.94
    ui_settings.text_brightness = settings.text_brightness ~= nil and settings.text_brightness or 1.0
    ui_settings.grid_brightness = settings.grid_brightness ~= nil and settings.grid_brightness or 1.0
    ui_settings.button_brightness = settings.button_brightness ~= nil and settings.button_brightness or 0.25
    ui_settings.button_text_brightness = settings.button_text_brightness ~= nil and settings.button_text_brightness or 1.0
    ui_settings.waveform_hue = settings.waveform_hue ~= nil and settings.waveform_hue or 0.55
    ui_settings.waveform_thickness = settings.waveform_thickness ~= nil and settings.waveform_thickness or 1.0
    ui_settings.waveform_resolution_multiplier = settings.waveform_resolution_multiplier ~= nil and settings.waveform_resolution_multiplier or 2.0
    ui_settings.accent_hue = settings.accent_hue ~= nil and settings.accent_hue or 0.55
    ui_settings.selection_hue = settings.selection_hue ~= nil and settings.selection_hue or 0.16
    ui_settings.selection_saturation = settings.selection_saturation ~= nil and settings.selection_saturation or 1.0
    if settings.show_cover_art ~= nil then ui_settings.show_cover_art = settings.show_cover_art else ui_settings.show_cover_art = true end
    ui_settings.show_waveform_bg = settings.show_waveform_bg ~= nil and settings.show_waveform_bg or false
    ui_settings.show_folder_add_buttons = settings.show_folder_add_buttons ~= nil and settings.show_folder_add_buttons or true
    ui_settings.flatten_search_results = settings.flatten_search_results ~= nil and settings.flatten_search_results or false
    ui_settings.folder_pane_match_results = settings.folder_pane_match_results ~= false
    ui_settings.folder_pane_left_align = settings.folder_pane_left_align == true
    ui_settings.group_by_folder = settings.group_by_folder == true
    ui_settings.show_progress_bar = settings.show_progress_bar ~= false
    ui_settings.show_waveform_panel = settings.show_waveform_panel ~= false
    ui_settings.double_click_insert = settings.double_click_insert ~= false
    ui_settings.show_tag_strip = settings.show_tag_strip ~= false
    ui_settings.tag_strip_open = settings.tag_strip_open ~= false
    ui_settings.folder_grid = settings.folder_grid == true
    ui_settings.folder_tile_size = settings.folder_tile_size or 96
    ui_settings.strip_layout = settings.strip_layout == true
    ui_settings.hide_scrollbar = settings.hide_scrollbar ~= nil and settings.hide_scrollbar or false
    ui_settings.pass_keys_to_reaper = settings.pass_keys_to_reaper == true
    if settings.compact_view ~= nil then ui_settings.compact_view = settings.compact_view end
    ui_settings.selected_font = settings.selected_font or "Default"
    ui_settings.button_height = settings.button_height or 20
    ui_settings.visible_columns = settings.visible_columns or {name = true, size = true, date = true, duration = true, samplerate = true, bitdepth = true, channels = true}
    ui.pitch_detection_enabled = settings.pitch_detection_enabled ~= nil and settings.pitch_detection_enabled or true
    ui.waveform_preview_height = settings.waveform_preview_height or 92
    ui.strip_nav_height = settings.strip_nav_height or 160
    ui.strip_osc_height = settings.strip_osc_height or 110
    ui.left_panel_width = settings.left_panel_width or 200
    if settings.filter_audio ~= nil then ui_settings.filter_audio = settings.filter_audio end
    if settings.filter_midi  ~= nil then ui_settings.filter_midi  = settings.filter_midi  end
    if settings.filter_video ~= nil then ui_settings.filter_video = settings.filter_video end
    if settings.filter_image ~= nil then ui_settings.filter_image = settings.filter_image end
    
    font_objects = {}
    update_fonts()
    
    save_options()
    return true
end

local function save_preset(preset_name)
    if not preset_name or preset_name == "" then return false end
    
    local settings = get_settings_table()
    local json_string = json.encode(settings)
    
    local file = io.open(presets_dir .. preset_name .. ".json", "w")
    if file then
        file:write(json_string)
        file:close()
        return true
    end
    return false
end

local function load_preset(preset_name)
    if not preset_name or preset_name == "" then return false, "No preset name provided" end
    
    local file = io.open(presets_dir .. preset_name .. ".json", "r")
    if not file then
        return false, "Preset file not found"
    end
    
    local content = file:read("*all")
    file:close()
    
    local success, settings = pcall(json.decode, content)
    if not success then
        return false, "Invalid JSON format in preset file"
    end
    
    if not settings or type(settings) ~= "table" then
        return false, "Corrupted preset data"
    end
    
    local apply_success = apply_settings_from_table(settings)
    if not apply_success then
        return false, "Failed to apply settings"
    end
    
    return true, "Success"
end

local function get_preset_list()
    local presets = {}
    local i = 0
    repeat
        local file = r.EnumerateFiles(presets_dir, i)
        if file and file:match("%.json$") then
            local name = file:gsub("%.json$", "")
            table.insert(presets, name)
        end
        i = i + 1
    until not file
    return presets
end

local function delete_preset(preset_name)
    if not preset_name or preset_name == "" then return false end
    os.remove(presets_dir .. preset_name .. ".json")
    return true
end

local function load_options()
    local file = io.open(r.GetResourcePath() .. "/Scripts/TK_media_browser_options.txt", "r")
    if file then
        local content = file:read("*all")
        file:close()
        local chunk, err = load("return " .. content)
        if chunk then
            local ok, options = pcall(chunk)
            if not ok then options = nil end
            ui.current_view_mode = options.current_view_mode or "folders"
            if ui.current_view_mode == "settings" or ui.current_view_mode == "shortcuts" then ui.current_view_mode = "folders" end
            if ui.current_view_mode == "ai_samples" then ui.current_view_mode = "auto" end
            file_location.last_folder_location = options.last_folder_location or ""
            file_location.last_folder_index = options.last_folder_index or 1
            ui.show_oscilloscope = options.show_oscilloscope
            ui.waveform_grid_overlay = options.waveform_grid_overlay or false
            ui.waveform_preview_height = options.waveform_preview_height or 92
            ui.strip_nav_height = options.strip_nav_height or 160
            ui.folder_expanded = options.folder_expanded or {}
            ui.strip_osc_height = options.strip_osc_height or 110
            ui.left_panel_width = options.left_panel_width or 200
            waveform.show_spectral_view = options.show_spectral_view or false
            if options.filter_audio ~= nil then ui_settings.filter_audio = options.filter_audio end
            if options.filter_midi  ~= nil then ui_settings.filter_midi  = options.filter_midi  end
            if options.filter_video ~= nil then ui_settings.filter_video = options.filter_video end
            if options.filter_image ~= nil then ui_settings.filter_image = options.filter_image end
            if options.saved_search_no_jump ~= nil then ui_settings.saved_search_no_jump = options.saved_search_no_jump end
            if options.pitch_stability_time_sec    ~= nil then ui_settings.pitch_stability_time_sec    = options.pitch_stability_time_sec    end
            if options.pitch_update_interval_sec   ~= nil then ui_settings.pitch_update_interval_sec   = options.pitch_update_interval_sec   end
            if options.pitch_consistency_tolerance ~= nil then ui_settings.pitch_consistency_tolerance = options.pitch_consistency_tolerance end
            if options.pitch_history_size          ~= nil then ui_settings.pitch_history_size          = options.pitch_history_size          end
            if options.pitch_note_change_tolerance ~= nil then ui_settings.pitch_note_change_tolerance = options.pitch_note_change_tolerance end
            if options.auto_key_enabled ~= nil then AK.enabled = options.auto_key_enabled and true or false end
            if tonumber(options.auto_key_tonic) then AK.tonic = math.floor(tonumber(options.auto_key_tonic)) % 12 end
            if options.auto_key_mode == "major" or options.auto_key_mode == "minor" then AK.mode = options.auto_key_mode end
            if options.auto_key_skip_percussive ~= nil then AK.skip_percussive = options.auto_key_skip_percussive and true or false end
            if options.auto_key_from_filename ~= nil then AK.from_filename = options.auto_key_from_filename and true or false end
            if options.auto_key_bare_letters ~= nil then AK.bare_letters = options.auto_key_bare_letters and true or false end
            if options.auto_key_detect_audio ~= nil then AK.detect_audio = options.auto_key_detect_audio and true or false end
            if options.auto_key_audition ~= nil then AK.audition_on_click = options.auto_key_audition and true or false end
            if options.current_view_mode ~= "collections" and options.current_view_mode ~= "auto" then
                file_location.flat_view = options.flat_view ~= nil and options.flat_view or false
            end
            file_location.saved_folder_flat_view = options.flat_view ~= nil and options.flat_view or false
            playback.auto_play = options.auto_play
            playback.loop_play = options.loop_play
            playback.random_play = options.random_play or false
            playback.auto_progress = options.auto_progress or false
            playback.min_display_time = (options.min_display_time or 0) > 0 and 1.0 or 0
            playback.use_original_speed = options.use_original_speed
            playback.tape_speed = options.tape_speed or false
            playback.stop_on_insert = options.stop_on_insert ~= false
            playback.link_transport = options.link_transport or false
            playback.link_start_from_editcursor = options.link_start_from_editcursor or false
            playback.use_exclusive_solo = options.use_exclusive_solo ~= nil and options.use_exclusive_solo or true
            playback.preview_volume = options.preview_volume
            playback.sync_wait_for_next_measure = options.sync_wait_for_next_measure or false
            playback.sync_start_division = options.sync_start_division or "bar"
            playback.force_beat_timebase = options.force_beat_timebase or false
            playback.skip_first_silence = options.skip_first_silence or false
            playback.skip_first_silence_threshold_db = options.skip_first_silence_threshold_db or -60
            playback.skip_first_silence_max_scan_seconds = options.skip_first_silence_max_scan_seconds or 10.0
            playback.auto_trim_silence = options.auto_trim_silence or false
            playback.auto_trim_silence_threshold_db = math.max(-96, math.min(-12, tonumber(options.auto_trim_silence_threshold_db) or -48))
            playback.auto_trim_silence_padding_ms = math.max(0, math.min(250, tonumber(options.auto_trim_silence_padding_ms) or 8))
            playback.lufs_normalize_target = options.lufs_normalize_target or -18.0
            playback.preview_normalize = options.preview_normalize and true or false
            playback.preview_normalize_mode = (options.preview_normalize_mode == "lufs") and "lufs" or "peak"
            playback.preview_peak_target = math.max(-24, math.min(0, tonumber(options.preview_peak_target) or -3.0))
            current_db = options.current_db
            file_location.remember_last_location = options.remember_last_location ~= nil and options.remember_last_location or true
            file_location.search_all = options.search_all or false
            ui.remember_window_position = options.remember_window_position ~= nil and options.remember_window_position or true
            ui.window_x = options.window_x ~= nil and options.window_x or 100
            ui.window_y = options.window_y ~= nil and options.window_y or 100
            ui_settings.file_browser_open = options.file_browser_open ~= nil and options.file_browser_open or false
            ui_settings.browser_position_left = options.browser_position_left ~= nil and options.browser_position_left or true
            ui_settings.window_bg_brightness = options.window_bg_brightness ~= nil and options.window_bg_brightness or 0.12
            ui_settings.window_opacity = options.window_opacity ~= nil and options.window_opacity or 0.94
            ui_settings.text_brightness = options.text_brightness ~= nil and options.text_brightness or 1.0
            ui_settings.grid_brightness = options.grid_brightness ~= nil and options.grid_brightness or 1.0
            ui_settings.button_brightness = options.button_brightness ~= nil and options.button_brightness or 0.25
            ui_settings.button_text_brightness = options.button_text_brightness ~= nil and options.button_text_brightness or 1.0
            ui_settings.waveform_hue = options.waveform_hue ~= nil and options.waveform_hue or 0.55
            ui_settings.waveform_thickness = options.waveform_thickness ~= nil and options.waveform_thickness or 1.0
            ui_settings.waveform_resolution_multiplier = options.waveform_resolution_multiplier ~= nil and options.waveform_resolution_multiplier or 2.0
            ui_settings.accent_hue = options.accent_hue ~= nil and options.accent_hue or 0.55
            ui_settings.selection_hue = options.selection_hue ~= nil and options.selection_hue or 0.16
            ui_settings.selection_saturation = options.selection_saturation ~= nil and options.selection_saturation or 1.0
            ui_settings.follow_tk_theme = options.follow_tk_theme == true
            if options.show_cover_art ~= nil then ui_settings.show_cover_art = options.show_cover_art else ui_settings.show_cover_art = true end
            if options.show_waveform_bg ~= nil then
                ui_settings.show_waveform_bg = options.show_waveform_bg
            else
                ui_settings.show_waveform_bg = true
            end
            if options.show_folder_add_buttons ~= nil then
                ui_settings.show_folder_add_buttons = options.show_folder_add_buttons
            else
                ui_settings.show_folder_add_buttons = true
            end
            ui_settings.flatten_search_results = options.flatten_search_results == true
            ui_settings.folder_pane_match_results = options.folder_pane_match_results ~= false
            ui_settings.folder_pane_left_align = options.folder_pane_left_align == true
            ui_settings.group_by_folder = options.group_by_folder == true
            ui_settings.show_progress_bar = options.show_progress_bar ~= false
            ui_settings.show_waveform_panel = options.show_waveform_panel ~= false
            ui_settings.double_click_insert = options.double_click_insert ~= false
            ui_settings.show_tag_strip = options.show_tag_strip ~= false
            ui_settings.tag_strip_open = options.tag_strip_open ~= false
            ui_settings.folder_grid = options.folder_grid == true
            ui_settings.folder_tile_size = options.folder_tile_size or 96
            ui_settings.strip_layout = options.strip_layout == true
            if options.hide_scrollbar ~= nil then
                ui_settings.hide_scrollbar = options.hide_scrollbar
            else
                ui_settings.hide_scrollbar = false
            end
            ui_settings.pass_keys_to_reaper = options.pass_keys_to_reaper == true
            if options.compact_view ~= nil then
                ui_settings.compact_view = options.compact_view
            end
            ui_settings.selected_font = options.selected_font or "Arial"
            ui_settings.button_height = options.button_height or 25
            ui_settings.use_numaplayer = options.use_numaplayer or false
            ui_settings.numaplayer_preset = options.numaplayer_preset or ""
            ui_settings.use_selected_track_for_midi = options.use_selected_track_for_midi or false
            ui_settings.use_selected_track_for_audio = options.use_selected_track_for_audio or false
            ui_settings.slice_sensitivity = options.slice_sensitivity ~= nil and options.slice_sensitivity or 0.5
            ui.pitch_detection_enabled = options.pitch_detection_enabled ~= nil and options.pitch_detection_enabled or true
            file_location.custom_folder_names = options.custom_folder_names or {}
            file_location.custom_folder_colors = options.custom_folder_colors or {}
            file_location.custom_folder_images = options.custom_folder_images or {}
            if options.visible_columns then
                ui_settings.visible_columns = options.visible_columns
            end
            ui.auto_selected_category = options.auto_selected_category or "All"
            tkmb_shape.mode = options.shape_filter or "all"
            ui.auto_source_location = options.auto_source_location or ""
            ui.auto_source_index = options.auto_source_index or 0
            if file_location.remember_last_location and options.last_location_index then
                file_location.selected_location_index = options.last_location_index
            end
        else
            save_options()
            local f2 = io.open(r.GetResourcePath() .. "/Scripts/TK_media_browser_options.txt", "r")
            if f2 then
                local content2 = f2:read("*all")
                f2:close()
                local chunk2 = load("return " .. content2)
                if chunk2 then
                    local ok2, options2 = pcall(chunk2)
                    if ok2 and options2 then
                        ui.current_view_mode = options2.current_view_mode or "folders"
                        if ui.current_view_mode == "settings" or ui.current_view_mode == "shortcuts" then ui.current_view_mode = "folders" end
                        if ui.current_view_mode == "ai_samples" then ui.current_view_mode = "auto" end
                        file_location.last_folder_location = options2.last_folder_location or ""
                        file_location.last_folder_index = options2.last_folder_index or 1
                        ui.show_oscilloscope = options2.show_oscilloscope
                        ui.waveform_grid_overlay = options2.waveform_grid_overlay or false
                        if options2.current_view_mode ~= "collections" and options2.current_view_mode ~= "auto" then
                            file_location.flat_view = options2.flat_view ~= nil and options2.flat_view or false
                        end
                        file_location.saved_folder_flat_view = options2.flat_view ~= nil and options2.flat_view or false
                        playback.auto_play = options2.auto_play
                        playback.loop_play = options2.loop_play
                        playback.random_play = options2.random_play or false
                        playback.auto_progress = options2.auto_progress or false
                        playback.min_display_time = (options2.min_display_time or 0) > 0 and 1.0 or 0
                        playback.use_original_speed = options2.use_original_speed
                        playback.tape_speed = options2.tape_speed or false
                        playback.stop_on_insert = options2.stop_on_insert ~= false
                        playback.link_transport = options2.link_transport or false
                        playback.preview_volume = options2.preview_volume
                        playback.skip_first_silence = options2.skip_first_silence or false
                        playback.skip_first_silence_threshold_db = options2.skip_first_silence_threshold_db or -60
                        playback.skip_first_silence_max_scan_seconds = options2.skip_first_silence_max_scan_seconds or 10.0
                        playback.auto_trim_silence = options2.auto_trim_silence or false
                        playback.auto_trim_silence_threshold_db = math.max(-96, math.min(-12, tonumber(options2.auto_trim_silence_threshold_db) or -48))
                        playback.auto_trim_silence_padding_ms = math.max(0, math.min(250, tonumber(options2.auto_trim_silence_padding_ms) or 8))
                        playback.lufs_normalize_target = options2.lufs_normalize_target or -18.0
                        playback.preview_normalize = options2.preview_normalize and true or false
                        playback.preview_normalize_mode = (options2.preview_normalize_mode == "lufs") and "lufs" or "peak"
                        playback.preview_peak_target = math.max(-24, math.min(0, tonumber(options2.preview_peak_target) or -3.0))
                        current_db = options2.current_db
                        file_location.remember_last_location = options2.remember_last_location ~= nil and options2.remember_last_location or true
                        ui.remember_window_position = options2.remember_window_position ~= nil and options2.remember_window_position or true
                        ui.window_x = options2.window_x ~= nil and options2.window_x or 100
                        ui.window_y = options2.window_y ~= nil and options2.window_y or 100
                        ui_settings.file_browser_open = options2.file_browser_open ~= nil and options2.file_browser_open or false
                        ui_settings.browser_position_left = options2.browser_position_left ~= nil and options2.browser_position_left or true
                        ui_settings.window_bg_brightness = options2.window_bg_brightness ~= nil and options2.window_bg_brightness or 0.12
                        ui_settings.window_opacity = options2.window_opacity ~= nil and options2.window_opacity or 0.94
                        ui_settings.text_brightness = options2.text_brightness ~= nil and options2.text_brightness or 1.0
                        ui_settings.grid_brightness = options2.grid_brightness ~= nil and options2.grid_brightness or 1.0
                        ui_settings.button_brightness = options2.button_brightness ~= nil and options2.button_brightness or 0.25
                        ui_settings.button_text_brightness = options2.button_text_brightness ~= nil and options2.button_text_brightness or 1.0
                        ui_settings.waveform_hue = options2.waveform_hue ~= nil and options2.waveform_hue or 0.55
                        ui_settings.waveform_thickness = options2.waveform_thickness ~= nil and options2.waveform_thickness or 1.0
                        ui_settings.accent_hue = options2.accent_hue ~= nil and options2.accent_hue or 0.55
                        ui_settings.follow_tk_theme = options2.follow_tk_theme == true
                        if options2.show_cover_art ~= nil then ui_settings.show_cover_art = options2.show_cover_art else ui_settings.show_cover_art = true end
                        if options2.show_waveform_bg ~= nil then
                            ui_settings.show_waveform_bg = options2.show_waveform_bg
                        else
                            ui_settings.show_waveform_bg = true
                        end
                        if options2.show_folder_add_buttons ~= nil then
                            ui_settings.show_folder_add_buttons = options2.show_folder_add_buttons
                        else
                            ui_settings.show_folder_add_buttons = true
                        end
                        ui_settings.flatten_search_results = options2.flatten_search_results == true
                        ui_settings.folder_pane_match_results = options2.folder_pane_match_results ~= false
                        ui_settings.folder_pane_left_align = options2.folder_pane_left_align == true
                        ui_settings.group_by_folder = options2.group_by_folder == true
                        ui_settings.show_progress_bar = options2.show_progress_bar ~= false
                        ui_settings.show_waveform_panel = options2.show_waveform_panel ~= false
                        ui_settings.double_click_insert = options2.double_click_insert ~= false
                        ui_settings.show_tag_strip = options2.show_tag_strip ~= false
                        ui_settings.tag_strip_open = options2.tag_strip_open ~= false
                        ui_settings.folder_grid = options2.folder_grid == true
                        ui_settings.folder_tile_size = options2.folder_tile_size or 96
                        ui_settings.strip_layout = options2.strip_layout == true
                        if options2.hide_scrollbar ~= nil then
                            ui_settings.hide_scrollbar = options2.hide_scrollbar
                        else
                            ui_settings.hide_scrollbar = false
                        end
                        ui_settings.pass_keys_to_reaper = options2.pass_keys_to_reaper == true
                        ui_settings.selected_font = options2.selected_font or "Arial"
                        ui_settings.button_height = options2.button_height or 25
                        ui_settings.use_numaplayer = options2.use_numaplayer or false
                        ui.pitch_detection_enabled = options2.pitch_detection_enabled ~= nil and options2.pitch_detection_enabled or true
                        file_location.custom_folder_names = options2.custom_folder_names or {}
                        ui.auto_selected_category = options2.auto_selected_category or "All"
                        ui.auto_source_location = options2.auto_source_location or ""
                        ui.auto_source_index = options2.auto_source_index or 0
                        ui.waveform_preview_height = options2.waveform_preview_height or 92
                        ui.strip_nav_height = options2.strip_nav_height or 160
                        ui.folder_expanded = options2.folder_expanded or {}
                        ui.strip_osc_height = options2.strip_osc_height or 110
                        ui.left_panel_width = options2.left_panel_width or 200
                        if file_location.remember_last_location and options2.last_location_index then
                            file_location.selected_location_index = options2.last_location_index
                        end
                    end
                end
            end
        end
    end
end
local function save_search_history()
    for i, term in ipairs(search_filter.search_history) do
        r.SetExtState("TK_MEDIA_BROWSER", "search_history_" .. i, term, true)
    end
    r.SetExtState("TK_MEDIA_BROWSER", "search_history_count", tostring(#search_filter.search_history), true)
end
local function load_search_history()
    local count = tonumber(r.GetExtState("TK_MEDIA_BROWSER", "search_history_count")) or 0
    search_filter.search_history = {}
    for i = 1, math.min(count, search_filter.max_search_history) do
        local term = r.GetExtState("TK_MEDIA_BROWSER", "search_history_" .. i)
        if term and term ~= "" then
            table.insert(search_filter.search_history, term)
        end
    end
end
local function add_to_search_history(term)
    if term == "" then return end
    for i = #search_filter.search_history, 1, -1 do
        if search_filter.search_history[i] == term then
            table.remove(search_filter.search_history, i)
        end
    end
    table.insert(search_filter.search_history, 1, term)
    while #search_filter.search_history > search_filter.max_search_history do
        table.remove(search_filter.search_history)
    end
    save_search_history()
end

function save_saved_searches()
    local file = io.open(r.GetResourcePath() .. "/Scripts/TK_media_browser_searches.txt", "w")
    if file then
        local payload = {
            version = 2,
            items = saved_searches.items,
            group_meta = saved_searches.group_meta or {},
            subgroup_meta = saved_searches.subgroup_meta or {},
            subgroup2_meta = saved_searches.subgroup2_meta or {},
            group_order = saved_searches.group_order or {},
            subgroup_order = saved_searches.subgroup_order or {},
            subgroup2_order = saved_searches.subgroup2_order or {},
        }
        file:write(serialize(payload))
        file:close()
    end
end

function load_saved_searches()
    local file = io.open(r.GetResourcePath() .. "/Scripts/TK_media_browser_searches.txt", "r")
    if not file then return end
    local content = file:read("*all")
    file:close()
    if not content or content == "" then return end
    local chunk = load("return " .. content)
    if not chunk then return end
    local ok, data = pcall(chunk)
    if not (ok and type(data) == "table") then return end

    if data.items and type(data.items) == "table" then
        saved_searches.items           = data.items
        saved_searches.group_meta      = data.group_meta or {}
        saved_searches.subgroup_meta   = data.subgroup_meta or {}
        saved_searches.subgroup2_meta  = data.subgroup2_meta or {}
        saved_searches.group_order     = data.group_order or {}
        saved_searches.subgroup_order  = data.subgroup_order or {}
        saved_searches.subgroup2_order = data.subgroup2_order or {}
    else
        saved_searches.items           = data
        saved_searches.group_meta      = {}
        saved_searches.subgroup_meta   = {}
        saved_searches.subgroup2_meta  = {}
        saved_searches.group_order     = {}
        saved_searches.subgroup_order  = {}
        saved_searches.subgroup2_order = {}
    end

    for _, it in ipairs(saved_searches.items) do
        if type(it.group) ~= "string" or it.group == "" then
            it.group = "Uncategorized"
        end
        if it.subgroup ~= nil and (type(it.subgroup) ~= "string" or it.subgroup == "") then
            it.subgroup = nil
        end
        if it.subgroup2 ~= nil and (type(it.subgroup2) ~= "string" or it.subgroup2 == "") then
            it.subgroup2 = nil
        end
    end
end

function _ss_ensure_group_order(group)
    saved_searches.group_order = saved_searches.group_order or {}
    for _, g in ipairs(saved_searches.group_order) do
        if g == group then return end
    end
    if group == "Uncategorized" then
        table.insert(saved_searches.group_order, group)
    else
        local insert_at = #saved_searches.group_order + 1
        for idx, g in ipairs(saved_searches.group_order) do
            if g == "Uncategorized" then insert_at = idx break end
        end
        table.insert(saved_searches.group_order, insert_at, group)
    end
end

function _ss_ensure_subgroup_order(group, sub)
    saved_searches.subgroup_order = saved_searches.subgroup_order or {}
    saved_searches.subgroup_order[group] = saved_searches.subgroup_order[group] or {}
    for _, s in ipairs(saved_searches.subgroup_order[group]) do
        if s == sub then return end
    end
    table.insert(saved_searches.subgroup_order[group], sub)
end

function _ss_ensure_subgroup2_order(group, sub, sub2)
    saved_searches.subgroup2_order = saved_searches.subgroup2_order or {}
    local key = group .. "::" .. sub
    saved_searches.subgroup2_order[key] = saved_searches.subgroup2_order[key] or {}
    for _, s2 in ipairs(saved_searches.subgroup2_order[key]) do
        if s2 == sub2 then return end
    end
    table.insert(saved_searches.subgroup2_order[key], sub2)
end

function get_saved_search_group_color(group)
    local m = saved_searches.group_meta and saved_searches.group_meta[group]
    return m and m.color or nil
end

function set_saved_search_group_color(group, color)
    saved_searches.group_meta = saved_searches.group_meta or {}
    saved_searches.group_meta[group] = saved_searches.group_meta[group] or {}
    saved_searches.group_meta[group].color = color
    save_saved_searches()
end

function get_saved_search_subgroup_color(group, sub)
    local key = group .. "::" .. sub
    local m = saved_searches.subgroup_meta and saved_searches.subgroup_meta[key]
    return m and m.color or nil
end

function set_saved_search_subgroup_color(group, sub, color)
    saved_searches.subgroup_meta = saved_searches.subgroup_meta or {}
    local key = group .. "::" .. sub
    saved_searches.subgroup_meta[key] = saved_searches.subgroup_meta[key] or {}
    saved_searches.subgroup_meta[key].color = color
    save_saved_searches()
end

function get_saved_search_subgroup2_color(group, sub, sub2)
    local key = group .. "::" .. sub .. "::" .. sub2
    local m = saved_searches.subgroup2_meta and saved_searches.subgroup2_meta[key]
    return m and m.color or nil
end

function set_saved_search_subgroup2_color(group, sub, sub2, color)
    saved_searches.subgroup2_meta = saved_searches.subgroup2_meta or {}
    local key = group .. "::" .. sub .. "::" .. sub2
    saved_searches.subgroup2_meta[key] = saved_searches.subgroup2_meta[key] or {}
    saved_searches.subgroup2_meta[key].color = color
    save_saved_searches()
end

function move_saved_search_group(group, dir)
    local order = saved_searches.group_order or {}
    local idx
    for i, g in ipairs(order) do if g == group then idx = i break end end
    if not idx then return end
    local target = idx + dir
    if target < 1 or target > #order then return end
    order[idx], order[target] = order[target], order[idx]
    save_saved_searches()
end

function move_saved_search_subgroup(group, sub, dir)
    saved_searches.subgroup_order = saved_searches.subgroup_order or {}
    local order = saved_searches.subgroup_order[group] or {}
    local idx
    for i, s in ipairs(order) do if s == sub then idx = i break end end
    if not idx then return end
    local target = idx + dir
    if target < 1 or target > #order then return end
    order[idx], order[target] = order[target], order[idx]
    save_saved_searches()
end

function move_saved_search_subgroup2(group, sub, sub2, dir)
    saved_searches.subgroup2_order = saved_searches.subgroup2_order or {}
    local key = group .. "::" .. sub
    local order = saved_searches.subgroup2_order[key] or {}
    local idx
    for i, s2 in ipairs(order) do if s2 == sub2 then idx = i break end end
    if not idx then return end
    local target = idx + dir
    if target < 1 or target > #order then return end
    order[idx], order[target] = order[target], order[idx]
    save_saved_searches()
end

function get_saved_search_groups()
    local seen, list = {}, {}
    for _, it in ipairs(saved_searches.items) do
        local g = it.group or "Uncategorized"
        if not seen[g] then
            seen[g] = true
            list[#list+1] = g
        end
    end
    saved_searches.group_order = saved_searches.group_order or {}
    for _, g in ipairs(saved_searches.group_order) do
        if not seen[g] then
            seen[g] = true
            list[#list+1] = g
        end
    end
    if not seen["Uncategorized"] then
        list[#list+1] = "Uncategorized"
        seen["Uncategorized"] = true
    end
    for _, g in ipairs(list) do _ss_ensure_group_order(g) end
    local order_idx = {}
    for i, g in ipairs(saved_searches.group_order) do order_idx[g] = i end
    table.sort(list, function(a, b)
        return (order_idx[a] or 1e9) < (order_idx[b] or 1e9)
    end)
    return list
end

function get_saved_search_subgroups(group)
    local seen, list = {}, {}
    for _, it in ipairs(saved_searches.items) do
        if (it.group or "Uncategorized") == group and it.subgroup and it.subgroup ~= "" then
            if not seen[it.subgroup] then
                seen[it.subgroup] = true
                list[#list+1] = it.subgroup
            end
        end
    end
    saved_searches.subgroup_order = saved_searches.subgroup_order or {}
    local order = saved_searches.subgroup_order[group] or {}
    for _, s in ipairs(order) do
        if not seen[s] then
            seen[s] = true
            list[#list+1] = s
        end
    end
    for _, s in ipairs(list) do _ss_ensure_subgroup_order(group, s) end
    local order_idx = {}
    for i, s in ipairs(saved_searches.subgroup_order[group] or {}) do order_idx[s] = i end
    table.sort(list, function(a, b)
        return (order_idx[a] or 1e9) < (order_idx[b] or 1e9)
    end)
    return list
end

function get_saved_search_subgroups2(group, sub)
    local seen, list = {}, {}
    for _, it in ipairs(saved_searches.items) do
        if (it.group or "Uncategorized") == group and it.subgroup == sub and it.subgroup2 and it.subgroup2 ~= "" then
            if not seen[it.subgroup2] then
                seen[it.subgroup2] = true
                list[#list+1] = it.subgroup2
            end
        end
    end
    saved_searches.subgroup2_order = saved_searches.subgroup2_order or {}
    local key = group .. "::" .. sub
    local order = saved_searches.subgroup2_order[key] or {}
    for _, s2 in ipairs(order) do
        if not seen[s2] then
            seen[s2] = true
            list[#list+1] = s2
        end
    end
    for _, s2 in ipairs(list) do _ss_ensure_subgroup2_order(group, sub, s2) end
    local order_idx = {}
    for i, s2 in ipairs(saved_searches.subgroup2_order[key] or {}) do order_idx[s2] = i end
    table.sort(list, function(a, b)
        return (order_idx[a] or 1e9) < (order_idx[b] or 1e9)
    end)
    return list
end

function get_saved_searches_in(group, subgroup, subgroup2)
    local out = {}
    for i, it in ipairs(saved_searches.items) do
        local g = it.group or "Uncategorized"
        local sg = it.subgroup
        local sg2 = it.subgroup2
        if g == group and (sg or "") == (subgroup or "") and (sg2 or "") == (subgroup2 or "") then
            out[#out+1] = { index = i, item = it }
        end
    end
    return out
end

function move_saved_search(index, new_group, new_subgroup, new_subgroup2)
    local it = saved_searches.items[index]
    if not it then return false end
    if type(new_group) ~= "string" or new_group == "" then new_group = "Uncategorized" end
    if new_subgroup == "" then new_subgroup = nil end
    if new_subgroup2 == "" or new_subgroup == nil then new_subgroup2 = nil end
    it.group = new_group
    it.subgroup = new_subgroup
    it.subgroup2 = new_subgroup2
    save_saved_searches()
    return true
end

function rename_saved_search_group(old_name, new_name)
    new_name = (new_name or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if new_name == "" then return false, "Empty name" end
    if old_name == new_name then return true end
    for _, it in ipairs(saved_searches.items) do
        if (it.group or "Uncategorized") == old_name then
            it.group = new_name
        end
    end
    saved_searches.group_meta = saved_searches.group_meta or {}
    if saved_searches.group_meta[old_name] then
        saved_searches.group_meta[new_name] = saved_searches.group_meta[old_name]
        saved_searches.group_meta[old_name] = nil
    end
    saved_searches.group_order = saved_searches.group_order or {}
    for i, g in ipairs(saved_searches.group_order) do
        if g == old_name then saved_searches.group_order[i] = new_name break end
    end
    saved_searches.subgroup_order = saved_searches.subgroup_order or {}
    if saved_searches.subgroup_order[old_name] then
        saved_searches.subgroup_order[new_name] = saved_searches.subgroup_order[old_name]
        saved_searches.subgroup_order[old_name] = nil
    end
    saved_searches.subgroup_meta = saved_searches.subgroup_meta or {}
    local renamed = {}
    for k, v in pairs(saved_searches.subgroup_meta) do
        local g, s = k:match("^(.-)::(.+)$")
        if g == old_name then
            renamed[new_name .. "::" .. s] = v
        else
            renamed[k] = v
        end
    end
    saved_searches.subgroup_meta = renamed

    saved_searches.subgroup2_order = saved_searches.subgroup2_order or {}
    local s2_order_renamed = {}
    for k, v in pairs(saved_searches.subgroup2_order) do
        local g, s = k:match("^(.-)::(.+)$")
        if g == old_name then
            s2_order_renamed[new_name .. "::" .. s] = v
        else
            s2_order_renamed[k] = v
        end
    end
    saved_searches.subgroup2_order = s2_order_renamed

    saved_searches.subgroup2_meta = saved_searches.subgroup2_meta or {}
    local s2_meta_renamed = {}
    for k, v in pairs(saved_searches.subgroup2_meta) do
        local g, s, s2 = k:match("^(.-)::(.-)::(.+)$")
        if g == old_name then
            s2_meta_renamed[new_name .. "::" .. s .. "::" .. s2] = v
        else
            s2_meta_renamed[k] = v
        end
    end
    saved_searches.subgroup2_meta = s2_meta_renamed

    save_saved_searches()
    return true
end

function rename_saved_search_subgroup(group, old_name, new_name)
    new_name = (new_name or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if new_name == "" then return false, "Empty name" end
    if old_name == new_name then return true end
    for _, it in ipairs(saved_searches.items) do
        if (it.group or "Uncategorized") == group and it.subgroup == old_name then
            it.subgroup = new_name
        end
    end
    saved_searches.subgroup_meta = saved_searches.subgroup_meta or {}
    local old_key = group .. "::" .. old_name
    local new_key = group .. "::" .. new_name
    if saved_searches.subgroup_meta[old_key] then
        saved_searches.subgroup_meta[new_key] = saved_searches.subgroup_meta[old_key]
        saved_searches.subgroup_meta[old_key] = nil
    end
    saved_searches.subgroup_order = saved_searches.subgroup_order or {}
    local order = saved_searches.subgroup_order[group]
    if order then
        for i, s in ipairs(order) do
            if s == old_name then order[i] = new_name break end
        end
    end
    saved_searches.subgroup2_order = saved_searches.subgroup2_order or {}
    if saved_searches.subgroup2_order[old_key] then
        saved_searches.subgroup2_order[new_key] = saved_searches.subgroup2_order[old_key]
        saved_searches.subgroup2_order[old_key] = nil
    end
    saved_searches.subgroup2_meta = saved_searches.subgroup2_meta or {}
    local prefix = old_key .. "::"
    local s2_renamed = {}
    for k, v in pairs(saved_searches.subgroup2_meta) do
        if k:sub(1, #prefix) == prefix then
            s2_renamed[new_key .. "::" .. k:sub(#prefix + 1)] = v
        else
            s2_renamed[k] = v
        end
    end
    saved_searches.subgroup2_meta = s2_renamed
    save_saved_searches()
    return true
end

function rename_saved_search_subgroup2(group, sub, old_name, new_name)
    new_name = (new_name or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if new_name == "" then return false, "Empty name" end
    if old_name == new_name then return true end
    for _, it in ipairs(saved_searches.items) do
        if (it.group or "Uncategorized") == group and it.subgroup == sub and it.subgroup2 == old_name then
            it.subgroup2 = new_name
        end
    end
    saved_searches.subgroup2_meta = saved_searches.subgroup2_meta or {}
    local old_key = group .. "::" .. sub .. "::" .. old_name
    local new_key = group .. "::" .. sub .. "::" .. new_name
    if saved_searches.subgroup2_meta[old_key] then
        saved_searches.subgroup2_meta[new_key] = saved_searches.subgroup2_meta[old_key]
        saved_searches.subgroup2_meta[old_key] = nil
    end
    saved_searches.subgroup2_order = saved_searches.subgroup2_order or {}
    local order = saved_searches.subgroup2_order[group .. "::" .. sub]
    if order then
        for i, s2 in ipairs(order) do
            if s2 == old_name then order[i] = new_name break end
        end
    end
    save_saved_searches()
    return true
end

function delete_saved_search_group(group, mode)
    if group == "Uncategorized" and mode ~= "delete_items" then
        for _, it in ipairs(saved_searches.items) do
            if (it.group or "Uncategorized") == "Uncategorized" then
                it.subgroup = nil
                it.subgroup2 = nil
            end
        end
        save_saved_searches()
        return
    end
    if mode == "delete_items" then
        for i = #saved_searches.items, 1, -1 do
            if (saved_searches.items[i].group or "Uncategorized") == group then
                table.remove(saved_searches.items, i)
            end
        end
    else
        for _, it in ipairs(saved_searches.items) do
            if (it.group or "Uncategorized") == group then
                it.group = "Uncategorized"
                it.subgroup = nil
                it.subgroup2 = nil
            end
        end
    end
    saved_searches.group_meta = saved_searches.group_meta or {}
    saved_searches.group_meta[group] = nil
    saved_searches.group_order = saved_searches.group_order or {}
    for i = #saved_searches.group_order, 1, -1 do
        if saved_searches.group_order[i] == group then
            table.remove(saved_searches.group_order, i)
        end
    end
    saved_searches.subgroup_order = saved_searches.subgroup_order or {}
    saved_searches.subgroup_order[group] = nil
    saved_searches.subgroup_meta = saved_searches.subgroup_meta or {}
    local prefix = group .. "::"
    for k in pairs(saved_searches.subgroup_meta) do
        if k:sub(1, #prefix) == prefix then
            saved_searches.subgroup_meta[k] = nil
        end
    end
    saved_searches.subgroup2_order = saved_searches.subgroup2_order or {}
    for k in pairs(saved_searches.subgroup2_order) do
        if k:sub(1, #prefix) == prefix then
            saved_searches.subgroup2_order[k] = nil
        end
    end
    saved_searches.subgroup2_meta = saved_searches.subgroup2_meta or {}
    for k in pairs(saved_searches.subgroup2_meta) do
        if k:sub(1, #prefix) == prefix then
            saved_searches.subgroup2_meta[k] = nil
        end
    end
    save_saved_searches()
end

function delete_saved_search_subgroup(group, subgroup, mode)
    if mode == "delete_items" then
        for i = #saved_searches.items, 1, -1 do
            local it = saved_searches.items[i]
            if (it.group or "Uncategorized") == group and it.subgroup == subgroup then
                table.remove(saved_searches.items, i)
            end
        end
    else
        for _, it in ipairs(saved_searches.items) do
            if (it.group or "Uncategorized") == group and it.subgroup == subgroup then
                it.subgroup = nil
                it.subgroup2 = nil
            end
        end
    end
    saved_searches.subgroup_meta = saved_searches.subgroup_meta or {}
    saved_searches.subgroup_meta[group .. "::" .. subgroup] = nil
    saved_searches.subgroup_order = saved_searches.subgroup_order or {}
    local order = saved_searches.subgroup_order[group]
    if order then
        for i = #order, 1, -1 do
            if order[i] == subgroup then table.remove(order, i) end
        end
    end
    saved_searches.subgroup2_order = saved_searches.subgroup2_order or {}
    saved_searches.subgroup2_order[group .. "::" .. subgroup] = nil
    saved_searches.subgroup2_meta = saved_searches.subgroup2_meta or {}
    local prefix2 = group .. "::" .. subgroup .. "::"
    for k in pairs(saved_searches.subgroup2_meta) do
        if k:sub(1, #prefix2) == prefix2 then
            saved_searches.subgroup2_meta[k] = nil
        end
    end
    save_saved_searches()
end

function delete_saved_search_subgroup2(group, subgroup, subgroup2, mode)
    if mode == "delete_items" then
        for i = #saved_searches.items, 1, -1 do
            local it = saved_searches.items[i]
            if (it.group or "Uncategorized") == group and it.subgroup == subgroup and it.subgroup2 == subgroup2 then
                table.remove(saved_searches.items, i)
            end
        end
    else
        for _, it in ipairs(saved_searches.items) do
            if (it.group or "Uncategorized") == group and it.subgroup == subgroup and it.subgroup2 == subgroup2 then
                it.subgroup2 = nil
            end
        end
    end
    saved_searches.subgroup2_meta = saved_searches.subgroup2_meta or {}
    saved_searches.subgroup2_meta[group .. "::" .. subgroup .. "::" .. subgroup2] = nil
    saved_searches.subgroup2_order = saved_searches.subgroup2_order or {}
    local order = saved_searches.subgroup2_order[group .. "::" .. subgroup]
    if order then
        for i = #order, 1, -1 do
            if order[i] == subgroup2 then table.remove(order, i) end
        end
    end
    save_saved_searches()
end

local _ct = function() return file_location.collections_tree end

function save_collections_tree()
    local ct = _ct()
    if not ct then return end
    if tkmb_tags then tkmb_tags.version = tkmb_tags.version + 1 end
    local file = io.open(r.GetResourcePath() .. "/Scripts/TK_media_browser_collections.txt", "w")
    if file then
        local payload = {
            version = 1,
            items = ct.items or {},
            group_meta = ct.group_meta or {},
            subgroup_meta = ct.subgroup_meta or {},
            subgroup2_meta = ct.subgroup2_meta or {},
            group_order = ct.group_order or {},
            subgroup_order = ct.subgroup_order or {},
            subgroup2_order = ct.subgroup2_order or {},
        }
        file:write(serialize(payload))
        file:close()
    end
end

local function _migrate_old_collections_into_tree()
    local ct = _ct()
    local seen = {}
    local files = {}
    if r.EnumerateFiles then
        local i = 0
        while true do
            local fn = r.EnumerateFiles(collections_dir, i)
            if not fn then break end
            if fn:lower():sub(-5) == ".json" then
                files[#files + 1] = fn
            end
            i = i + 1
        end
    end
    for _, fn in ipairs(files) do
        local coll_name = fn:sub(1, -6)
        local db
        do
            local f = io.open(collections_dir .. fn, "r")
            if f then
                local content = f:read("*all")
                f:close()
                if content and content ~= "" then
                    local ok, decoded = pcall(json.decode, content)
                    if ok then db = decoded end
                end
            end
        end
        if db and type(db.items) == "table" then
            ct.group_order[#ct.group_order + 1] = coll_name
            for _, it in ipairs(db.items) do
                local path = it.path or it.full_path
                if type(path) == "string" and path ~= "" then
                    local cats = it.categories
                    if type(cats) == "table" and #cats > 0 then
                        for _, cat in ipairs(cats) do
                            local key = coll_name .. "::" .. cat .. "::" .. path
                            if not seen[key] then
                                seen[key] = true
                                ct.items[#ct.items + 1] = {
                                    name = path:match("([^/\\]+)$") or path,
                                    path = path,
                                    group = coll_name,
                                    subgroup = cat,
                                    created = os.date("%Y-%m-%d %H:%M:%S"),
                                }
                            end
                        end
                    else
                        local key = coll_name .. "::__nosub__::" .. path
                        if not seen[key] then
                            seen[key] = true
                            ct.items[#ct.items + 1] = {
                                name = path:match("([^/\\]+)$") or path,
                                path = path,
                                group = coll_name,
                                subgroup = nil,
                                created = os.date("%Y-%m-%d %H:%M:%S"),
                            }
                        end
                    end
                end
            end
        end
    end
end

function load_collections_tree()
    local ct = _ct()
    ct.items = {}
    ct.group_meta = {}
    ct.subgroup_meta = {}
    ct.subgroup2_meta = {}
    ct.group_order = {}
    ct.subgroup_order = {}
    ct.subgroup2_order = {}
    local file = io.open(r.GetResourcePath() .. "/Scripts/TK_media_browser_collections.txt", "r")
    if file then
        local content = file:read("*all")
        file:close()
        if content and content ~= "" then
            local chunk = load("return " .. content)
            if chunk then
                local ok, data = pcall(chunk)
                if ok and type(data) == "table" and type(data.items) == "table" then
                    ct.items           = data.items
                    ct.group_meta      = data.group_meta or {}
                    ct.subgroup_meta   = data.subgroup_meta or {}
                    ct.subgroup2_meta  = data.subgroup2_meta or {}
                    ct.group_order     = data.group_order or {}
                    ct.subgroup_order  = data.subgroup_order or {}
                    ct.subgroup2_order = data.subgroup2_order or {}
                    for _, it in ipairs(ct.items) do
                        if type(it.group) ~= "string" or it.group == "" then it.group = "Uncategorized" end
                        if it.subgroup ~= nil and (type(it.subgroup) ~= "string" or it.subgroup == "") then
                            it.subgroup = nil
                        end
                        if it.subgroup2 ~= nil and (type(it.subgroup2) ~= "string" or it.subgroup2 == "") then
                            it.subgroup2 = nil
                        end
                    end
                    return
                end
            end
        end
    end
    _migrate_old_collections_into_tree()
    save_collections_tree()
end

function _ct_ensure_group_order(group)
    local ct = _ct()
    ct.group_order = ct.group_order or {}
    for _, g in ipairs(ct.group_order) do
        if g == group then return end
    end
    if group == "Uncategorized" then
        table.insert(ct.group_order, group)
    else
        local insert_at = #ct.group_order + 1
        for idx, g in ipairs(ct.group_order) do
            if g == "Uncategorized" then insert_at = idx break end
        end
        table.insert(ct.group_order, insert_at, group)
    end
end

function _ct_ensure_subgroup_order(group, sub)
    local ct = _ct()
    ct.subgroup_order = ct.subgroup_order or {}
    ct.subgroup_order[group] = ct.subgroup_order[group] or {}
    for _, s in ipairs(ct.subgroup_order[group]) do
        if s == sub then return end
    end
    table.insert(ct.subgroup_order[group], sub)
end

function _ct_ensure_subgroup2_order(group, sub, sub2)
    local ct = _ct()
    ct.subgroup2_order = ct.subgroup2_order or {}
    local key = group .. "::" .. sub
    ct.subgroup2_order[key] = ct.subgroup2_order[key] or {}
    for _, s2 in ipairs(ct.subgroup2_order[key]) do
        if s2 == sub2 then return end
    end
    table.insert(ct.subgroup2_order[key], sub2)
end

function get_collections_group_color(group)
    local ct = _ct()
    local m = ct.group_meta and ct.group_meta[group]
    return m and m.color or nil
end

function set_collections_group_color(group, color)
    local ct = _ct()
    ct.group_meta = ct.group_meta or {}
    ct.group_meta[group] = ct.group_meta[group] or {}
    ct.group_meta[group].color = color
    save_collections_tree()
end

function get_collections_subgroup_color(group, sub)
    local ct = _ct()
    local key = group .. "::" .. sub
    local m = ct.subgroup_meta and ct.subgroup_meta[key]
    return m and m.color or nil
end

function set_collections_subgroup_color(group, sub, color)
    local ct = _ct()
    ct.subgroup_meta = ct.subgroup_meta or {}
    local key = group .. "::" .. sub
    ct.subgroup_meta[key] = ct.subgroup_meta[key] or {}
    ct.subgroup_meta[key].color = color
    save_collections_tree()
end

function get_collections_subgroup2_color(group, sub, sub2)
    local ct = _ct()
    local key = group .. "::" .. sub .. "::" .. sub2
    local m = ct.subgroup2_meta and ct.subgroup2_meta[key]
    return m and m.color or nil
end

function set_collections_subgroup2_color(group, sub, sub2, color)
    local ct = _ct()
    ct.subgroup2_meta = ct.subgroup2_meta or {}
    local key = group .. "::" .. sub .. "::" .. sub2
    ct.subgroup2_meta[key] = ct.subgroup2_meta[key] or {}
    ct.subgroup2_meta[key].color = color
    save_collections_tree()
end

function move_collections_group(group, dir)
    local ct = _ct()
    local order = ct.group_order or {}
    local idx
    for i, g in ipairs(order) do if g == group then idx = i break end end
    if not idx then return end
    local target = idx + dir
    if target < 1 or target > #order then return end
    order[idx], order[target] = order[target], order[idx]
    save_collections_tree()
end

function move_collections_subgroup(group, sub, dir)
    local ct = _ct()
    ct.subgroup_order = ct.subgroup_order or {}
    local order = ct.subgroup_order[group] or {}
    local idx
    for i, s in ipairs(order) do if s == sub then idx = i break end end
    if not idx then return end
    local target = idx + dir
    if target < 1 or target > #order then return end
    order[idx], order[target] = order[target], order[idx]
    save_collections_tree()
end

function move_collections_subgroup2(group, sub, sub2, dir)
    local ct = _ct()
    ct.subgroup2_order = ct.subgroup2_order or {}
    local key = group .. "::" .. sub
    local order = ct.subgroup2_order[key] or {}
    local idx
    for i, s2 in ipairs(order) do if s2 == sub2 then idx = i break end end
    if not idx then return end
    local target = idx + dir
    if target < 1 or target > #order then return end
    order[idx], order[target] = order[target], order[idx]
    save_collections_tree()
end

function get_collections_groups()
    local ct = _ct()
    local seen, list = {}, {}
    for _, it in ipairs(ct.items) do
        local g = it.group or "Uncategorized"
        if not seen[g] then
            seen[g] = true
            list[#list+1] = g
        end
    end
    ct.group_order = ct.group_order or {}
    for _, g in ipairs(ct.group_order) do
        if not seen[g] then
            seen[g] = true
            list[#list+1] = g
        end
    end
    if not seen["Uncategorized"] then
        list[#list+1] = "Uncategorized"
        seen["Uncategorized"] = true
    end
    for _, g in ipairs(list) do _ct_ensure_group_order(g) end
    local order_idx = {}
    for i, g in ipairs(ct.group_order) do order_idx[g] = i end
    table.sort(list, function(a, b)
        return (order_idx[a] or 1e9) < (order_idx[b] or 1e9)
    end)
    return list
end

function get_collections_subgroups(group)
    local ct = _ct()
    local seen, list = {}, {}
    for _, it in ipairs(ct.items) do
        if (it.group or "Uncategorized") == group and it.subgroup and it.subgroup ~= "" then
            if not seen[it.subgroup] then
                seen[it.subgroup] = true
                list[#list+1] = it.subgroup
            end
        end
    end
    ct.subgroup_order = ct.subgroup_order or {}
    local order = ct.subgroup_order[group] or {}
    for _, s in ipairs(order) do
        if not seen[s] then
            seen[s] = true
            list[#list+1] = s
        end
    end
    for _, s in ipairs(list) do _ct_ensure_subgroup_order(group, s) end
    local order_idx = {}
    for i, s in ipairs(ct.subgroup_order[group] or {}) do order_idx[s] = i end
    table.sort(list, function(a, b)
        return (order_idx[a] or 1e9) < (order_idx[b] or 1e9)
    end)
    return list
end

function get_collections_subgroups2(group, sub)
    local ct = _ct()
    local seen, list = {}, {}
    for _, it in ipairs(ct.items) do
        if (it.group or "Uncategorized") == group and it.subgroup == sub and it.subgroup2 and it.subgroup2 ~= "" then
            if not seen[it.subgroup2] then
                seen[it.subgroup2] = true
                list[#list+1] = it.subgroup2
            end
        end
    end
    ct.subgroup2_order = ct.subgroup2_order or {}
    local key = group .. "::" .. sub
    local order = ct.subgroup2_order[key] or {}
    for _, s2 in ipairs(order) do
        if not seen[s2] then
            seen[s2] = true
            list[#list+1] = s2
        end
    end
    for _, s2 in ipairs(list) do _ct_ensure_subgroup2_order(group, sub, s2) end
    local order_idx = {}
    for i, s2 in ipairs(ct.subgroup2_order[key] or {}) do order_idx[s2] = i end
    table.sort(list, function(a, b)
        return (order_idx[a] or 1e9) < (order_idx[b] or 1e9)
    end)
    return list
end

function get_collections_items_in(group, subgroup, subgroup2)
    local ct = _ct()
    local out = {}
    for i, it in ipairs(ct.items) do
        local g = it.group or "Uncategorized"
        local sg = it.subgroup
        local sg2 = it.subgroup2
        if g == group and (sg or "") == (subgroup or "") and (sg2 or "") == (subgroup2 or "") then
            out[#out+1] = { index = i, item = it }
        end
    end
    return out
end

function add_collections_item(path, group, subgroup, subgroup2)
    if type(path) ~= "string" or path == "" then return false end
    local ct = _ct()
    if type(group) ~= "string" or group == "" then group = "Uncategorized" end
    if subgroup == "" then subgroup = nil end
    if subgroup2 == "" or subgroup == nil then subgroup2 = nil end
    for _, it in ipairs(ct.items) do
        if it.path == path
            and (it.group or "Uncategorized") == group
            and (it.subgroup or "") == (subgroup or "")
            and (it.subgroup2 or "") == (subgroup2 or "") then
            return false
        end
    end
    ct.items[#ct.items+1] = {
        name = path:match("([^/\\]+)$") or path,
        path = path,
        group = group,
        subgroup = subgroup,
        subgroup2 = subgroup2,
        created = os.date("%Y-%m-%d %H:%M:%S"),
    }
    _ct_ensure_group_order(group)
    if subgroup then _ct_ensure_subgroup_order(group, subgroup) end
    if subgroup and subgroup2 then _ct_ensure_subgroup2_order(group, subgroup, subgroup2) end
    save_collections_tree()
    return true
end

function remove_collections_item_by_path(path, group, subgroup, subgroup2)
    local ct = _ct()
    for i = #ct.items, 1, -1 do
        local it = ct.items[i]
        if it.path == path
            and (group == nil or (it.group or "Uncategorized") == group)
            and (subgroup == nil or (it.subgroup or "") == (subgroup or ""))
            and (subgroup2 == nil or (it.subgroup2 or "") == (subgroup2 or "")) then
            table.remove(ct.items, i)
        end
    end
    save_collections_tree()
end

function rename_collections_group(old_name, new_name)
    new_name = (new_name or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if new_name == "" then return false, "Empty name" end
    if old_name == new_name then return true end
    local ct = _ct()
    for _, it in ipairs(ct.items) do
        if (it.group or "Uncategorized") == old_name then
            it.group = new_name
        end
    end
    ct.group_meta = ct.group_meta or {}
    if ct.group_meta[old_name] then
        ct.group_meta[new_name] = ct.group_meta[old_name]
        ct.group_meta[old_name] = nil
    end
    ct.group_order = ct.group_order or {}
    for i, g in ipairs(ct.group_order) do
        if g == old_name then ct.group_order[i] = new_name break end
    end
    ct.subgroup_order = ct.subgroup_order or {}
    if ct.subgroup_order[old_name] then
        ct.subgroup_order[new_name] = ct.subgroup_order[old_name]
        ct.subgroup_order[old_name] = nil
    end
    ct.subgroup_meta = ct.subgroup_meta or {}
    local renamed = {}
    for k, v in pairs(ct.subgroup_meta) do
        local g, s = k:match("^(.-)::(.+)$")
        if g == old_name then
            renamed[new_name .. "::" .. s] = v
        else
            renamed[k] = v
        end
    end
    ct.subgroup_meta = renamed

    ct.subgroup2_order = ct.subgroup2_order or {}
    local s2_order_renamed = {}
    for k, v in pairs(ct.subgroup2_order) do
        local g, s = k:match("^(.-)::(.+)$")
        if g == old_name then
            s2_order_renamed[new_name .. "::" .. s] = v
        else
            s2_order_renamed[k] = v
        end
    end
    ct.subgroup2_order = s2_order_renamed

    ct.subgroup2_meta = ct.subgroup2_meta or {}
    local s2_meta_renamed = {}
    for k, v in pairs(ct.subgroup2_meta) do
        local g, s, s2 = k:match("^(.-)::(.-)::(.+)$")
        if g == old_name then
            s2_meta_renamed[new_name .. "::" .. s .. "::" .. s2] = v
        else
            s2_meta_renamed[k] = v
        end
    end
    ct.subgroup2_meta = s2_meta_renamed

    save_collections_tree()
    return true
end

function rename_collections_subgroup(group, old_name, new_name)
    new_name = (new_name or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if new_name == "" then return false, "Empty name" end
    if old_name == new_name then return true end
    local ct = _ct()
    for _, it in ipairs(ct.items) do
        if (it.group or "Uncategorized") == group and it.subgroup == old_name then
            it.subgroup = new_name
        end
    end
    ct.subgroup_meta = ct.subgroup_meta or {}
    local old_key = group .. "::" .. old_name
    local new_key = group .. "::" .. new_name
    if ct.subgroup_meta[old_key] then
        ct.subgroup_meta[new_key] = ct.subgroup_meta[old_key]
        ct.subgroup_meta[old_key] = nil
    end
    ct.subgroup_order = ct.subgroup_order or {}
    local order = ct.subgroup_order[group]
    if order then
        for i, s in ipairs(order) do
            if s == old_name then order[i] = new_name break end
        end
    end
    ct.subgroup2_order = ct.subgroup2_order or {}
    if ct.subgroup2_order[old_key] then
        ct.subgroup2_order[new_key] = ct.subgroup2_order[old_key]
        ct.subgroup2_order[old_key] = nil
    end
    ct.subgroup2_meta = ct.subgroup2_meta or {}
    local prefix = old_key .. "::"
    local s2_renamed = {}
    for k, v in pairs(ct.subgroup2_meta) do
        if k:sub(1, #prefix) == prefix then
            s2_renamed[new_key .. "::" .. k:sub(#prefix + 1)] = v
        else
            s2_renamed[k] = v
        end
    end
    ct.subgroup2_meta = s2_renamed
    save_collections_tree()
    return true
end

function rename_collections_subgroup2(group, sub, old_name, new_name)
    new_name = (new_name or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if new_name == "" then return false, "Empty name" end
    if old_name == new_name then return true end
    local ct = _ct()
    for _, it in ipairs(ct.items) do
        if (it.group or "Uncategorized") == group and it.subgroup == sub and it.subgroup2 == old_name then
            it.subgroup2 = new_name
        end
    end
    ct.subgroup2_meta = ct.subgroup2_meta or {}
    local old_key = group .. "::" .. sub .. "::" .. old_name
    local new_key = group .. "::" .. sub .. "::" .. new_name
    if ct.subgroup2_meta[old_key] then
        ct.subgroup2_meta[new_key] = ct.subgroup2_meta[old_key]
        ct.subgroup2_meta[old_key] = nil
    end
    ct.subgroup2_order = ct.subgroup2_order or {}
    local order = ct.subgroup2_order[group .. "::" .. sub]
    if order then
        for i, s2 in ipairs(order) do
            if s2 == old_name then order[i] = new_name break end
        end
    end
    save_collections_tree()
    return true
end

function delete_collections_group(group, mode)
    local ct = _ct()
    if group == "Uncategorized" and mode ~= "delete_items" then
        for _, it in ipairs(ct.items) do
            if (it.group or "Uncategorized") == "Uncategorized" then
                it.subgroup = nil
                it.subgroup2 = nil
            end
        end
        save_collections_tree()
        return
    end
    if mode == "delete_items" then
        for i = #ct.items, 1, -1 do
            if (ct.items[i].group or "Uncategorized") == group then
                table.remove(ct.items, i)
            end
        end
    else
        for _, it in ipairs(ct.items) do
            if (it.group or "Uncategorized") == group then
                it.group = "Uncategorized"
                it.subgroup = nil
                it.subgroup2 = nil
            end
        end
    end
    ct.group_meta = ct.group_meta or {}
    ct.group_meta[group] = nil
    ct.group_order = ct.group_order or {}
    for i = #ct.group_order, 1, -1 do
        if ct.group_order[i] == group then
            table.remove(ct.group_order, i)
        end
    end
    ct.subgroup_order = ct.subgroup_order or {}
    ct.subgroup_order[group] = nil
    ct.subgroup_meta = ct.subgroup_meta or {}
    local prefix = group .. "::"
    for k in pairs(ct.subgroup_meta) do
        if k:sub(1, #prefix) == prefix then
            ct.subgroup_meta[k] = nil
        end
    end
    ct.subgroup2_order = ct.subgroup2_order or {}
    for k in pairs(ct.subgroup2_order) do
        if k:sub(1, #prefix) == prefix then
            ct.subgroup2_order[k] = nil
        end
    end
    ct.subgroup2_meta = ct.subgroup2_meta or {}
    for k in pairs(ct.subgroup2_meta) do
        if k:sub(1, #prefix) == prefix then
            ct.subgroup2_meta[k] = nil
        end
    end
    save_collections_tree()
end

function delete_collections_subgroup(group, subgroup, mode)
    local ct = _ct()
    if mode == "delete_items" then
        for i = #ct.items, 1, -1 do
            local it = ct.items[i]
            if (it.group or "Uncategorized") == group and it.subgroup == subgroup then
                table.remove(ct.items, i)
            end
        end
    else
        for _, it in ipairs(ct.items) do
            if (it.group or "Uncategorized") == group and it.subgroup == subgroup then
                it.subgroup = nil
                it.subgroup2 = nil
            end
        end
    end
    ct.subgroup_meta = ct.subgroup_meta or {}
    ct.subgroup_meta[group .. "::" .. subgroup] = nil
    ct.subgroup_order = ct.subgroup_order or {}
    local order = ct.subgroup_order[group]
    if order then
        for i = #order, 1, -1 do
            if order[i] == subgroup then table.remove(order, i) end
        end
    end
    ct.subgroup2_order = ct.subgroup2_order or {}
    ct.subgroup2_order[group .. "::" .. subgroup] = nil
    ct.subgroup2_meta = ct.subgroup2_meta or {}
    local prefix2 = group .. "::" .. subgroup .. "::"
    for k in pairs(ct.subgroup2_meta) do
        if k:sub(1, #prefix2) == prefix2 then
            ct.subgroup2_meta[k] = nil
        end
    end
    save_collections_tree()
end

function delete_collections_subgroup2(group, subgroup, subgroup2, mode)
    local ct = _ct()
    if mode == "delete_items" then
        for i = #ct.items, 1, -1 do
            local it = ct.items[i]
            if (it.group or "Uncategorized") == group and it.subgroup == subgroup and it.subgroup2 == subgroup2 then
                table.remove(ct.items, i)
            end
        end
    else
        for _, it in ipairs(ct.items) do
            if (it.group or "Uncategorized") == group and it.subgroup == subgroup and it.subgroup2 == subgroup2 then
                it.subgroup2 = nil
            end
        end
    end
    ct.subgroup2_meta = ct.subgroup2_meta or {}
    ct.subgroup2_meta[group .. "::" .. subgroup .. "::" .. subgroup2] = nil
    ct.subgroup2_order = ct.subgroup2_order or {}
    local order = ct.subgroup2_order[group .. "::" .. subgroup]
    if order then
        for i = #order, 1, -1 do
            if order[i] == subgroup2 then table.remove(order, i) end
        end
    end
    save_collections_tree()
end

function apply_collections_selection(group, subgroup, subgroup2)
    file_location.collections_selected_group = group
    file_location.collections_selected_subgroup = subgroup
    file_location.collections_selected_subgroup2 = subgroup2
    local entries = get_collections_items_in(group, subgroup, subgroup2)
    file_location.current_files = {}
    search_filter.cached_flat_files = {}
    for _, e in ipairs(entries) do
        local it = e.item
        local file_entry = {
            name = it.name or (it.path:match("([^/\\]+)$") or it.path),
            full_path = it.path,
            is_dir = false,
            _collection_group = group,
            _collection_subgroup = subgroup,
            _collection_subgroup2 = subgroup2,
        }
        table.insert(file_location.current_files, file_entry)
        table.insert(search_filter.cached_flat_files, file_entry)
    end
    if subgroup2 then
        file_location.current_location = "Collection: " .. group .. " / " .. subgroup .. " / " .. subgroup2
    elseif subgroup then
        file_location.current_location = "Collection: " .. group .. " / " .. subgroup
    else
        file_location.current_location = "Collection: " .. group
    end
    search_filter.cached_location = file_location.current_location
    search_filter.filtered_files = search_filter.cached_flat_files
    file_location.flat_view = true
    clear_file_selection()
    clear_sort_cache()
end

function render_add_to_collection_menu(file_path, file_paths)
    if not file_path or file_path == "" then return end
    local function do_add(group, subgroup, subgroup2)
        if file_paths and #file_paths > 1 then
            for _, p in ipairs(file_paths) do
                add_collections_item(p, group, subgroup, subgroup2)
            end
        else
            add_collections_item(file_path, group, subgroup, subgroup2)
        end
        if ui.current_view_mode == "collections"
            and file_location.collections_selected_group == group
            and (file_location.collections_selected_subgroup or "") == (subgroup or "")
            and (file_location.collections_selected_subgroup2 or "") == (subgroup2 or "") then
            apply_collections_selection(group, subgroup, subgroup2)
        end
    end
    local groups = get_collections_groups()
    for _, group in ipairs(groups) do
        local subgroups = get_collections_subgroups(group)
        if #subgroups > 0 then
            if r.ImGui_BeginMenu(ctx, group .. " >>") then
                if r.ImGui_MenuItem(ctx, "(no subgroup)") then
                    do_add(group, nil, nil)
                end
                r.ImGui_Separator(ctx)
                for _, sub in ipairs(subgroups) do
                    local subgroups2 = get_collections_subgroups2(group, sub)
                    if #subgroups2 > 0 then
                        if r.ImGui_BeginMenu(ctx, sub .. " >>") then
                            if r.ImGui_MenuItem(ctx, "(no sub-subgroup)") then
                                do_add(group, sub, nil)
                            end
                            r.ImGui_Separator(ctx)
                            for _, sub2 in ipairs(subgroups2) do
                                if r.ImGui_MenuItem(ctx, sub2) then
                                    do_add(group, sub, sub2)
                                end
                            end
                            r.ImGui_Separator(ctx)
                            if r.ImGui_MenuItem(ctx, "+ New sub-subgroup...") then
                                local rv, nn = r.GetUserInputs("New sub-subgroup", 1, "Sub-subgroup name:,extrawidth=200", "")
                                if rv then
                                    local t = (nn or ""):gsub("^%s+", ""):gsub("%s+$", "")
                                    if t ~= "" then do_add(group, sub, t) end
                                end
                            end
                            r.ImGui_EndMenu(ctx)
                        end
                    else
                        if r.ImGui_MenuItem(ctx, sub) then
                            do_add(group, sub, nil)
                        end
                    end
                end
                r.ImGui_Separator(ctx)
                if r.ImGui_MenuItem(ctx, "+ New subgroup...") then
                    local rv, nn = r.GetUserInputs("New subgroup", 1, "Subgroup name:,extrawidth=200", "")
                    if rv then
                        local t = (nn or ""):gsub("^%s+", ""):gsub("%s+$", "")
                        if t ~= "" then do_add(group, t, nil) end
                    end
                end
                r.ImGui_EndMenu(ctx)
            end
        else
            if r.ImGui_MenuItem(ctx, group) then
                do_add(group, nil, nil)
            end
        end
    end
    r.ImGui_Separator(ctx)
    if r.ImGui_MenuItem(ctx, "+ New group...") then
        local rv, csv = r.GetUserInputs("New group", 2, "Group name:,Subgroup (optional):,extrawidth=200", ",")
        if rv then
            local fields = {}
            for f in (csv .. ","):gmatch("(.-),") do fields[#fields+1] = f end
            local g = (fields[1] or ""):gsub("^%s+", ""):gsub("%s+$", "")
            local s = (fields[2] or ""):gsub("^%s+", ""):gsub("%s+$", "")
            if s == "" then s = nil end
            if g ~= "" and g ~= "Uncategorized" then
                do_add(g, s, nil)
            end
        end
    end
end

function render_remove_from_collection_menu(file_path, file_paths)
    if not (ui.current_view_mode == "collections" and file_location.collections_selected_group) then
        return
    end
    local g = file_location.collections_selected_group
    local s = file_location.collections_selected_subgroup
    local s2 = file_location.collections_selected_subgroup2
    local count = (file_paths and #file_paths > 1) and #file_paths or 1
    local label = (count > 1) and string.format("Remove %d files from collection", count) or "Remove from collection"
    if r.ImGui_MenuItem(ctx, label) then
        if file_paths and #file_paths > 1 then
            for _, p in ipairs(file_paths) do
                remove_collections_item_by_path(p, g, s, s2)
            end
        else
            remove_collections_item_by_path(file_path, g, s, s2)
        end
        apply_collections_selection(g, s, s2)
    end
    r.ImGui_Separator(ctx)
end

function search_name_exists(name, except_index)
    for i, item in ipairs(saved_searches.items) do
        if i ~= except_index and item.name == name then
            return true
        end
    end
    return false
end

function snapshot_current_search(name, group, subgroup, subgroup2)
    local effective_mode = ui.current_view_mode
    if effective_mode == "searches" then
        effective_mode = saved_searches.previous_view_mode or "folders"
    end
    if type(group) ~= "string" or group == "" then group = "Uncategorized" end
    if subgroup == "" then subgroup = nil end
    if subgroup2 == "" or subgroup == nil then subgroup2 = nil end
    local entry = {
        name = name,
        created = os.date("%Y-%m-%d %H:%M:%S"),
        group = group,
        subgroup = subgroup,
        subgroup2 = subgroup2,
        search_term = search_filter.search_term or "",
        filters = {
            audio = ui_settings.filter_audio,
            midi  = ui_settings.filter_midi,
            video = ui_settings.filter_video,
            image = ui_settings.filter_image
        },
        view_mode = effective_mode,
        location = nil,
        location_index = nil,
        collection = nil,
        auto_category = nil,
        flat_view = file_location.flat_view
    }
    if effective_mode == "folders" then
        if ui.current_view_mode == "folders" then
            entry.location = file_location.current_location
            entry.location_index = file_location.selected_location_index
        else
            entry.location = file_location.last_folder_location
            entry.location_index = file_location.last_folder_index
            entry.flat_view = file_location.saved_folder_flat_view
        end
    elseif effective_mode == "collections" then
        entry.collection_group = file_location.collections_selected_group
        entry.collection_subgroup = file_location.collections_selected_subgroup
        entry.collection_subgroup2 = file_location.collections_selected_subgroup2
    elseif effective_mode == "auto" then
        entry.location = ui.auto_source_location
        entry.location_index = ui.auto_source_index
        entry.auto_category = ui.auto_selected_category
    end
    return entry
end

function add_saved_search(name, group, subgroup, subgroup2)
    name = (name or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if name == "" then return false, "Empty name" end
    if search_name_exists(name) then return false, "Name already exists" end
    table.insert(saved_searches.items, snapshot_current_search(name, group, subgroup, subgroup2))
    save_saved_searches()
    return true
end

function delete_saved_search(index)
    if not saved_searches.items[index] then return end
    table.remove(saved_searches.items, index)
    save_saved_searches()
end

function rename_saved_search(index, new_name)
    new_name = (new_name or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if new_name == "" then return false, "Empty name" end
    if not saved_searches.items[index] then return false, "Not found" end
    if search_name_exists(new_name, index) then return false, "Name already exists" end
    saved_searches.items[index].name = new_name
    save_saved_searches()
    return true
end

function recompute_search_filtered()
    search_filter.filtered_files = {}
    if not file_location.flat_view then
        return
    end
    if search_filter.search_term == "" then
        search_filter.filtered_files = search_filter.cached_flat_files
        return
    end
    local search_lower = string.lower(search_filter.search_term)
    if ui.current_view_mode == "collections" then
        for _, file in ipairs(search_filter.cached_flat_files) do
            local name_lower = file.name_lower or string.lower(file.name)
            if string.find(name_lower, search_lower, 1, true) then
                table.insert(search_filter.filtered_files, file)
            end
        end
    else
        for _, file in ipairs(search_filter.cached_flat_files) do
            local name_lower = file.name_lower or string.lower(file.name)
            local parent_lower = string.lower(file.parent_folder or "")
            if string.find(name_lower, search_lower, 1, true) or string.find(parent_lower, search_lower, 1, true) then
                table.insert(search_filter.filtered_files, file)
            end
        end
    end
end

function find_location_index(path)
    if not path or path == "" then return nil end
    for i, loc in ipairs(file_location.locations) do
        if loc == path then return i end
    end
    return nil
end

load_options()
load_search_history()
load_saved_searches()
load_collections_tree()

update_fonts()
playback.pending_sync_refresh = true

local function linear_to_db(linear)
    return 20 * math.log(linear, 10)
end
local function db_to_linear(db)
    return 10 ^ (db / 20)
end

function is_audio_media_file(file_path)
    if not file_path or file_path == "" then return false end
    local ext = (file_path:match("%.([^%.]+)$") or ""):lower()
    return file_types[ext] == "REAPER_MEDIAFOLDER" and ext ~= "mid" and ext ~= "midi"
end

function collect_lufs_audio_files_in_folder(folder_path)
    local results = {}
    if not folder_path or folder_path == "" then return results end
    local dir_stack = { folder_path }
    local scanned_dirs = 0
    while #dir_stack > 0 and scanned_dirs < 10000 do
        local current_dir = table.remove(dir_stack)
        scanned_dirs = scanned_dirs + 1
        local file_index = 0
        while true do
            local filename = r.EnumerateFiles(current_dir, file_index)
            if not filename then break end
            local full_path = current_dir:sub(-1) == sep and (current_dir .. filename) or (current_dir .. sep .. filename)
            if is_audio_media_file(full_path) then
                table.insert(results, full_path)
            end
            file_index = file_index + 1
        end
        local dir_index = 0
        while true do
            local subdir = r.EnumerateSubdirectories(current_dir, dir_index)
            if not subdir then break end
            if not subdir:match("^%.") and not subdir:match("^__") then
                local sub_path = current_dir:sub(-1) == sep and (current_dir .. subdir) or (current_dir .. sep .. subdir)
                table.insert(dir_stack, sub_path)
            end
            dir_index = dir_index + 1
        end
    end
    return results
end

function get_lufs_file_stat(file_path)
    if r.JS_File_Stat then
        local ok, size, mtime = r.JS_File_Stat(file_path)
        if ok then
            return tonumber(size) or 0, tonumber(mtime) or 0
        end
    end
    local file = io.open(file_path, "rb")
    if file then
        local size = file:seek("end")
        file:close()
        return tonumber(size) or 0, 0
    end
    return 0, 0
end

function load_lufs_cache()
    lufs_cache = {}
    local file = io.open(lufs_cache_file, "r")
    if not file then return end
    local content = file:read("*all")
    file:close()
    local ok, data = pcall(json.decode, content)
    if ok and type(data) == "table" then
        lufs_cache = data.entries or data
    end
end

function save_lufs_cache()
    local file = io.open(lufs_cache_file, "w")
    if not file then return false end
    file:write(json.encode({ version = 1, entries = lufs_cache }))
    file:close()
    return true
end

function get_cached_lufs(file_path)
    local entry = lufs_cache[file_path]
    if not entry or not entry.integrated_lufs then return nil end
    local size, mtime = get_lufs_file_stat(file_path)
    if entry.size_bytes and size > 0 and tonumber(entry.size_bytes) ~= size then return nil end
    if entry.mtime and mtime > 0 and math.abs((tonumber(entry.mtime) or 0) - mtime) > 1 then return nil end
    return entry
end

function format_lufs_value(file_path)
    local entry = get_cached_lufs(file_path)
    if entry and entry.integrated_lufs then
        return string.format("%.1f", entry.integrated_lufs)
    end
    return "--"
end

function get_lufs_sort_value(file_path)
    local entry = get_cached_lufs(file_path)
    if entry and entry.integrated_lufs then
        return entry.integrated_lufs
    end
    return -math.huge
end

function calculate_lufs_gain(entry)
    if not entry or not entry.integrated_lufs then return 1.0, 0.0 end
    local gain_db = (playback.lufs_normalize_target or -18.0) - entry.integrated_lufs
    gain_db = math.max(-24.0, math.min(24.0, gain_db))
    return db_to_linear(gain_db), gain_db
end

-- Normalize preview. The gain is worked out once per file and multiplied onto
-- the volume knob, so the knob keeps meaning "how loud I want to hear things"
-- and normalize only takes the differences between files away. Peak reads the
-- waveform envelope the browser caches anyway: no analysis, no project change.
-- LUFS uses a stored LUFS reading and falls back to peak for a file that was
-- never analysed, because analysing means putting a temporary track into the
-- project, and clicking a file should never do that. Requested on the forum.
tkmb_norm = { path = nil, gain = 1.0, pending = false, label = "", started = 0 }

function tkmb_norm.peak_of(path)
    local data = tkmb_peaks.data[path]
    if not data then
        tkmb_peaks.load(path, not tkmb_peaks.job)
        data = tkmb_peaks.data[path]
    end
    if not data then return nil end
    local peak = 0
    for index = 1, data.count do
        local low, high = -(data.mins[index] or 0), data.maxs[index] or 0
        if low > peak then peak = low end
        if high > peak then peak = high end
    end
    return peak
end

-- Linear gain plus a label for the tooltip, or nil while the peaks are still
-- being built.
function tkmb_norm.resolve(path)
    if not playback.preview_normalize then return 1.0, "off" end
    if not path or path == "" or not is_audio_media_file(path) then return 1.0, "" end
    if playback.preview_normalize_mode == "lufs" then
        local entry = get_cached_lufs(path)
        if entry then
            local gain, gain_db = calculate_lufs_gain(entry)
            return gain, string.format("%+.1f dB (LUFS)", gain_db)
        end
    end
    local peak = tkmb_norm.peak_of(path)
    if not peak then return nil end
    if peak < 0.00001 then return 1.0, "silent file" end
    local gain_db = (playback.preview_peak_target or -3.0) - 20 * math.log(peak, 10)
    gain_db = math.max(-24.0, math.min(24.0, gain_db))
    local suffix = playback.preview_normalize_mode == "lufs" and " (peak, no LUFS stored)" or " (peak)"
    return db_to_linear(gain_db), string.format("%+.1f dB", gain_db) .. suffix
end

function tkmb_norm.volume(path)
    path = path or playback.current_playing_file
    if tkmb_norm.path ~= path then
        tkmb_norm.path = path
        tkmb_norm.started = r.time_precise()
        local gain, label = tkmb_norm.resolve(path)
        tkmb_norm.pending = (gain == nil)
        tkmb_norm.gain = gain or 1.0
        tkmb_norm.label = label or "measuring..."
    end
    return (playback.preview_volume or 1.0) * tkmb_norm.gain
end

-- Settings changed: forget the stored gain and push the new one out.
function tkmb_norm.refresh()
    tkmb_norm.path = nil
    tkmb_norm.apply()
end

function tkmb_norm.apply()
    if playback.playing_preview and not playback.is_paused
        and not playback.is_midi_playback and not playback.is_video_playback then
        r.CF_Preview_SetValue(playback.playing_preview, "D_VOLUME", tkmb_norm.volume())
    end
end

-- Once per frame: a file whose peaks were still being built gets its gain as
-- soon as they exist, and a LUFS reading that just arrived is picked up.
function tkmb_norm.tick()
    if not playback.preview_normalize then return end
    if tkmb_norm.pending then
        local gain, label = tkmb_norm.resolve(tkmb_norm.path)
        if gain then
            tkmb_norm.pending = false
            tkmb_norm.gain, tkmb_norm.label = gain, label
            tkmb_norm.apply()
        elseif r.time_precise() - tkmb_norm.started > 8 then
            tkmb_norm.pending = false
            tkmb_norm.label = "no peaks, played as is"
        end
    end
end

function store_lufs_result(file_path, integrated_lufs)
    local size, mtime = get_lufs_file_stat(file_path)
    lufs_cache[file_path] = {
        integrated_lufs = integrated_lufs,
        method = "SWS NF integrated",
        analyzed_at = os.time(),
        size_bytes = size,
        mtime = mtime
    }
    save_lufs_cache()
    if tkmb_norm and tkmb_norm.path == file_path then tkmb_norm.refresh() end
end

function analyze_lufs_for_file(file_path)
    if not r.NF_AnalyzeTakeLoudness_IntegratedOnly then
        return false, "SWS/NF loudness API not available"
    end
    if not is_audio_media_file(file_path) then
        return false, "LUFS analysis is only available for audio files"
    end
    local source = r.PCM_Source_CreateFromFile(file_path)
    if not source then
        return false, "Could not open source"
    end
    local source_length = r.GetMediaSourceLength(source)
    if not source_length or source_length <= 0 then
        r.PCM_Source_Destroy(source)
        return false, "Could not read source length"
    end

    local temp_track = nil
    local temp_item = nil
    local source_attached = false
    local retval = false
    local integrated_lufs = nil

    r.PreventUIRefresh(1)
    local track_index = r.CountTracks(0)
    r.InsertTrackAtIndex(track_index, false)
    temp_track = r.GetTrack(0, track_index)
    if temp_track then
        temp_item = r.AddMediaItemToTrack(temp_track)
        if temp_item then
            local take = r.AddTakeToMediaItem(temp_item)
            if take then
                r.SetMediaItemTake_Source(take, source)
                source_attached = true
                r.SetMediaItemPosition(temp_item, 0, false)
                r.SetMediaItemLength(temp_item, source_length, false)
                r.UpdateItemInProject(temp_item)
                retval, integrated_lufs = r.NF_AnalyzeTakeLoudness_IntegratedOnly(take)
            end
        end
    end
    if temp_item and temp_track then
        r.DeleteTrackMediaItem(temp_track, temp_item)
    end
    if temp_track then
        r.DeleteTrack(temp_track)
    end
    if source and not source_attached then
        r.PCM_Source_Destroy(source)
    end
    r.PreventUIRefresh(-1)
    r.UpdateArrange()

    if retval and integrated_lufs then
        store_lufs_result(file_path, integrated_lufs)
        return true, integrated_lufs
    end
    return false, "LUFS analysis failed"
end

function queue_lufs_analysis(files)
    local existing = {}
    for _, queued_file in ipairs(lufs_analysis.queue) do
        existing[queued_file] = true
    end
    local queued = 0
    for _, file_path in ipairs(files or {}) do
        if is_audio_media_file(file_path) and not existing[file_path] then
            table.insert(lufs_analysis.queue, file_path)
            existing[file_path] = true
            queued = queued + 1
        end
    end
    if queued > 0 then
        lufs_analysis.status = string.format("%d LUFS analysis item(s) queued", queued)
        lufs_analysis.last_error = ""
    else
        lufs_analysis.last_error = "No audio files to analyze"
    end
    return queued
end

function process_lufs_analysis_queue()
    if lufs_analysis.active or #lufs_analysis.queue == 0 then return end
    local file_path = table.remove(lufs_analysis.queue, 1)
    lufs_analysis.active = true
    lufs_analysis.status = "LUFS analysis: " .. (file_path:match("([^/\\]+)$") or file_path)
    local ok, result = analyze_lufs_for_file(file_path)
    if ok then
        lufs_analysis.status = string.format("LUFS saved: %.1f", result)
        lufs_analysis.last_error = ""
    else
        lufs_analysis.last_error = tostring(result or "LUFS analysis failed")
        lufs_analysis.status = lufs_analysis.last_error
    end
    lufs_analysis.active = false
end

load_lufs_cache()

-- Category overrides. The automatic category comes from the file name, and when
-- that guesses wrong it can now be corrected by hand, for one file or for a
-- whole selection at once. Overrides are kept by path in CACHE and win over the
-- guess everywhere the category is read: the column, sorting and the Auto view.
-- That works by catching the writes into category_cache and the counting pass
-- of the categorizer, so none of the places that classify had to change.
tkmb_catfix = {
    map = {},
    file = cache_dir .. "category_overrides.json",
    classify_files = categorizer.classify_files,
}

function tkmb_catfix.load()
    local handle = io.open(tkmb_catfix.file, "r")
    if not handle then return end
    local content = handle:read("*all")
    handle:close()
    local ok, data = pcall(json.decode, content)
    if ok and type(data) == "table" and type(data.overrides) == "table" then
        tkmb_catfix.map = data.overrides
    end
end

function tkmb_catfix.save()
    local handle = io.open(tkmb_catfix.file, "w")
    if not handle then return end
    handle:write(json.encode({ version = 1, overrides = tkmb_catfix.map }))
    handle:close()
end

function tkmb_catfix.guess(path)
    local name = path:match("([^/\\]+)$") or path
    local folder = path:match("(.+)[/\\]") or ""
    return (categorizer.classify(name, folder))
end

-- cat nil puts the files back on the automatic guess.
function tkmb_catfix.set(paths, cat)
    local counts = (ui.current_view_mode == "auto") and cached_cat_counts or nil
    for _, path in ipairs(paths) do
        local old = rawget(category_cache, path) or tkmb_catfix.guess(path)
        tkmb_catfix.map[path] = cat
        local new = cat or tkmb_catfix.guess(path)
        rawset(category_cache, path, new)
        if counts and old ~= new then
            counts[old] = math.max(0, (counts[old] or 0) - 1)
            counts[new] = (counts[new] or 0) + 1
        end
    end
    cached_cat_filter = {}
    cached_cat_filter_key = ""
    if clear_sort_cache then clear_sort_cache() end
    tkmb_catfix.save()
end

function tkmb_catfix.menu(paths)
    if not paths or #paths == 0 then return end
    local current = rawget(category_cache, paths[1]) or tkmb_catfix.guess(paths[1])
    local overridden = false
    for _, path in ipairs(paths) do
        if tkmb_catfix.map[path] then overridden = true break end
    end
    local title = #paths > 1 and string.format("Set Category (%d files)", #paths) or "Set Category"
    if r.ImGui_BeginMenu(ctx, title) then
        local order = categorizer.get_category_order()
        local list = {}
        for _, cat in ipairs(order) do list[#list + 1] = cat end
        list[#list + 1] = "other"
        for _, cat in ipairs(list) do
            if r.ImGui_MenuItem(ctx, cat, nil, #paths == 1 and cat == current) then
                tkmb_catfix.set(paths, cat)
            end
        end
        r.ImGui_Separator(ctx)
        if r.ImGui_MenuItem(ctx, "Automatic (from file name)", nil, false, overridden) then
            tkmb_catfix.set(paths, nil)
        end
        r.ImGui_EndMenu(ctx)
    end
end

categorizer.classify_files = function(file_list)
    local results, counts = tkmb_catfix.classify_files(file_list)
    for path, cat in pairs(results) do
        local fixed = tkmb_catfix.map[path]
        if fixed and fixed ~= cat then
            results[path] = fixed
            counts[cat] = math.max(0, (counts[cat] or 0) - 1)
            counts[fixed] = (counts[fixed] or 0) + 1
        end
    end
    return results, counts
end

-- category_cache is replaced by a fresh table in several places; every one of
-- them goes through here so the replacement keeps catching writes.
tkmb_catfix.meta = {
    __newindex = function(t, path, cat)
        rawset(t, path, tkmb_catfix.map[path] or cat)
    end
}
function tkmb_catfix.fresh()
    return setmetatable({}, tkmb_catfix.meta)
end
setmetatable(category_cache, tkmb_catfix.meta)

tkmb_catfix.load()

local function read_source_peaks(source, peakrate, start_time, channels, count, retry_empty)
    if retry_empty == nil then retry_empty = true end
    local buffer = r.new_array(count * channels * 2)
    local function get_peaks()
        buffer.clear()
        local ok = r.PCM_Source_GetPeaks(source, peakrate, start_time, channels, count, 0, buffer)
        local has_signal = false
        if ok then
            for i = 1, count * channels * 2 do
                if math.abs(buffer[i] or 0) > 0 then
                    has_signal = true
                    break
                end
            end
        end
        return ok, has_signal
    end

    local ok, has_signal = get_peaks()
    if not ok or (retry_empty and not has_signal) then
        r.PCM_Source_BuildPeaks(source, 0)
        ok, has_signal = get_peaks()
    end
    return ok, buffer, has_signal
end
local function get_leading_silence_offset(file_path)
    if not playback.skip_first_silence or not file_path or file_path == "" then return 0 end
    local threshold_db = playback.skip_first_silence_threshold_db or -60
    if threshold_db < -80 then threshold_db = -80 elseif threshold_db > -12 then threshold_db = -12 end
    local max_scan = playback.skip_first_silence_max_scan_seconds or 10.0
    if max_scan < 1.0 then max_scan = 1.0 elseif max_scan > 10.0 then max_scan = 10.0 end
    local cache_key = file_path .. "|" .. tostring(threshold_db) .. "|" .. tostring(max_scan)
    local cached = waveform.leading_silence_cache[cache_key]
    if cached ~= nil then return cached end

    local source = r.PCM_Source_CreateFromFile(file_path)
    if not source then return 0 end

    local source_length = r.GetMediaSourceLength(source)
    if not source_length or source_length <= 0 then
        r.PCM_Source_Destroy(source)
        waveform.leading_silence_cache[cache_key] = 0
        return 0
    end

    local scan_duration = math.min(source_length, max_scan)
    local peakrate = 1000
    local total_peaks = math.floor(scan_duration * peakrate)
    if total_peaks < 1 then total_peaks = 1 end
    local channels = r.GetMediaSourceNumChannels(source) or 1
    if channels < 1 then channels = 1 end

    local ok, buffer = read_source_peaks(source, peakrate, 0, channels, total_peaks)
    r.PCM_Source_Destroy(source)
    if not ok then
        waveform.leading_silence_cache[cache_key] = 0
        return 0
    end

    local threshold = db_to_linear(threshold_db)
    local offset = 0
    for i = 1, total_peaks do
        local peak = 0
        for ch = 1, channels do
            local index = ((i - 1) * channels) + ch
            local max_peak = buffer[index] or 0
            local min_peak = buffer[(total_peaks * channels) + index] or 0
            peak = math.max(peak, math.abs(max_peak), math.abs(min_peak))
        end
        if peak >= threshold then
            offset = math.max(0, ((i - 1) / peakrate) - 0.003)
            break
        end
    end

    if offset < 0.005 or offset >= source_length - 0.01 then
        offset = 0
    end

    waveform.leading_silence_cache[cache_key] = offset
    return offset
end

function tkmb_auto_trim_is_audio(file_path)
    local ext = file_path and file_path:match("%.([^%.]+)$")
    if not ext then return false end
    ext = ext:lower()
    return ext == "wav" or ext == "mp3" or ext == "aif" or ext == "aiff" or ext == "flac" or ext == "ogg" or ext == "wma" or ext == "m4a" or ext == "aac"
end

function tkmb_clear_auto_trim_selection(file_path)
    if waveform.selection_auto == true and (not file_path or waveform.monitor_file_path == file_path) then
        waveform.selection_active = false
        waveform.selection_auto = false
        waveform.is_dragging = false
        waveform.selection_start = 0
        waveform.selection_end = 0
        waveform.monitor_sel_start = 0
        waveform.monitor_sel_end = 0
        waveform.normalized_sel_start = 0
        waveform.normalized_sel_end = 0
        waveform.monitor_file_path = ""
    end
end

function tkmb_detect_silence_trim(file_path)
    if not file_path or file_path == "" or not tkmb_auto_trim_is_audio(file_path) then return nil end
    local threshold_db = math.max(-96, math.min(-12, tonumber(playback.auto_trim_silence_threshold_db) or -48))
    local padding_ms = math.max(0, math.min(250, tonumber(playback.auto_trim_silence_padding_ms) or 8))
    local cache_key = table.concat({ file_path, tostring(threshold_db), tostring(padding_ms) }, "|")
    if waveform.silence_trim_cache[cache_key] ~= nil then return waveform.silence_trim_cache[cache_key] end
    local source = r.PCM_Source_CreateFromFile(file_path)
    if not source then return nil end
    local length = r.GetMediaSourceLength(source) or 0
    if length <= 0 then
        r.PCM_Source_Destroy(source)
        return nil
    end
    local channels = r.GetMediaSourceNumChannels(source) or 1
    if channels < 1 then channels = 1 end
    local samples = math.max(256, math.min(32768, math.floor(length * 1000)))
    local peakrate = samples / length
    local ok, buffer, has_signal = read_source_peaks(source, peakrate, 0, channels, samples, true)
    r.PCM_Source_Destroy(source)
    if not ok or not has_signal then
        if buffer and buffer.clear then buffer.clear() end
        return nil
    end
    local threshold = db_to_linear(threshold_db)
    local first_index, last_index = nil, nil
    for i = 1, samples do
        local peak = 0
        for ch = 1, channels do
            local index = ((i - 1) * channels) + ch
            peak = math.max(peak, math.abs(buffer[index] or 0), math.abs(buffer[(samples * channels) + index] or 0))
        end
        if peak >= threshold then
            first_index = first_index or i
            last_index = i
        end
    end
    if buffer and buffer.clear then buffer.clear() end
    if not first_index or not last_index then return nil end
    local padding = padding_ms / 1000
    local start_time = math.max(0, ((first_index - 1) / samples) * length - padding)
    local end_time = math.min(length, (last_index / samples) * length + padding)
    if end_time - start_time < 0.01 then return nil end
    local result = { start_time = start_time, end_time = end_time, length = length }
    if start_time <= 0.002 and length - end_time <= 0.002 then result.full = true end
    waveform.silence_trim_cache[cache_key] = result
    return result
end

function tkmb_apply_auto_trim_selection(file_path, force)
    if playback.auto_trim_silence ~= true or not tkmb_auto_trim_is_audio(file_path) then return false end
    if waveform.selection_active and waveform.selection_auto ~= true and waveform.monitor_file_path == file_path and not force then return false end
    local result = tkmb_detect_silence_trim(file_path)
    if not result or result.full then
        tkmb_clear_auto_trim_selection(file_path)
        return false
    end
    waveform.selection_start = math.max(0, math.min(1, result.start_time / result.length))
    waveform.selection_end = math.max(0, math.min(1, result.end_time / result.length))
    waveform.normalized_sel_start = waveform.selection_start
    waveform.normalized_sel_end = waveform.selection_end
    waveform.monitor_sel_start = result.start_time
    waveform.monitor_sel_end = result.end_time
    waveform.monitor_file_path = file_path
    waveform.selection_active = true
    waveform.selection_auto = true
    waveform.is_dragging = false
    if playback.effective_playrate and playback.effective_playrate > 0 then update_monitor_positions() end
    return true
end
local function generate_peak_file(file_path)
    local source = r.PCM_Source_CreateFromFile(file_path)
    if source then
        r.PCM_Source_BuildPeaks(source, 0)
        r.PCM_Source_Destroy(source)
    end
end

local function calculate_spectral_data(file_path, num_slices, num_freq_bands)
    local spectral_data = {}
    
    local source = r.PCM_Source_CreateFromFile(file_path)
    if not source then
        return spectral_data
    end
    
    local length = r.GetMediaSourceLength(source)
    
    if not length or length <= 0 then
        r.PCM_Source_Destroy(source)
        return spectral_data
    end
    
    local samplerate = r.GetMediaSourceSampleRate(source) or 44100
    if not samplerate or samplerate <= 0 then
        samplerate = 44100
    end
    local fft_size = 1024
    local channels = r.GetMediaSourceNumChannels(source) or 1
    if channels < 1 then channels = 1 end
    
    local split1 = 0.16
    local split2 = 0.32
    local split3 = 0.50
    local split4 = 0.70
    local split5 = 0.85
    
    for slice = 0, num_slices - 1 do
        local start_time = (slice / num_slices) * length
        local ok, peakbuffer = read_source_peaks(source, samplerate, start_time, channels, fft_size, false)
        local samplebuffer = r.new_array(fft_size * 2)
        samplebuffer.clear()
        
        if ok then
            for i = 1, fft_size do
                local sample = 0
                local sample_abs = 0
                for ch = 1, channels do
                    local index = ((i - 1) * channels) + ch
                    local max_val = peakbuffer[index] or 0
                    local min_val = peakbuffer[(fft_size * channels) + index] or 0
                    local candidate = math.abs(max_val) >= math.abs(min_val) and max_val or min_val
                    local candidate_abs = math.abs(candidate)
                    if candidate_abs > sample_abs then
                        sample = candidate
                        sample_abs = candidate_abs
                    end
                end
                samplebuffer[i] = sample
            end
            samplebuffer.fft_real(fft_size, true)
                
            local bands = {0, 0, 0, 0, 0, 0}
            local band_counts = {0, 0, 0, 0, 0, 0}
            
            for bin = 1, fft_size / 2 - 1 do
                local Re = samplebuffer[bin * 2] or 0
                local Im = samplebuffer[bin * 2 + 1] or 0
                local magnitude = math.sqrt(Re * Re + Im * Im)
                
                local ratio = bin / (fft_size / 2)
                local band_idx
                if ratio < split1 then
                    band_idx = 1
                elseif ratio < split2 then
                    band_idx = 2
                elseif ratio < split3 then
                    band_idx = 3
                elseif ratio < split4 then
                    band_idx = 4
                elseif ratio < split5 then
                    band_idx = 5
                else
                    band_idx = 6
                end
                
                bands[band_idx] = bands[band_idx] + magnitude
                band_counts[band_idx] = band_counts[band_idx] + 1
            end
            
            for b = 1, 6 do
                if band_counts[b] > 0 then
                    bands[b] = bands[b] / band_counts[b]
                end
            end
            
            bands[1] = bands[1] * 0.15
            bands[2] = bands[2] * 0.20
            bands[3] = bands[3] * 0.35
            bands[4] = bands[4] * 0.70
            bands[5] = bands[5] * 1.30
            bands[6] = bands[6] * 2.20
            
            local total = 0
            for b = 1, 6 do
                total = total + bands[b]
            end
            if total > 0 then
                for b = 1, 6 do
                    bands[b] = bands[b] / total
                end
            end
            
            for b = 1, 6 do
                bands[b] = bands[b] * bands[b]
            end
            
            total = 0
            for b = 1, 6 do
                total = total + bands[b]
            end
            if total > 0 then
                for b = 1, 6 do
                    bands[b] = bands[b] / total
                end
            end
            
            local weighted_sum = 0
            for b = 1, 6 do
                weighted_sum = weighted_sum + (bands[b] * (b - 1))
            end
            
            local spectral_value = weighted_sum / 5.0
            spectral_value = spectral_value ^ 0.7
            table.insert(spectral_data, spectral_value)
        else
            table.insert(spectral_data, 0.5) 
        end
        
        peakbuffer.clear()
        samplebuffer.clear()
    end
    
    r.PCM_Source_Destroy(source)
    
    return spectral_data
end 

function tkmb_spectral_cancel_job()
    local job = waveform.spectral_job
    if job then
        if job.source then r.PCM_Source_Destroy(job.source) end
        if job.peakbuffer and job.peakbuffer.clear then job.peakbuffer.clear() end
        if job.samplebuffer and job.samplebuffer.clear then job.samplebuffer.clear() end
        if job.bulk and job.bulk.clear then job.bulk.clear() end
    end
    waveform.spectral_job = nil
end

function tkmb_spectral_begin(file_path, num_slices)
    tkmb_spectral_cancel_job()
    if not file_path or file_path == "" or not num_slices or num_slices < 1 then return false end

    tkmb_spectral_store_load()
    local file_size = tkmb_spectral_file_size(file_path)
    local entry = waveform.spectral_store[file_path]
    if entry then
        if #entry.data == num_slices and file_size and file_size == entry.size then
            entry.used = os.time()
            waveform.spectral_store_dirty = true
            waveform.spectral_cache = tkmb_spectral_decode(entry.data)
            waveform.spectral_cache_file = file_path
            return true
        end
        waveform.spectral_store[file_path] = nil
        waveform.spectral_store_dirty = true
    end

    local source = r.PCM_Source_CreateFromFile(file_path)
    if not source then return false end
    local length = r.GetMediaSourceLength(source)
    if not length or length <= 0 then
        r.PCM_Source_Destroy(source)
        return false
    end
    local samplerate = r.GetMediaSourceSampleRate(source)
    if not samplerate or samplerate <= 0 then samplerate = 44100 end
    local channels = r.GetMediaSourceNumChannels(source) or 1
    if channels < 1 then channels = 1 end
    local fft_size = 1024
    local data = {}
    for i = 1, num_slices do data[i] = 0.5 end
    local job = {
        file = file_path,
        size = file_size,
        source = source,
        length = length,
        samplerate = samplerate,
        channels = channels,
        fft_size = fft_size,
        slices = num_slices,
        index = 0,
        data = data,
        samplebuffer = r.new_array(fft_size * 2)
    }

    local total_samples = math.floor(length * samplerate + 0.5)
    if total_samples > fft_size and total_samples <= samplerate * 4 then
        local bulk = r.new_array(total_samples * channels * 2)
        bulk.clear()
        if r.PCM_Source_GetPeaks(source, samplerate, 0, channels, total_samples, 0, bulk) then
            job.bulk = bulk
            job.total_samples = total_samples
        else
            bulk.clear()
        end
    end
    if not job.bulk then
        job.peakbuffer = r.new_array(fft_size * channels * 2)
    end

    waveform.spectral_job = job
    waveform.spectral_cache = data
    waveform.spectral_cache_file = file_path
    return true
end

function tkmb_spectral_slice_value(job, start_time)
    local fft_size = job.fft_size
    local channels = job.channels
    local samplebuffer = job.samplebuffer
    local peakbuffer, frames, offset

    if job.bulk then
        peakbuffer = job.bulk
        frames = job.total_samples
        offset = math.floor(start_time * job.samplerate)
        if offset < 0 then offset = 0 end
    else
        peakbuffer = job.peakbuffer
        frames = fft_size
        offset = 0
        peakbuffer.clear()
        if not r.PCM_Source_GetPeaks(job.source, job.samplerate, start_time, channels, fft_size, 0, peakbuffer) then
            return 0.5
        end
    end

    local abs = math.abs
    samplebuffer.clear()
    for i = 1, fft_size do
        local frame = offset + i - 1
        local sample = 0
        if frame < frames then
            if channels == 1 then
                sample = peakbuffer[frame + 1] or 0
            else
                local sample_abs = 0
                local index = frame * channels
                for ch = 1, channels do
                    local candidate = peakbuffer[index + ch] or 0
                    local candidate_abs = abs(candidate)
                    if candidate_abs > sample_abs then
                        sample = candidate
                        sample_abs = candidate_abs
                    end
                end
            end
        end
        samplebuffer[i] = sample
    end
    samplebuffer.fft_real(fft_size, true)

    local bands = {0, 0, 0, 0, 0, 0}
    local half = fft_size / 2
    local bin_band = TKMB_SPECTRAL_BINBAND
    if not bin_band or bin_band.half ~= half then
        bin_band = { half = half, counts = {0, 0, 0, 0, 0, 0} }
        for bin = 1, half - 1 do
            local ratio = bin / half
            local b
            if ratio < 0.16 then b = 1
            elseif ratio < 0.32 then b = 2
            elseif ratio < 0.50 then b = 3
            elseif ratio < 0.70 then b = 4
            elseif ratio < 0.85 then b = 5
            else b = 6 end
            bin_band[bin] = b
            bin_band.counts[b] = bin_band.counts[b] + 1
        end
        TKMB_SPECTRAL_BINBAND = bin_band
    end

    local sqrt = math.sqrt
    for bin = 1, half - 1 do
        local re = samplebuffer[bin * 2] or 0
        local im = samplebuffer[bin * 2 + 1] or 0
        local b = bin_band[bin]
        bands[b] = bands[b] + sqrt(re * re + im * im)
    end

    local band_counts = bin_band.counts
    for b = 1, 6 do
        if band_counts[b] > 0 then bands[b] = bands[b] / band_counts[b] end
    end

    bands[1] = bands[1] * 0.15
    bands[2] = bands[2] * 0.20
    bands[3] = bands[3] * 0.35
    bands[4] = bands[4] * 0.70
    bands[5] = bands[5] * 1.30
    bands[6] = bands[6] * 2.20

    local total = 0
    for b = 1, 6 do total = total + bands[b] end
    if total > 0 then
        for b = 1, 6 do bands[b] = bands[b] / total end
    end
    for b = 1, 6 do bands[b] = bands[b] * bands[b] end
    total = 0
    for b = 1, 6 do total = total + bands[b] end
    if total > 0 then
        for b = 1, 6 do bands[b] = bands[b] / total end
    end

    local weighted_sum = 0
    for b = 1, 6 do weighted_sum = weighted_sum + (bands[b] * (b - 1)) end
    return (weighted_sum / 5.0) ^ 0.7
end

function tkmb_spectral_step(budget)
    local job = waveform.spectral_job
    if not job then return end
    budget = budget or 0.004
    if job.bulk then budget = budget * 3 end
    local deadline = r.time_precise() + budget
    while job.index < job.slices do
        local i = job.index + 1
        job.index = i
        job.data[i] = tkmb_spectral_slice_value(job, ((i - 1) / job.slices) * job.length)
        if r.time_precise() >= deadline then break end
    end
    if job.index >= job.slices then
        if job.size then
            waveform.spectral_store[job.file] = {
                data = tkmb_spectral_encode(job.data),
                size = job.size,
                used = os.time()
            }
            waveform.spectral_store_dirty = true
        end
        tkmb_spectral_cancel_job()
    end
end

function tkmb_spectral_file_size(path)
    local file = io.open(path, "rb")
    if not file then return nil end
    local size = file:seek("end")
    file:close()
    return size
end

function tkmb_spectral_encode(data)
    local alphabet = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz+-"
    local out = {}
    for i = 1, #data do
        local v = data[i] or 0
        if v < 0 then v = 0 elseif v > 1 then v = 1 end
        local index = math.floor(v * 63 + 0.5) + 1
        out[i] = alphabet:sub(index, index)
    end
    return table.concat(out)
end

function tkmb_spectral_decode(str)
    if not TKMB_SPECTRAL_LOOKUP then
        local alphabet = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz+-"
        TKMB_SPECTRAL_LOOKUP = {}
        for i = 1, 64 do
            TKMB_SPECTRAL_LOOKUP[alphabet:byte(i)] = (i - 1) / 63
        end
    end
    local lookup = TKMB_SPECTRAL_LOOKUP
    local data = {}
    for i = 1, #str do
        data[i] = lookup[str:byte(i)] or 0.5
    end
    return data
end

function tkmb_spectral_store_path()
    return r.GetResourcePath() .. "/Scripts/TK_media_browser_spectral_cache.txt"
end

function tkmb_spectral_store_load()
    if waveform.spectral_store_loaded then return end
    waveform.spectral_store_loaded = true
    local file = io.open(tkmb_spectral_store_path(), "r")
    if not file then return end
    local store = waveform.spectral_store
    for line in file:lines() do
        local path, size, used, data = line:match("^(.-)|(%d+)|(%d+)|(.+)$")
        if path and path ~= "" then
            store[path] = { data = data, size = tonumber(size), used = tonumber(used) }
        end
    end
    file:close()
end

function tkmb_spectral_store_save()
    if not waveform.spectral_store_dirty then return end
    local entries = {}
    for path, entry in pairs(waveform.spectral_store) do
        entries[#entries + 1] = { path = path, data = entry.data, size = entry.size, used = entry.used or 0 }
    end
    if #entries > 50000 then
        table.sort(entries, function(a, b) return a.used > b.used end)
        for i = #entries, 50001, -1 do entries[i] = nil end
    end
    local file = io.open(tkmb_spectral_store_path(), "w")
    if not file then return end
    for i = 1, #entries do
        local e = entries[i]
        file:write(e.path, "|", tostring(e.size or 0), "|", tostring(e.used), "|", e.data, "\n")
    end
    file:close()
    waveform.spectral_store_dirty = false
end

local function is_video_window_open()
    local video_window_state = r.GetToggleCommandStateEx(0, 50125)
    return video_window_state == 1
end
local function restore_focus_to_browser()
    r.ImGui_SetNextWindowFocus(ctx)
end
local function force_peaks_in_item(item, take)
    if not item or not take then return end
    r.UpdateItemInProject(item)
    local pos = r.GetMediaItemInfo_Value(item, "D_POSITION")
    r.SetMediaItemInfo_Value(item, "D_POSITION", pos + 0.0001)
    r.UpdateItemInProject(item)
    r.SetMediaItemInfo_Value(item, "D_POSITION", pos)
    r.UpdateItemInProject(item)
    r.MarkProjectDirty(0)
    r.UpdateArrange()
end

local function safe_delete_media_item(track, item)
    if not track or not item then return false end
    
    local item_count = r.CountTrackMediaItems(track)
    for i = 0, item_count - 1 do
        if r.GetTrackMediaItem(track, i) == item then
            r.DeleteTrackMediaItem(track, item)
            return true
        end
    end
    
    return false 
end

local function on_exit()
    save_options()
    release_cover_image()
    
    if playback.link_transport then
        r.Main_OnCommand(1016, 0)
    end
    
    local was_track_playback = playback.is_video_playback or playback.is_midi_playback
    
    if playback.is_video_playback or playback.is_midi_playback then
        r.Main_OnCommand(1016, 0)  
        if playback.video_preview_item and playback.video_preview_track then
            safe_delete_media_item(playback.video_preview_track, playback.video_preview_item)
            if playback.is_video_playback then
                r.DeleteTrack(playback.video_preview_track)
                playback.video_preview_track = nil
            else
                r.SetMediaTrackInfo_Value(playback.video_preview_track, "I_SOLO", 0)
            end
            
            for track_idx, solo_state in pairs(playback.saved_solo_states) do
                local track = r.GetTrack(0, track_idx)
                if track then
                    r.SetMediaTrackInfo_Value(track, "I_SOLO", solo_state)
                end
            end
            playback.saved_solo_states = {} 
            playback.saved_solo_states = {}
        end
        playback.video_preview_item = nil
        playback.is_video_playback = false
        playback.is_midi_playback = false
        playback.playing_source = nil
    end
    
    if playback.playing_preview then
        r.CF_Preview_Stop(playback.playing_preview)
        playback.playing_preview = nil
    end
    r.CF_Preview_StopAll()
    
    if playback.playing_source and not was_track_playback then
        r.PCM_Source_Destroy(playback.playing_source)
        playback.playing_source = nil
    elseif was_video_playback then
        playback.playing_source = nil
    end
    playback.playing_path = nil
    
    r.PreventUIRefresh(1) 
    r.Undo_BeginBlock()
    
    local track_count = r.CountTracks(0)
    for i = track_count - 1, 0, -1 do  
        local track = r.GetTrack(0, i)
        if track then
            local _, name = r.GetSetMediaTrackInfo_String(track, "P_NAME", "", false)
            if name == "__VIDEO_PREVIEW__" or name == "__MEDIA_PREVIEW__" then
                local item_count = r.CountTrackMediaItems(track)
                for j = item_count - 1, 0, -1 do
                    local item = r.GetTrackMediaItem(track, j)
                    r.DeleteTrackMediaItem(track, item)
                end
                r.DeleteTrack(track)
                break
            end
        end
    end
    
    r.Undo_EndBlock("TK Media Browser Cleanup", -1)
    r.PreventUIRefresh(-1)  
    r.UpdateArrange()
end
local function check_numa_player_installed()
    local track = r.GetTrack(0, 0)
    if track then
        local fx_index = r.TrackFX_AddByName(track, "Numa Player (Studiologic)", false, -1)
        if fx_index ~= -1 then
            r.TrackFX_Delete(track, fx_index)
            plugin_state.numa_player_installed = true
        else
            plugin_state.numa_player_installed = false
        end
    end
end
local function position_to_mbt(pos)
    local retval, measures, cml, fullbeats, cdenom = r.TimeMap2_timeToBeats(0, pos)
    local beats = math.floor(fullbeats % cdenom) + 1
    local ticks = math.floor((fullbeats % 1) * 960)
    return measures + 1, beats, ticks
end
local function save_locations()
    local file = io.open(r.GetResourcePath() .. "/Scripts/TK_media_browser_locations.txt", "w")
    if file then
        for _, location in ipairs(file_location.locations) do
            file:write(location .. "\n")
        end
        file:close()
    end
end
local function load_locations()
    local file = io.open(r.GetResourcePath() .. "/Scripts/TK_media_browser_locations.txt", "r")
    if file then
        for line in file:lines() do
            table.insert(file_location.locations, line)
        end
        file:close()
    end
end
function table.contains(table, element)
    for _, value in pairs(table) do
        if value == element then
            return true
        end
    end
    return false
end
local function build_visible_files_list(items, path, result)
    result = result or {}
    for _, item in ipairs(items) do
        if not item.is_dir then
            if is_file_visible(item.name) then
                local full_path
                if path:sub(-1) == sep then
                    full_path = path .. item.name
                else
                    full_path = path .. sep .. item.name
                end
                table.insert(result, {
                    name = item.name,
                    path = full_path,
                    full_path = full_path,
                    parent_folder = path:match("([^/\\]+)$") or ""
                })
            end
        else
            if item.items then
                build_visible_files_list(item.items, path .. sep .. item.name, result)
            end
        end
    end
    return result
end
local function get_audio_data()
    if not playback.playing_preview then
        ui_settings.audio_buffer = {}
        waveform.current_pitch_note = "No preview"
        return
    end
    local current_time = r.time_precise()
    if current_time - ui_settings.last_audio_update < 0.03 then
        return
    end
    ui_settings.last_audio_update = current_time
    ui_settings.audio_buffer = {}
    local ok_playing, is_playing = r.CF_Preview_GetValue(playback.playing_preview, "B_PLAYING")
    if not (ok_playing and is_playing) then
        waveform.current_pitch_note = "Not playing"
        return
    end
    local buf_l = r.new_array(ui_settings.buffer_size)
    local buf_r = r.new_array(ui_settings.buffer_size)
    local ok = r.CF_Preview_GetSamples(playback.playing_preview, 0, ui_settings.buffer_size, buf_l, buf_r)
    if ok and ok > 0 then
        waveform.current_pitch_note = "Got " .. ok .. " samples"
        for i = 1, math.min(ok, ui_settings.buffer_size) do
            local sample = buf_l[i] or 0
            ui_settings.audio_buffer[i] = math.max(-1, math.min(1, sample))
        end
        
        if current_time - waveform.last_pitch_update > 0.1 then
            if playback.playing_source then
                local sample_rate = r.GetMediaSourceSampleRate(playback.playing_source)
                if sample_rate and sample_rate > 0 and #ui_settings.audio_buffer > 0 then
                    local detected_freq = detect_pitch_autocorrelation(ui_settings.audio_buffer, sample_rate)
                    if detected_freq then
                        waveform.current_pitch_hz = detected_freq
                        waveform.current_pitch_note = freq_to_note(detected_freq)
                    else
                        waveform.current_pitch_hz = nil
                        waveform.current_pitch_note = string.format("BufSize:%d SR:%d", #ui_settings.audio_buffer, sample_rate)
                    end
                    waveform.last_pitch_update = current_time
                else
                    waveform.current_pitch_note = playback.playing_source and "No SR" or "No Source"
                end
            end
        end
    else
        ui_settings.audio_buffer = {} 
    end
end
local function read_directory_recursive(path, load_children)
    local cached = get_cached_tree(path)
    if cached then
        return cached
    end
    
    local items = {}
    local i = 0
    
    local max_depth = 5 
    local current_depth = select(2, path:gsub("[/\\]", ""))
    
    while true do
        local subdir = r.EnumerateSubdirectories(path, i)
        if not subdir then break end
        
        if not subdir:match("^%.") and not subdir:match("^__") then
            local sub_path = path .. sep .. subdir
            local sub_depth = select(2, sub_path:gsub("[/\\]", ""))
            
            local sub_items = {}
            if load_children and sub_depth - current_depth < max_depth then
                sub_items = read_directory_recursive(sub_path, false)  
            end
            
            table.insert(items, {
                name = subdir, 
                is_dir = true, 
                items = sub_items,
                path = sub_path,  
                children_loaded = load_children or false
            })
        end
        i = i + 1
        
        if i > 1000 then break end
    end
    
    local j = 0
    local file_count = 0
    local max_files_per_folder = 500  
    
    while file_count < max_files_per_folder do
        local file = r.EnumerateFiles(path, j)
        if not file then break end
        
        if file:match("%.wav$") or
           file:match("%.mp3$") or
           file:match("%.midi?$") or
           file:match("%.aif[f]?$") or
           file:match("%.flac$") or
           file:match("%.ogg$") or
           file:match("%.wma$") or
           file:match("%.m4a$") or
           file:match("%.aac$") or
           file:match("%.jpg$") or
           file:match("%.jpeg$") or
           file:match("%.png$") or
           file:match("%.gif$") or
           file:match("%.bmp$") or
           file:match("%.mp4$") or
           file:match("%.mov$") or
           file:match("%.avi$") or
           file:match("%.wmv$") or
           file:match("%.mkv$") then
            table.insert(items, {name = file, is_dir = false})
            file_count = file_count + 1
        end
        j = j + 1
    end
    
    table.sort(items, function(a, b)
        if a.is_dir == b.is_dir then
            return a.name < b.name
        else
            return a.is_dir
        end
    end)
    
    set_cached_tree(path, items)
    
    return items
end

local function get_flat_file_list(location)
    if location ~= search_filter.cached_location or #search_filter.cached_flat_files == 0 then
        clear_sort_cache()  
        local fast_files = load_fast_cache(location)
        if fast_files then
            search_filter.cached_flat_files = filter_visible_files(fast_files)
            search_filter.cached_location = location
            search_filter.filtered_files = search_filter.cached_flat_files
        else
            local files, timestamps, cache_time, metadata = load_file_cache(location)
            if files then
                search_filter.cached_flat_files = filter_visible_files(files)
                search_filter.cached_location = location
                search_filter.filtered_files = search_filter.cached_flat_files
                if not cache_mgmt.loading_files then
                    cached_metadata = metadata or {}
                end
                save_fast_cache(location, files)
            else
                search_filter.cached_flat_files = {}
                search_filter.cached_location = location
                search_filter.filtered_files = {}
                if not cache_mgmt.loading_files then
                    cached_metadata = {}
                    category_cache = tkmb_catfix.fresh()
                    cached_cat_counts = {}
                    cached_cat_counts_loc = ""
                    cached_cat_filter = {}
                    cached_cat_filter_key = ""
                end
            end
        end
    end
    
    if search_filter.filtered_files and #search_filter.filtered_files > 0 then
        return search_filter.filtered_files
    else
        return search_filter.cached_flat_files
    end
end

-- Tree view search. Each folder in the tree shows how many files below it match,
-- and those counts used to be worked out by walking the tree itself - which
-- meant reading every folder of the library from disk the first time, and
-- counting again per folder on every frame. The location's file cache already
-- lists every file with its full path, so the counts now come from that: one
-- pass per term (narrowing the previous hits as the term grows), each hit added
-- to its folder and every folder above it. Matching is as before: the file name
-- only, and only file types that are switched on.
tkmb_treesearch = {
    loc = nil, files = nil,
    key = nil, counts = nil,
    inc_base = nil, inc_term = nil, inc_hits = nil,
    normed = {}, parent = {},
    dir_of = setmetatable({}, { __mode = "k" }),
}

function tkmb_treesearch.norm(path)
    local n = tkmb_treesearch.normed[path]
    if not n then
        n = path:gsub("\\", "/"):gsub("/+", "/"):gsub("/$", ""):lower()
        tkmb_treesearch.normed[path] = n
    end
    return n
end

function tkmb_treesearch.source(location)
    if search_filter.cached_location == location and #search_filter.cached_flat_files > 0 then
        return search_filter.cached_flat_files
    end
    if tkmb_treesearch.loc ~= location then
        tkmb_treesearch.loc = location
        tkmb_treesearch.files = load_fast_cache(location) or false
    end
    return tkmb_treesearch.files or nil
end

-- { [normalised folder path] = matches below it }, or nil without a file cache.
function tkmb_treesearch.counts_for(location, term)
    if not location or location == "" then return nil end
    local files = tkmb_treesearch.source(location)
    if not files then return nil end
    local base = location .. "\0" .. tostring(files) .. "\0" .. #files .. "\0"
        .. tostring(ui_settings.filter_audio) .. tostring(ui_settings.filter_midi)
        .. tostring(ui_settings.filter_video) .. tostring(ui_settings.filter_image)
    local key = base .. "\0" .. term
    if key == tkmb_treesearch.key then return tkmb_treesearch.counts end

    local source = files
    local prev = tkmb_treesearch.inc_term
    if tkmb_treesearch.inc_base == base and prev and tkmb_treesearch.inc_hits
        and term ~= prev and string.find(term, prev, 1, true) then
        source = tkmb_treesearch.inc_hits
    end
    local hits, find, lower = {}, string.find, string.lower
    for index = 1, #source do
        local file = source[index]
        local name = file.name
        if name and not file.is_dir then
            local name_lower = file.name_lower
            if not name_lower then
                name_lower = lower(name)
                file.name_lower = name_lower
            end
            if find(name_lower, term, 1, true) and is_file_visible(name) then
                hits[#hits + 1] = file
            end
        end
    end

    local counts, parent = {}, tkmb_treesearch.parent
    local root = tkmb_treesearch.norm(location)
    for index = 1, #hits do
        local file = hits[index]
        local dir = tkmb_treesearch.dir_of[file]
        if not dir then
            dir = tkmb_treesearch.norm(file.full_path or ""):match("^(.*)/[^/]*$") or ""
            tkmb_treesearch.dir_of[file] = dir
        end
        local guard = 0
        while dir and dir ~= "" and guard < 64 do
            counts[dir] = (counts[dir] or 0) + 1
            if dir == root then break end
            local up = parent[dir]
            if up == nil then
                up = dir:match("^(.*)/[^/]*$") or false
                parent[dir] = up
            end
            dir = up or nil
            guard = guard + 1
        end
    end
    tkmb_treesearch.key, tkmb_treesearch.counts = key, counts
    tkmb_treesearch.inc_base, tkmb_treesearch.inc_term, tkmb_treesearch.inc_hits = base, term, hits
    return counts
end

local function build_all_locations_flat_list()
    local combined = {}
    local seen = {}
    local windows = tostring(r.GetOS() or ""):match("Win") ~= nil
    for _, loc in ipairs(file_location.locations or {}) do
        local entries = load_fast_cache(loc)
        if not entries then
            entries = (load_file_cache(loc))
        end
        if type(entries) == "table" then
            for _, e in ipairs(entries) do
                if type(e) == "table" and e.full_path and not e.is_dir then
                    local path_key = tostring(e.full_path):gsub("\\", "/"):gsub("/+", "/")
                    if windows then path_key = path_key:lower() end
                    if not seen[path_key] then
                        seen[path_key] = true
                        combined[#combined + 1] = e
                    end
                end
            end
        end
    end
    return filter_visible_files(combined)
end

local function sort_files_by_column(files, col_name, sort_direction)
    if not files or #files == 0 then return files end
    local sorted = {}
    for i, file in ipairs(files) do sorted[i] = file end
    if col_name == "name" then
        local sort_keys = {}
        for i, file in ipairs(sorted) do
            sort_keys[file] = file.name_lower or file.name:lower()
        end
        local desc = sort_direction == r.ImGui_SortDirection_Descending()
        table.sort(sorted, function(a, b)
            local ka, kb = sort_keys[a], sort_keys[b]
            if ka ~= kb then
                if desc then return ka > kb else return ka < kb end
            end
            return false
        end)
    else
        table.sort(sorted, function(a, b)
            local val_a, val_b
            if col_name == "category" then
                local folder_a = a.full_path:match("(.+)[/\\]") or ""
                local folder_b = b.full_path:match("(.+)[/\\]") or ""
                if not category_cache[a.full_path] then
                    category_cache[a.full_path] = categorizer.classify(a.name or "", folder_a)
                end
                if not category_cache[b.full_path] then
                    category_cache[b.full_path] = categorizer.classify(b.name or "", folder_b)
                end
                val_a = category_cache[a.full_path]
                val_b = category_cache[b.full_path]
            else
                local meta_a = cached_metadata[a.full_path] or {}
                local meta_b = cached_metadata[b.full_path] or {}
                if col_name == "type" then
                    val_a = (meta_a.type or ""):lower()
                    val_b = (meta_b.type or ""):lower()
                elseif col_name == "size" then
                    val_a = meta_a.size_bytes or 0
                    val_b = meta_b.size_bytes or 0
                elseif col_name == "duration" then
                    val_a = meta_a.duration_seconds or 0
                    val_b = meta_b.duration_seconds or 0
                elseif col_name == "sample_rate" then
                    val_a = meta_a.sample_rate_hz or 0
                    val_b = meta_b.sample_rate_hz or 0
                elseif col_name == "channels" then
                    val_a = meta_a.channels_num or 0
                    val_b = meta_b.channels_num or 0
                elseif col_name == "bpm" then
                    val_a = meta_a.bpm_num or 0
                    val_b = meta_b.bpm_num or 0
                elseif col_name == "lufs" then
                    val_a = get_lufs_sort_value(a.full_path)
                    val_b = get_lufs_sort_value(b.full_path)
                elseif col_name == "key" then
                    val_a = (meta_a.key or ""):lower()
                    val_b = (meta_b.key or ""):lower()
                elseif col_name == "bitrate" then
                    val_a = meta_a.bitrate_num or 0
                    val_b = meta_b.bitrate_num or 0
                elseif col_name == "bitspersample" then
                    val_a = meta_a.bitspersample_num or 0
                    val_b = meta_b.bitspersample_num or 0
                else
                    val_a = (meta_a[col_name] or ""):lower()
                    val_b = (meta_b[col_name] or ""):lower()
                end
            end
            if val_a ~= val_b then
                if sort_direction == r.ImGui_SortDirection_Descending() then
                    return val_a > val_b
                else
                    return val_a < val_b
                end
            end
            return false
        end)
    end
    return sorted
end

local function build_category_counts(files)
    local results, counts = categorizer.classify_files(files)
    for k, v in pairs(results) do
        category_cache[k] = v
    end
    cached_cat_counts = counts
    cached_cat_counts_loc = search_filter.cached_location
    cached_cat_filter = {}
    cached_cat_filter_key = ""
end

local function presort_flat_files(flat)
    if not flat or #flat == 0 then return flat end
    local rcol = search_filter.remembered_sort_column
    local rdir = search_filter.remembered_sort_direction
    local col_name = rcol >= 0 and get_column_name_by_index(rcol) or "name"
    if not col_name then col_name = "name" end
    if col_name == "name" and (rdir == 0 or rdir == r.ImGui_SortDirection_Ascending()) then
        table.sort(flat, function(a, b)
            return (a.name_lower or a.name:lower()) < (b.name_lower or b.name:lower())
        end)
        search_filter.sorted_files = flat
    else
        table.sort(flat, function(a, b)
            return (a.name_lower or a.name:lower()) < (b.name_lower or b.name:lower())
        end)
        local sorted = sort_files_by_column(flat, col_name, rdir)
        search_filter.sorted_files = sorted
    end
    search_filter.filtered_files = flat
    if rcol >= 0 then
        search_filter.last_sort_column = rcol
        search_filter.last_sort_direction = rdir
        search_filter._presorted = true
    else
        search_filter.last_sort_column = -1
        search_filter.last_sort_direction = 0
    end
    return flat
end

function apply_saved_search(index)
    local item = saved_searches.items[index]
    if not item then return end
    saved_searches.renaming_index = nil

    if item.filters then
        if item.filters.audio ~= nil then ui_settings.filter_audio = item.filters.audio end
        if item.filters.midi  ~= nil then ui_settings.filter_midi  = item.filters.midi  end
        if item.filters.video ~= nil then ui_settings.filter_video = item.filters.video end
        if item.filters.image ~= nil then ui_settings.filter_image = item.filters.image end
    end

    local target_mode = item.view_mode or "folders"
    local no_jump = ui_settings.saved_search_no_jump and true or false

    if target_mode == "folders" then
        local idx = find_location_index(item.location) or item.location_index
        if idx and file_location.locations[idx] then
            if not no_jump then
                ui.current_view_mode = "folders"
                file_location.selected_location_index = idx
                file_location.last_folder_location = file_location.locations[idx]
                file_location.last_folder_index = idx
            end
            file_location.current_location = file_location.locations[idx]
            local want_flat = item.flat_view
            if (item.search_term or "") ~= "" then want_flat = true end
            file_location.flat_view = want_flat ~= nil and want_flat or false
            file_location.saved_folder_flat_view = file_location.flat_view
            file_location.current_files = read_directory_recursive(file_location.current_location, false)
            search_filter.cached_flat_files = {}
            search_filter.cached_location = ""
            if file_location.flat_view then
                local flat = get_flat_file_list(file_location.current_location)
                if flat then
                    presort_flat_files(flat)
                    search_filter.cached_flat_files = flat
                    search_filter.cached_location = file_location.current_location
                end
            end
        end
    elseif target_mode == "collections" then
        if not no_jump then
            ui.current_view_mode = "collections"
        end
        if item.collection_group then
            apply_collections_selection(item.collection_group, item.collection_subgroup, item.collection_subgroup2)
        elseif item.collection then
            apply_collections_selection(item.collection, nil, nil)
        end
    elseif target_mode == "auto" then
        local idx = find_location_index(item.location) or item.location_index
        if idx and file_location.locations[idx] then
            if not no_jump then
                ui.current_view_mode = "auto"
                ui.auto_source_location = file_location.locations[idx]
                ui.auto_source_index = idx
                file_location.selected_location_index = idx
            end
            file_location.current_location = file_location.locations[idx]
            ui.auto_selected_category = item.auto_category or "All"
            file_location.flat_view = true
            local flat = get_flat_file_list(file_location.current_location)
            presort_flat_files(flat)
            search_filter.cached_flat_files = flat
            search_filter.cached_location = file_location.current_location
            category_cache = tkmb_catfix.fresh()
            cached_cat_filter = {}
            cached_cat_filter_key = ""
            build_category_counts(flat)
        end
    end

    search_filter.search_term = item.search_term or ""
    recompute_search_filtered()
    clear_sort_cache()
    if search_filter.search_term ~= "" then
        add_to_search_history(search_filter.search_term)
    end
    save_options()
end

local advance_to_next_file

local function set_track_color(track, color_hex)
    local color = tonumber(color_hex:gsub("#",""), 16)
    r.SetTrackColor(track, color)
end

local function get_reference_file_path()
    if playback.current_playing_file and playback.current_playing_file ~= "" then
        return playback.current_playing_file
    end
    if playback.last_displayed_file and playback.last_displayed_file ~= "" then
        return playback.last_displayed_file
    end
    if ui and ui.visible_files and ui.selected_index and ui.visible_files[ui.selected_index] then
        local entry = ui.visible_files[ui.selected_index]
        return entry.full_path or entry.path
    end
    return nil
end

local function get_next_measure_position()
    local current_pos = r.GetPlayPosition()
    if not current_pos or current_pos < 0 then current_pos = 0 end
    local tempo = r.Master_GetTempo()
    if not tempo or tempo <= 0 then tempo = 120 end
    local measure_length = 4 * (60 / tempo)  -- fallback to 4/4
    local success, retval, beats, den = pcall(r.TimeMap_GetTimeSigAtTime, current_pos)
    if success and retval and beats and den then
        measure_length = (beats * (60 / tempo)) / (den / 4)
    end
    local measure_start = current_pos - (current_pos % measure_length)
    local next_measure = measure_start + measure_length
    return next_measure
end

local function get_next_sync_position()
    local div = playback.sync_start_division
    if not div or div == "bar" then
        return get_next_measure_position()
    end
    local step_qn = tonumber(div)
    if not step_qn or step_qn <= 0 then
        return get_next_measure_position()
    end
    if not (r.TimeMap2_timeToQN and r.TimeMap2_QNToTime) then
        return get_next_measure_position()
    end
    local current_pos = r.GetPlayPosition()
    if not current_pos or current_pos < 0 then current_pos = 0 end
    local cur_qn = r.TimeMap2_timeToQN(0, current_pos)
    local steps = math.floor(cur_qn / step_qn + 1e-6) + 1
    return r.TimeMap2_QNToTime(0, steps * step_qn)
end

local function tkmb_embedded_bpm_rate(source)
    if not source or not r.GetMediaFileMetadata then return nil end
    local bpm_str = get_meta_first(source, {"XMP:dm/tempo", "ID3:TBPM", "VORBIS:BPM", "VORBIS:TEMPO", "RIFF:ACID:tempo", "ACID:tempo", "tempo"})
    if not bpm_str then return nil end
    local file_bpm = tonumber((tostring(bpm_str):gsub(",", "."):match("[%d%.]+")))
    if not file_bpm or file_bpm <= 0 then return nil end
    local project_bpm = r.Master_GetTempo and r.Master_GetTempo() or nil
    if not project_bpm or project_bpm <= 0 then return nil end
    return project_bpm / file_bpm
end

local function tkmb_applied_pitch(file_path)
    local pitch = (playback.current_pitch or 0) + AK.offset(file_path or playback.current_playing_file)
    if playback.tape_speed then
        local rate = playback.effective_playrate or 1.0
        if rate > 0 then
            pitch = pitch + 12 * (math.log(rate) / math.log(2))
        end
    end
    return pitch
end

local function get_sync_base_rate(reference_path)
    if playback.playing_source then
        local embedded = tkmb_embedded_bpm_rate(playback.playing_source)
        if embedded and embedded > 0 then return embedded end
        local _, rate = r.GetTempoMatchPlayRate(playback.playing_source, 1, 0, 1)
        if rate and rate > 0 then return rate end
    end

    local file_path = reference_path or get_reference_file_path()
    if not file_path or file_path == "" then return nil end
    if is_video_or_image_file(file_path) then return nil end

    local ext = file_path:match("%.([^%.]+)$")
    if ext then
        ext = ext:lower()
        if ext == "mid" or ext == "midi" then
            return nil
        end
    end

    local source = r.PCM_Source_CreateFromFile(file_path)
    if not source then return nil end

    local base_rate = tkmb_embedded_bpm_rate(source)
    if not base_rate or base_rate <= 0 then
        local _, rate = r.GetTempoMatchPlayRate(source, 1, 0, 1)
        if rate and rate > 0 then
            base_rate = rate
        end
    end
    r.PCM_Source_Destroy(source)
    return base_rate
end

local function update_playrate(new_effective_rate, base_rate_override)
    playback.effective_playrate = new_effective_rate
    
    if playback.use_original_speed then
        playback.current_playrate = new_effective_rate
    else
        local base_rate = base_rate_override
        if not base_rate or base_rate <= 0 then
            base_rate = get_sync_base_rate()
        end
        if base_rate and base_rate > 0 then
            playback.current_playrate = new_effective_rate / base_rate
        else
            playback.current_playrate = new_effective_rate
        end
    end
    
    if playback.playing_preview and not playback.is_paused then
        r.CF_Preview_SetValue(playback.playing_preview, "D_PLAYRATE", playback.effective_playrate)
        r.CF_Preview_SetValue(playback.playing_preview, "D_PITCH", tkmb_applied_pitch())
    end
    update_monitor_positions()
end

local function refresh_effective_playrate(reference_path)
    local file_path = reference_path or get_reference_file_path()
    if not file_path or file_path == "" then
        return false
    end

    local multiplier = playback.current_playrate or 1.0
    local base_rate = nil
    local effective = multiplier

    if not playback.use_original_speed then
        base_rate = get_sync_base_rate(file_path)
        if base_rate and base_rate > 0 then
            effective = base_rate * multiplier
        end
    end

    update_playrate(effective, base_rate)
    playback.pending_sync_refresh = false
    if not playback.use_original_speed then
        playback.last_sync_reference = file_path
    else
        playback.last_sync_reference = nil
    end

    return true
end

function set_tempo_match_multiplier(multiplier)
    playback.use_original_speed = false
    playback.tape_speed = false
    playback.current_playrate = multiplier
    playback.speed_manually_changed = true
    playback.pending_sync_refresh = true
    playback.last_sync_reference = nil
    refresh_effective_playrate()
    save_options()
end

local function get_cached_file_length(file_path)
    if not file_path or file_path == "" then
        return 0
    end
    
    if is_video_or_image_file(file_path) then
        return 0
    end
    
    if waveform.cached_length_file == file_path and waveform.cached_length > 0 then
        return waveform.cached_length
    end
    
    local source = r.PCM_Source_CreateFromFile(file_path)
    if source then
        local length = r.GetMediaSourceLength(source)
        
        local ext = file_path:match("%.([^%.]+)$")
        if ext then
            ext = ext:lower()
            if ext == "mid" or ext == "midi" then
                length = length / 2
            end
        end
        
        r.PCM_Source_Destroy(source)
        if length and length > 0 then
            waveform.cached_length = length
            waveform.cached_length_file = file_path
            return length
        end
    end
    
    return 0
end

local function get_file_display_length(file_path)
    if not file_path or file_path == "" then
        return 0
    end
    
    return get_cached_file_length(file_path)
end

local function get_file_length(file_path)
    if not file_path or file_path == "" then
        return 0
    end
    local source = r.PCM_Source_CreateFromFile(file_path)
    if source then
        local length = r.GetMediaSourceLength(source)
        r.PCM_Source_Destroy(source)
        return length or 0
    end
    return 0
end
local function stop_playback(is_loop_restart)
    local was_track_playback = playback.is_video_playback or playback.is_midi_playback
    
    if playback.is_video_playback or playback.is_midi_playback then
        r.Main_OnCommand(1016, 0)  
        if playback.video_preview_item and playback.video_preview_track then
            safe_delete_media_item(playback.video_preview_track, playback.video_preview_item)
            r.SetMediaTrackInfo_Value(playback.video_preview_track, "I_SOLO", 0)
        end
        playback.video_preview_item = nil
        playback.is_video_playback = false
        playback.is_midi_playback = false
        playback.playing_source = nil
    end
    
    if playback.playing_preview then
        r.CF_Preview_Stop(playback.playing_preview)
        playback.playing_preview = nil
    else
        r.CF_Preview_StopAll()
    end
    
    if playback.playing_source and not was_track_playback then
        r.PCM_Source_Destroy(playback.playing_source)
        playback.playing_source = nil
    elseif was_track_playback then
        playback.playing_source = nil
    end
    if not is_loop_restart then
        playback.playing_path = nil
    end
    playback.auto_advance_pending = false
    playback.auto_advance_due = 0
    playback.is_paused = false
    playback.paused_position = 0
    
    -- Reset pitch detection
    waveform.current_pitch_hz = nil
    waveform.current_pitch_note = nil
    waveform.last_pitch_update = 0
    waveform.stable_pitch_ready = false
    waveform.pitch_confidence = 0
    waveform.pitch_max_deviation = 0
    waveform.pitch_file = nil
    
    if waveform.monitor_sel_start and waveform.monitor_sel_end and math.abs(waveform.monitor_sel_end - waveform.monitor_sel_start) > 0.01 then
        playback.prev_play_cursor = waveform.monitor_sel_start
    else
        playback.prev_play_cursor = 0
    end
end
local function tkmb_stop_preview_after_insert()
    if not playback.stop_on_insert then return end
    if playback.playing_preview or playback.is_video_playback or playback.is_midi_playback or playback.is_paused then
        stop_playback(false)
    end
end
local function start_playback(file_path)
    if playback.link_transport then
        local reaper_playing = r.GetPlayState() & 1 == 1
        if reaper_playing then
            r.Main_OnCommand(1016, 0)  
        end
    end
    
    local saved_paused_pos = playback.paused_position
    local was_paused = playback.is_paused
    local paused_file = playback.current_playing_file
    
    stop_playback(false)
    
    local resuming_paused = was_paused and paused_file == file_path and saved_paused_pos and saved_paused_pos > 0
    tkmb_apply_auto_trim_selection(file_path, false)
    
    local has_selection = (waveform.monitor_sel_start ~= waveform.monitor_sel_end) and (waveform.monitor_sel_end > 0) and (waveform.monitor_file_path == file_path)
    local source = r.PCM_Source_CreateFromFile(file_path)
    if not source then return end
    playback.playing_source = source
    playback.playing_preview = r.CF_CreatePreview(source)
    if not playback.playing_preview then 
        r.PCM_Source_Destroy(source)
        playback.playing_source = nil
        return 
    end
    r.CF_Preview_SetValue(playback.playing_preview, "D_VOLUME", tkmb_norm.volume(file_path))
    r.CF_Preview_SetValue(playback.playing_preview, "B_LOOP", playback.loop_play and 1 or 0)
    r.CF_Preview_SetValue(playback.playing_preview, "D_PITCH", tkmb_applied_pitch(file_path))
    
    local ext = file_path:match("%.([^%.]+)$")
    if ext then ext = ext:lower() end
    local file_type = file_types[ext]
    local is_video = (file_type == "REAPER_VIDEOFOLDER")
    local is_midi = (ext == "mid" or ext == "midi")
    
    if is_video or is_midi then
        
        r.CF_Preview_Stop(playback.playing_preview)
        playback.playing_preview = nil
        
        local track_count = r.CountTracks(0)
        local preview_track_obj = nil
        
        if is_midi and ui_settings.use_selected_track_for_midi then
            preview_track_obj = r.GetSelectedTrack(0, 0)
            if not preview_track_obj then
                waveform.midi_info_message = "No track selected!\nPlease select a track for MIDI playback."
                return
            end
            waveform.midi_info_message = nil
        else
            local track_name = "__MEDIA_PREVIEW__"
            
            for i = 0, track_count - 1 do
                local track = r.GetTrack(0, i)
                local _, name = r.GetSetMediaTrackInfo_String(track, "P_NAME", "", false)
                if name == track_name then
                    preview_track_obj = track
                    break
                end
            end
        
        if not preview_track_obj then
            r.InsertTrackAtIndex(track_count, false)
            preview_track_obj = r.GetTrack(0, track_count)
            r.GetSetMediaTrackInfo_String(preview_track_obj, "P_NAME", track_name, true)
            
            local red_color = r.ColorToNative(255, 0, 0)|0x1000000 
            
            if is_midi then
                r.SetMediaTrackInfo_Value(preview_track_obj, "B_SHOWINMIXER", 1)
                r.SetMediaTrackInfo_Value(preview_track_obj, "B_SHOWINTCP", 1)
            else
                r.SetMediaTrackInfo_Value(preview_track_obj, "B_SHOWINMIXER", 0)
                r.SetMediaTrackInfo_Value(preview_track_obj, "B_SHOWINTCP", 0)
            end
            track_count = r.CountTracks(0)
            
            if is_midi and not ui_settings.use_selected_track_for_midi then
                local synth_name = ui_settings.use_numaplayer and "Numa Player" or "ReaSynth (Cockos)"
                local fx_index = r.TrackFX_AddByName(preview_track_obj, synth_name, false, -1)
                if fx_index >= 0 then
                    if ui_settings.use_numaplayer then
                        r.TrackFX_Show(preview_track_obj, fx_index, 3)  
                    else
                        r.TrackFX_Show(preview_track_obj, fx_index, 2)  
                    end
                elseif ui_settings.use_numaplayer then
                    r.ShowMessageBox("Numa Player is not installed or not found.\nFalling back to ReaSynth for MIDI playback.", "MIDI Synth Not Found", 0)
                    fx_index = r.TrackFX_AddByName(preview_track_obj, "ReaSynth (Cockos)", false, -1)
                    if fx_index >= 0 then
                        r.TrackFX_Show(preview_track_obj, fx_index, 2)
                    end
                end
            end
        else
            if is_midi and not ui_settings.use_selected_track_for_midi then
                local synth_name = ui_settings.use_numaplayer and "Numa Player" or "ReaSynth"
                local wrong_synth_name = ui_settings.use_numaplayer and "ReaSynth" or "Numa Player"
                local has_correct_synth = false
                local fx_count = r.TrackFX_GetCount(preview_track_obj)
                
                for i = fx_count - 1, 0, -1 do
                    local _, fx_name = r.TrackFX_GetFXName(preview_track_obj, i, "")
                    if fx_name:match(synth_name) then
                        has_correct_synth = true
                    elseif fx_name:match(wrong_synth_name) then
                        r.TrackFX_Delete(preview_track_obj, i)
                    end
                end
                
                if not has_correct_synth then
                    local full_synth_name = ui_settings.use_numaplayer and "Numa Player" or "ReaSynth (Cockos)"
                    local fx_index = r.TrackFX_AddByName(preview_track_obj, full_synth_name, false, -1)
                    if fx_index >= 0 then
                        if ui_settings.use_numaplayer then
                            r.TrackFX_Show(preview_track_obj, fx_index, 3) 
                        else
                            r.TrackFX_Show(preview_track_obj, fx_index, 2) 
                        end
                    elseif ui_settings.use_numaplayer then
                        r.ShowMessageBox("Numa Player is not installed or not found.\nFalling back to ReaSynth for MIDI playback.", "MIDI Synth Not Found", 0)
                        fx_index = r.TrackFX_AddByName(preview_track_obj, "ReaSynth (Cockos)", false, -1)
                        if fx_index >= 0 then
                            r.TrackFX_Show(preview_track_obj, fx_index, 2)
                        end
                        end
                    end
                end
            end
        end
        
        if playback.use_exclusive_solo then
            r.SetMediaTrackInfo_Value(preview_track_obj, "I_SOLO", 1)
        end        local item_count = r.CountTrackMediaItems(preview_track_obj)        
        for i = item_count - 1, 0, -1 do
            local item = r.GetTrackMediaItem(preview_track_obj, i)
            r.DeleteTrackMediaItem(preview_track_obj, item)
        end
        
        local item, length
        
        if is_midi then
            r.SetOnlyTrackSelected(preview_track_obj)
            r.SetEditCurPos(0, false, false)
            
            local item_count_before = r.CountTrackMediaItems(preview_track_obj)
            
            r.InsertMedia(file_path, 0) 
            
            local item_count_after = r.CountTrackMediaItems(preview_track_obj)
            if item_count_after > item_count_before then
                item = r.GetTrackMediaItem(preview_track_obj, item_count_after - 1)
                length = r.GetMediaItemInfo_Value(item, "D_LENGTH")
                r.SetMediaItemPosition(item, 0, false)
                r.UpdateItemInProject(item)
            else
                item = r.AddMediaItemToTrack(preview_track_obj)
                local take = r.AddTakeToMediaItem(item)
                r.SetMediaItemTake_Source(take, source)
                length = r.GetMediaSourceLength(source)
                if length > 0 then
                    length = length / 2
                else
                    length = 60
                end
                r.SetMediaItemPosition(item, 0, false)
                r.SetMediaItemLength(item, length, false)
            end
        else
            item = r.AddMediaItemToTrack(preview_track_obj)
            local take = r.AddTakeToMediaItem(item)
            r.SetMediaItemTake_Source(take, source)
            length = r.GetMediaSourceLength(source)
            r.SetMediaItemPosition(item, 0, false)
            r.SetMediaItemLength(item, length, false)
        end
        
        r.UpdateItemInProject(item)
        
        if is_midi then
            waveform.midi_info_message = nil
        end
        
        playback.video_preview_track = preview_track_obj
        playback.video_preview_item = item
        playback.is_video_playback = is_video
        playback.is_midi_playback = is_midi
        playback.current_playing_file = file_path
        playback.playing_path = file_path
        playback.last_displayed_file = file_path  
        playback.preview_started_at = r.time_precise()
        playback.auto_advance_pending = false
        playback.auto_advance_due = 0
        
        r.GetSet_LoopTimeRange(true, false, 0, length, false)
        
        local start_pos = 0
        if waveform.play_cursor_position > 0 then
            start_pos = waveform.play_cursor_position * length
        end
        
        if playback.loop_play then
            r.GetSet_LoopTimeRange(true, true, 0, length, false)  
            local loop_state = r.GetSetRepeat(1)  
        else
            r.GetSet_LoopTimeRange(true, true, 0, length, false)  
            r.GetSetRepeat(0) 
        end
        
        r.SetEditCurPos(start_pos, false, false)
        r.UpdateArrange()  
        r.Main_OnCommand(1007, 0)  
        return  
    end
    
    if ui_settings.use_selected_track_for_audio and r.CF_Preview_SetOutputTrack then
        local sel_track = r.GetSelectedTrack(0, 0)
        if sel_track then
            r.CF_Preview_SetOutputTrack(playback.playing_preview, 0, sel_track)
        end
    end
    
    if playback.use_original_speed then
        playback.effective_playrate = playback.current_playrate or 1.0
        r.CF_Preview_SetValue(playback.playing_preview, "D_PLAYRATE", playback.effective_playrate)
    else
        local tempo = r.Master_GetTempo()
        local base_rate = tkmb_embedded_bpm_rate(source)
        if not base_rate or base_rate <= 0 then
            local ok, tmr = r.GetTempoMatchPlayRate(source, 1, 0, 1)
            base_rate = (ok and tmr and tmr > 0) and tmr or 1.0
        end
        playback.effective_playrate = base_rate * (playback.current_playrate or 1.0)
        r.CF_Preview_SetValue(playback.playing_preview, "D_PLAYRATE", playback.effective_playrate)
    end
    r.CF_Preview_SetValue(playback.playing_preview, "D_PITCH", tkmb_applied_pitch(file_path))
    update_monitor_positions()
    
    -- Calculate next measure position if needed
    local next_measure_pos = nil
    if not is_video and not is_midi and playback.sync_wait_for_next_measure and not playback.use_original_speed then
        local reaper_state = r.GetPlayState()
        if reaper_state & 1 == 1 or playback.link_transport then
            next_measure_pos = get_next_sync_position()
        end
    end
    
    local start_pos = 0
    if next_measure_pos then
        start_pos = next_measure_pos * playback.effective_playrate
    elseif resuming_paused then
        start_pos = saved_paused_pos
    elseif has_selection then
        start_pos = waveform.monitor_sel_start
    else
        local source_for_length = r.PCM_Source_CreateFromFile(file_path)
        if source_for_length then
            local file_length = r.GetMediaSourceLength(source_for_length)
            r.PCM_Source_Destroy(source_for_length)
            local adjusted_length = file_length / (playback.effective_playrate or 1.0)
            if waveform.play_cursor_position > 0 then
                start_pos = waveform.play_cursor_position * adjusted_length
            else
                start_pos = get_leading_silence_offset(file_path) / (playback.effective_playrate or 1.0)
            end
        end
    end
    
    r.CF_Preview_SetValue(playback.playing_preview, "D_POSITION", start_pos)
    
    if playback.link_transport then
        local project_start_pos
        if playback.link_start_from_editcursor then
            project_start_pos = r.GetCursorPosition()
        else
            project_start_pos = next_measure_pos or (start_pos / playback.effective_playrate)
            r.SetEditCurPos(project_start_pos, false, false)
        end
        
        local reaper_state = r.GetPlayState()
        if reaper_state & 1 == 0 then
            r.CSurf_OnPlay()
            
            local max_wait = 50  
            local wait_count = 0
            while wait_count < max_wait do
                local current_state = r.GetPlayState()
                if current_state & 1 == 1 then  
                    break
                end
                wait_count = wait_count + 1
                local start_time = r.time_precise()
                while r.time_precise() - start_time < 0.001 do end  
            end
        end
    end
    
    r.CF_Preview_Play(playback.playing_preview)
    
    playback.is_paused = false
    playback.current_playing_file = file_path
    playback.playing_path = file_path
    playback.last_displayed_file = file_path
    playback.preview_started_at = r.time_precise()
    playback.auto_advance_pending = false
    playback.auto_advance_due = 0
    playback.prev_play_cursor = start_pos
    playback.paused_position = 0
    
    if not has_selection then
        waveform.monitor_file_path = file_path
    end
end
local function pause_playback()
    if playback.is_video_playback or playback.is_midi_playback then
        local play_state = r.GetPlayState()
        if play_state & 1 == 1 then
            r.Main_OnCommand(1008, 0)
            playback.is_paused = true
        elseif play_state & 2 == 2 then
            r.Main_OnCommand(1007, 0)
            playback.is_paused = false
        end
        return
    end
    if not playback.playing_preview and not playback.is_paused then return end
    
    if not playback.is_paused then
        local ok, pos = r.CF_Preview_GetValue(playback.playing_preview, "D_POSITION")
        if ok then
            playback.paused_position = pos
            playback.prev_play_cursor = pos
        end
        
        if playback.link_transport then
            playback.paused_project_position = r.GetPlayPosition()
        end
        
        r.CF_Preview_Stop(playback.playing_preview)
        playback.playing_preview = nil
        playback.is_paused = true
        
        if playback.link_transport then
            local project_playing = (r.GetPlayState() & 1) == 1
            if project_playing then
                r.CSurf_OnPause()
            end
        end
        
    else
        if playback.playing_source and playback.paused_position then
            playback.playing_preview = r.CF_CreatePreview(playback.playing_source)
            if playback.playing_preview then
                r.CF_Preview_SetValue(playback.playing_preview, "D_VOLUME", tkmb_norm.volume())
                r.CF_Preview_SetValue(playback.playing_preview, "B_LOOP", playback.loop_play and 1 or 0)
                r.CF_Preview_SetValue(playback.playing_preview, "D_PITCH", tkmb_applied_pitch())
                r.CF_Preview_SetValue(playback.playing_preview, "D_PLAYRATE", playback.effective_playrate or 1.0)
                r.CF_Preview_SetValue(playback.playing_preview, "D_POSITION", playback.paused_position)
                
                if playback.link_transport then
                    local resume_position = playback.paused_project_position or playback.paused_position
                    r.SetEditCurPos(resume_position, false, false)
                    
                    local project_state = r.GetPlayState()
                    if project_state & 1 == 0 then
                        r.CSurf_OnPlay()
                    end
                end
                
                r.CF_Preview_Play(playback.playing_preview)
                playback.prev_play_cursor = playback.paused_position  
                playback.is_paused = false
            end
        end
    end
end

local function play_media(file_path)
    if file_path ~= waveform.monitor_file_path and waveform.monitor_file_path ~= "" then
        waveform.monitor_sel_start = 0
        waveform.monitor_sel_end = 0
        waveform.normalized_sel_start = 0
        waveform.normalized_sel_end = 0
        waveform.monitor_file_path = ""
        waveform.selection_start = 0
        waveform.selection_end = 0
        waveform.selection_active = false
    end
    start_playback(file_path)
end

-- Assigned down here rather than written inside the Auto Key block above, which
-- cannot see these locals. Clicking a key should be audible at once.
function AK.audition()
    if playback.playing_preview and not playback.is_paused and playback.current_playing_file ~= "" then
        -- Already playing: move the pitch instead of restarting, so clicking
        -- through keys auditions smoothly rather than retriggering each time.
        if r.CF_Preview_SetValue then
            r.CF_Preview_SetValue(playback.playing_preview, "D_PITCH", tkmb_applied_pitch())
        end
        return
    end
    -- Same resolution the Play button uses: what is playing, else what was last
    -- shown, else whatever is selected in the list.
    local path = playback.current_playing_file ~= "" and playback.current_playing_file
        or (playback.last_displayed_file ~= "" and playback.last_displayed_file
        or (ui.selected_index > 0 and ui.visible_files[ui.selected_index] and ui.visible_files[ui.selected_index].path) or "")
    if path ~= "" then play_media(path) end
end

local function get_random_visible_file_index(current_index)
    if not ui.visible_files or #ui.visible_files == 0 then return nil end
    if #ui.visible_files == 1 then return nil end
    math.randomseed(math.floor(r.time_precise() * 1000000))
    local next_index = current_index
    for _ = 1, 12 do
        next_index = math.random(#ui.visible_files)
        if next_index ~= current_index then return next_index end
    end
    return (current_index % #ui.visible_files) + 1
end

local function request_scroll_selected_file()
    ui.scroll_selected_file = true
    ui.scroll_selected_deadline = r.time_precise() + 1.0
end

local function get_display_index_for_path(files, path)
    if not files or not path or path == "" then return nil end
    for i, file in ipairs(files) do
        local file_path = file.full_path or file.path
        if file_path == path then return i end
    end
    return nil
end

local function scroll_selected_file_into_view(row_h, files_to_display, plan)
    ui.scroll_target_index = nil
    if not ui.scroll_selected_file then return end
    if not ui.selected_index or ui.selected_index < 1 then return end
    if not r.ImGui_GetScrollY or not r.ImGui_GetWindowHeight or not r.ImGui_SetScrollY then return end
    if r.time_precise() > (ui.scroll_selected_deadline or 0) then
        ui.scroll_selected_file = false
        return
    end
    local target_index = get_display_index_for_path(files_to_display, playback.current_playing_file) or ui.selected_index
    ui.selected_index = target_index
    -- With folder headers the row the file sits on is not its index in the file list, and a
    -- file inside a collapsed folder has no row at all - then there is nothing to scroll to.
    local row_index = target_index
    local total_items = files_to_display and #files_to_display or 0
    if plan then
        row_index = plan.file_to_row[target_index]
        if not row_index then return end
        total_items = #plan.rows
    end
    ui.scroll_target_index = row_index
    row_h = math.max(1, row_h or 18)
    local window_h = math.max(1, r.ImGui_GetWindowHeight(ctx))
    local scroll_max = r.ImGui_GetScrollMaxY and r.ImGui_GetScrollMaxY(ctx) or 0
    if total_items > 0 and scroll_max > 0 then
        local measured = (scroll_max + window_h) / total_items
        if measured > 1 then row_h = measured end
    end
    -- grove sprong zodat de rij binnen het clipper-bereik valt; SetScrollHereY op de rij centreert daarna exact
    local target_scroll = ((row_index - 1) * row_h) + (row_h * 0.5) - (window_h * 0.5)
    if target_scroll < 0 then target_scroll = 0 end
    r.ImGui_SetScrollY(ctx, target_scroll)
end

local function get_min_display_label()
    local ms = math.floor((playback.min_display_time or 0) * 1000 + 0.5)
    if ms <= 0 then return "off" end
    return "1s"
end

local function cycle_min_display_time()
    local value = playback.min_display_time or 0
    if value < 0.5 then
        playback.min_display_time = 1.00
    else
        playback.min_display_time = 0
    end
    save_options()
end

local function can_auto_advance()
    local min_time = playback.min_display_time or 0
    if min_time <= 0 then return true end
    if not playback.preview_started_at or playback.preview_started_at <= 0 then return true end
    return (r.time_precise() - playback.preview_started_at) >= min_time
end

local function try_auto_advance()
    if can_auto_advance() then
        playback.auto_advance_pending = false
        playback.auto_advance_due = 0
        return advance_to_next_file()
    end
    if not playback.auto_advance_pending then
        local min_time = playback.min_display_time or 0
        playback.auto_advance_pending = true
        playback.auto_advance_due = (playback.preview_started_at or r.time_precise()) + min_time
    end
    return false
end

local function process_pending_auto_advance()
    if not playback.auto_advance_pending then return false end
    if playback.is_paused or playback.loop_play or not playback.auto_progress then
        playback.auto_advance_pending = false
        playback.auto_advance_due = 0
        return false
    end
    if r.time_precise() < (playback.auto_advance_due or 0) then return false end
    playback.auto_advance_pending = false
    playback.auto_advance_due = 0
    return advance_to_next_file()
end

local function play_visible_file_at_index(index)
    if not ui.visible_files or index < 1 or index > #ui.visible_files then return false end
    local file = ui.visible_files[index]
    if not file then return false end
    local file_path = file.full_path or file.path
    if not file_path or file_path == "" then return false end
    ui.selected_index = index
    request_scroll_selected_file()
    playback.selected_file = file.name or ""
    playback.current_playing_file = file_path
    playback.auto_advance_pending = false
    playback.auto_advance_due = 0
    waveform.selection_active = false
    waveform.selection_auto = false
    waveform.is_dragging = false
    waveform.selection_start = 0
    waveform.selection_end = 0
    waveform.monitor_sel_start = 0
    waveform.monitor_sel_end = 0
    waveform.normalized_sel_start = 0
    waveform.normalized_sel_end = 0
    waveform.monitor_file_path = ""
    waveform.play_cursor_position = 0
    play_media(file_path)
    return true
end

local function advance_to_previous_file()
    if not ui.visible_files or #ui.visible_files == 0 then return false end
    if ui.selected_index > 1 then
        return play_visible_file_at_index(ui.selected_index - 1)
    end
    return false
end

advance_to_next_file = function()
    if not ui.visible_files or #ui.visible_files == 0 then return false end
    local next_index = nil
    if playback.random_play then
        next_index = get_random_visible_file_index(ui.selected_index)
    elseif ui.selected_index < #ui.visible_files then
        next_index = ui.selected_index + 1
    end
    if not next_index then
        stop_playback(false)
        return false
    end
    return play_visible_file_at_index(next_index)
end

local function monitor_transport_state()
    if not playback.link_transport then 
        return 
    end
    
    local current_state = r.GetPlayState()
    local is_playing = (current_state & 1) == 1
    local is_paused = (current_state & 2) == 2
    
    if is_playing and (playback.last_transport_state & 1) == 0 then
        if playback.is_paused and playback.playing_source then
            pause_playback() 
        elseif playback.current_playing_file and playback.current_playing_file ~= "" and not playback.playing_preview then
            play_media(playback.current_playing_file)
        end
    elseif is_paused and (playback.last_transport_state & 2) == 0 then
        if playback.playing_preview and not playback.is_paused then
            pause_playback()  
        end
    elseif not is_playing and not is_paused and (playback.last_transport_state & 1) == 1 then
        if playback.playing_preview or playback.is_paused then
            stop_playback(false)  
        end
    end
    
    playback.last_transport_state = current_state
end

local function sync_transport_with_preview()
    if not playback.link_transport or not playback.playing_preview or playback.is_paused then
        return
    end
    
    if playback.is_video_playback or playback.is_midi_playback then
        return
    end

end
local function update_monitor_positions()
    if waveform.normalized_sel_start >= 0 and waveform.normalized_sel_end > waveform.normalized_sel_start and waveform.monitor_file_path ~= "" then
        local source = r.PCM_Source_CreateFromFile(waveform.monitor_file_path)
        if source then
            local file_length = r.GetMediaSourceLength(source)
            r.PCM_Source_Destroy(source)
            if file_length and file_length > 0 then
                waveform.monitor_sel_start = waveform.normalized_sel_start * file_length / (playback.effective_playrate or 1.0)
                waveform.monitor_sel_end = waveform.normalized_sel_end * file_length / (playback.effective_playrate or 1.0)
            end
        end
    end

    local r = 0
    local g = 0
    local b = 0
    local progress = 0
    if waveform.selection_active and waveform.normalized_sel_start and waveform.normalized_sel_end then
        progress = math.abs(waveform.normalized_sel_end - waveform.normalized_sel_start)
    end
    progress = math.max(0, math.min(1, progress))
    if progress < 0.5 then
        r = math.floor(255 * (progress * 2))
        g = 255
    else
        r = 255
        g = math.floor(255 * (1 - (progress - 0.5) * 2))
    end
    r = math.floor(math.max(0, math.min(255, r)))
    g = math.floor(math.max(0, math.min(255, g)))
    return (r << 24) | (g << 16) | (b << 8) | 0xFF
end
local function draw_playback_position()
end
local function handle_drag_drop(file_path)
    if r.ImGui_BeginDragDropSource(ctx, r.ImGui_DragDropFlags_SourceAllowNullID()) then
        insert_state.drop_file = file_path
        local ext = file_path:match("%.([^%.]+)$"):lower()
        insert_state.is_midi = (ext == "mid" or ext == "midi")
        r.ImGui_SetDragDropPayload(ctx, "REAPER_MEDIAFOLDER", file_path)
        r.ImGui_Text(ctx, "Drag to Track: " .. file_path)
        r.ImGui_EndDragDropSource(ctx)
    end
end
function insert_media_on_track(file_path, track, use_original_speed, custom_playrate, custom_pitch, lufs_gain, target_lane)
    if not track then return end
    generate_peak_file(file_path)
    local ext = file_path:match("%.([^%.]+)$"):lower()
    local file_type = file_types[ext]
    local is_midi_file = insert_state.is_midi or ext == "mid" or ext == "midi"
    local item = r.AddMediaItemToTrack(track)
    local lane_changed = false
    if file_type == "REAPER_MEDIAFOLDER" then
        local take = r.AddTakeToMediaItem(item)
        local source = r.PCM_Source_CreateFromFile(file_path)
        r.SetMediaItemTake_Source(take, source)
        local cursor_pos = r.GetCursorPosition()
        r.SetMediaItemPosition(item, cursor_pos, false)
        
        local source_length = r.GetMediaSourceLength(source)
        
        if is_midi_file and source_length then
            source_length = source_length / 2
        end
        if not is_midi_file then tkmb_apply_auto_trim_selection(file_path, false) end
        
        local has_selection = waveform.monitor_sel_start and waveform.monitor_sel_end and 
                            math.abs(waveform.monitor_sel_end - waveform.monitor_sel_start) > 0.01 and
                            waveform.monitor_file_path == file_path
        
        if has_selection then
            local sel_start = waveform.monitor_sel_start
            local sel_end = waveform.monitor_sel_end
            local sel_length = sel_end - sel_start
            
            local actual_start = sel_start * (playback.effective_playrate or 1.0)
            r.SetMediaItemTakeInfo_Value(take, "D_STARTOFFS", actual_start)
            
            if use_original_speed then
                r.SetMediaItemLength(item, sel_length, false)
                r.SetMediaItemTakeInfo_Value(take, "D_PLAYRATE", custom_playrate)
            else
                if not is_midi_file then
                    local ok, rate, len = r.GetTempoMatchPlayRate(source, 1, 0, 1)
                    if ok and rate and rate > 0 then
                        r.SetMediaItemTakeInfo_Value(take, "D_PLAYRATE", rate)
                    else
                        r.SetMediaItemTakeInfo_Value(take, "D_PLAYRATE", custom_playrate)
                    end
                    r.SetMediaItemLength(item, sel_length, false)
                else
                    r.SetMediaItemLength(item, sel_length, false)
                    r.SetMediaItemTakeInfo_Value(take, "D_PLAYRATE", custom_playrate)
                end
            end
        else
            local skip_offset = 0
            if not is_midi_file then
                skip_offset = get_leading_silence_offset(file_path)
                if skip_offset > 0 then
                    r.SetMediaItemTakeInfo_Value(take, "D_STARTOFFS", skip_offset)
                end
            end

            if use_original_speed then
                local item_length = math.max(0.01, (source_length - skip_offset) / custom_playrate)
                r.SetMediaItemLength(item, item_length, false)
                r.SetMediaItemTakeInfo_Value(take, "D_PLAYRATE", custom_playrate)
            else
                if not is_midi_file then
                    local ok, rate, len = r.GetTempoMatchPlayRate(source, 1, 0, 1)
                    if ok and rate and rate > 0 and len and len > 0 then
                        r.SetMediaItemTakeInfo_Value(take, "D_PLAYRATE", rate)
                        local item_length = math.max(0.01, len - (skip_offset / rate))
                        r.SetMediaItemLength(item, item_length, false)
                    else
                        local item_length = math.max(0.01, (source_length - skip_offset) / custom_playrate)
                        r.SetMediaItemLength(item, item_length, false)
                        r.SetMediaItemTakeInfo_Value(take, "D_PLAYRATE", custom_playrate)
                    end
                else
                    r.SetMediaItemLength(item, source_length, false)
                    r.SetMediaItemTakeInfo_Value(take, "D_PLAYRATE", custom_playrate)
                end
            end
        end
        
        r.SetMediaItemTakeInfo_Value(take, "D_PITCH", custom_pitch)
    elseif file_type == "REAPER_IMAGEFOLDER" or file_type == "REAPER_VIDEOFOLDER" then
        local take = r.AddTakeToMediaItem(item)
        r.SetMediaItemTake_Source(take, r.PCM_Source_CreateFromFile(file_path))
        local cursor_pos = r.GetCursorPosition()
        r.SetMediaItemPosition(item, cursor_pos, false)
        r.SetMediaItemLength(item, 5.0, false)
    end
    if target_lane ~= nil and r.GetMediaTrackInfo_Value(track, "I_FREEMODE") == 2 then
        local lane_count = math.floor(r.GetMediaTrackInfo_Value(track, "I_NUMFIXEDLANES") or 0)
        target_lane = math.floor(tonumber(target_lane) or 0)
        if target_lane < 0 then target_lane = 0 end
        if target_lane >= lane_count then
            r.SetMediaTrackInfo_Value(track, "I_NUMFIXEDLANES", target_lane + 1)
            if r.UpdateTimeline then r.UpdateTimeline() end
            lane_count = math.floor(r.GetMediaTrackInfo_Value(track, "I_NUMFIXEDLANES") or lane_count)
        end
        if target_lane >= lane_count then target_lane = lane_count - 1 end
        if target_lane >= 0 then
            r.SetMediaItemInfo_Value(item, "I_FIXEDLANE", target_lane)
            lane_changed = true
        end
    end
    if insert_state.disable_fades then
        r.SetMediaItemInfo_Value(item, "D_FADEINLEN", 0)
        r.SetMediaItemInfo_Value(item, "D_FADEOUTLEN", 0)
        r.SetMediaItemInfo_Value(item, "C_FADEINSHAPE", 0)
        r.SetMediaItemInfo_Value(item, "C_FADEOUTSHAPE", 0)
    end
    if playback.force_beat_timebase and file_type == "REAPER_MEDIAFOLDER" then
        r.SetMediaItemInfo_Value(item, "C_BEATATTACHMODE", 1)
    end
    r.UpdateItemInProject(item)
    local take = r.GetActiveTake(item)
    if take then
        local take_name = file_path:match("([^/\\]+)$") or file_path
        r.GetSetMediaItemTakeInfo_String(take, "P_NAME", take_name, true)
        r.SetMediaItemTakeInfo_Value(take, "D_VOL", (playback.preview_volume or 1.0) * (lufs_gain or 1.0))
        local src = r.GetMediaItemTake_Source(take)
        if src then r.PCM_Source_BuildPeaks(src, 0) end
        force_peaks_in_item(item, take)
        if lane_changed then
            if r.UpdateItemLanes then r.UpdateItemLanes(0) end
            r.UpdateItemInProject(item)
            force_peaks_in_item(item, take)
        end
    end
    r.SetMediaItemSelected(item, true)
    r.Main_OnCommand(40047, 0)
    r.Main_OnCommand(40441, 0)
    r.UpdateTimeline()
    r.TrackList_AdjustWindows(false)
    r.UpdateArrange()
    tkmb_stop_preview_after_insert()
    return item
end

function render_lufs_context_menu(file_path, files_to_process, insert_track)
    if not is_audio_media_file(file_path) then return end
    local cached_lufs = get_cached_lufs(file_path)
    r.ImGui_Text(ctx, cached_lufs and string.format("LUFS: %.1f", cached_lufs.integrated_lufs) or "LUFS: not analyzed")
    if lufs_analysis.status ~= "" then
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), 0xA0A0A0FF)
        r.ImGui_Text(ctx, lufs_analysis.status)
        r.ImGui_PopStyleColor(ctx)
    end
    if lufs_analysis.last_error ~= "" then
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), 0xFF8080FF)
        r.ImGui_Text(ctx, lufs_analysis.last_error)
        r.ImGui_PopStyleColor(ctx)
    end
    local label = cached_lufs and "Re-analyze LUFS" or "Analyze LUFS"
    if r.ImGui_MenuItem(ctx, label) then
        queue_lufs_analysis({ file_path })
    end
    if files_to_process and #files_to_process > 1 then
        if r.ImGui_MenuItem(ctx, "Analyze LUFS for selected audio files") then
            queue_lufs_analysis(files_to_process)
        end
    end
    if insert_track then
        if cached_lufs then
            local lufs_gain, gain_db = calculate_lufs_gain(cached_lufs)
            if r.ImGui_MenuItem(ctx, string.format("Insert normalized to %.1f LUFS (%.1f dB)", playback.lufs_normalize_target or -18.0, gain_db)) then
                insert_media_on_track(file_path, insert_track, playback.use_original_speed, playback.current_playrate, AK.insert_pitch(file_path), lufs_gain)
            end
        else
            r.ImGui_BeginDisabled(ctx, true)
            r.ImGui_MenuItem(ctx, string.format("Insert normalized to %.1f LUFS", playback.lufs_normalize_target or -18.0))
            r.ImGui_EndDisabled(ctx)
        end
    end
    r.ImGui_Separator(ctx)
end

function render_lufs_folder_context_menu(folder_path)
    if lufs_analysis.status ~= "" then
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), 0xA0A0A0FF)
        r.ImGui_Text(ctx, lufs_analysis.status)
        r.ImGui_PopStyleColor(ctx)
    end
    if lufs_analysis.last_error ~= "" then
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), 0xFF8080FF)
        r.ImGui_Text(ctx, lufs_analysis.last_error)
        r.ImGui_PopStyleColor(ctx)
    end
    if r.ImGui_MenuItem(ctx, "Analyze LUFS for folder") then
        queue_lufs_analysis(collect_lufs_audio_files_in_folder(folder_path))
    end
    r.ImGui_Separator(ctx)
end

-- Grouped in one table on purpose: the main chunk is close to Lua's 200 local limit.
local tkmb_drag = {
    WS_CHILD = 0x40000000,
    -- How long the cursor has to rest on the same window before a native drag is started.
    -- Without it, merely crossing a plugin or docker window on the way to the arrange would
    -- hand the drag over to Windows and REAPER's own import would take over on release.
    HOVER_DELAY = 0.15
}

local function tkmb_native_drag_available()
    return r.TK_StartFileDrag ~= nil
end

function tkmb_drag.is_child_window(hwnd)
    if not r.JS_Window_GetLong then return true end
    local style = tonumber(r.JS_Window_GetLong(hwnd, "STYLE")) or 0
    if style < 0 then style = style + 4294967296 end
    return (math.floor(style / tkmb_drag.WS_CHILD) % 2) == 1
end

function tkmb_drag.window_class(hwnd)
    if not r.JS_Window_GetClassName then return "" end
    return r.JS_Window_GetClassName(hwnd) or ""
end

function tkmb_drag.window_title(hwnd)
    if not r.JS_Window_GetTitle then return "" end
    return r.JS_Window_GetTitle(hwnd) or ""
end

-- A top-level window of REAPER's own that is no drop target (Actions, Region manager, a
-- floating Mixer...) counts as main window: crossing it must not start a native drag, which
-- would end the TK drag protocol halfway (a docked TK Theme Bit pad behind it would never get
-- the file). Plugin windows, FX chains, ReaImGui windows and other programs keep the native drag.
tkmb_drag.PLUGIN_TITLES = { "^VST", "^JS:", "^CLAP", "^AU", "^LV2", "^DX", "^FX: ", "^Video processor" }
function tkmb_drag.reaper_tool_window(w, main)
    if not r.JS_Window_GetParent or r.JS_Window_GetParent(w) ~= main then return false end
    local class = tkmb_drag.window_class(w)
    local title = tkmb_drag.window_title(w)
    -- (a TK script's own ReaImGui window - Workbench, TK Bit Devices, Kit Maker - or a nameless
    -- one such as a drag marker takes the TK drag protocol; any other ReaImGui window an OS drop)
    if class == "ImGuiWindow" or class:match("^reaper_imgui") then return title == "" or title:match("^TK") ~= nil end
    for _, p in ipairs(tkmb_drag.PLUGIN_TITLES) do
        if title:match(p) then return false end
    end
    return true
end

local function tkmb_point_over_main_window(mx, my)
    if not (r.JS_Window_FromPoint and r.GetMainHwnd) then return true end
    local main = r.GetMainHwnd()
    if not main then return true end
    local w = r.JS_Window_FromPoint(mx, my)
    if not w then return false end
    local guard = 0
    while w and guard < 64 do
        if w == main then return true end
        -- Deliberately no exception for docked ReaImGui windows (class
        -- "reaper_imgui_context"): while docked they are not registered as an OS drop
        -- target, so the drop falls through to REAPER's main window and the sample ends
        -- up in the arrange. Blocking here keeps the script's own insert in charge.

        -- An FX chain docked *into* the main window keeps its own "FX: <track>" window
        -- between the plugin GUI and the docker, so plugins stay reachable there too.
        -- Keyed on the FX window itself, not on the surrounding "REAPER_dock": a docked
        -- mixer sits in that same docker and must keep using the script's own insert.
        if tkmb_drag.window_title(w):match("^FX: ") then return false end
        -- Floating FX/plugin windows are top-level windows *owned* by the main
        -- window, and GetParent() reports the owner for those, so walking all the
        -- way up would flag them as "main window" and block the native drag.
        -- Stop as soon as we leave the child chain: only real children of the
        -- main window (arrange, track panel, ruler, mixer) count as main window.
        if not tkmb_drag.is_child_window(w) then return tkmb_drag.reaper_tool_window(w, main) end
        w = r.JS_Window_GetParent(w)
        guard = guard + 1
    end
    return false
end

-- TK drag protocol: advertise the drag so other TK scripts can pick it up themselves. An OS
-- drag never reaches a docked ReaImGui window, so for docked targets this is the only route.
-- The heartbeat lets a receiver ignore state left behind by a crash.
function tkmb_drag.publish(path)
    if not r.SetExtState then return end
    r.SetExtState("TK_DRAG", "path", path or "", false)
    r.SetExtState("TK_DRAG", "heartbeat", tostring(r.time_precise()), false)
end

function tkmb_drag.unpublish()
    if not r.DeleteExtState then return end
    r.DeleteExtState("TK_DRAG", "path", false)
    r.DeleteExtState("TK_DRAG", "heartbeat", false)
    r.DeleteExtState("TK_DRAG", "claim", false)
end

-- A receiver that has a drop target under the mouse (a TK Theme Bit pad or sampler, say)
-- writes TK_DRAG/claim (its time_precise) every frame. While that is fresh the drop is
-- theirs: no track target here, so the release inserts nothing in the arrange, even when
-- the arrange (or a track behind a docked window) was crossed on the way.
function tkmb_drag.claimed()
    local t = tonumber(r.GetExtState("TK_DRAG", "claim") or "")
    return t ~= nil and (r.time_precise() - t) < 0.25
end

-- MPL's RS5k manager cannot be taught the TK drag protocol from here, and while docked it
-- receives no OS drop either. Releasing anywhere on its window therefore loads the sample
-- into the pad that is selected in the manager - the same target the right-click menu uses.
function tkmb_drag.point_over_rs5k_manager(mx, my)
    if not (r.JS_Window_FromPoint and mx and my) then return false end
    local w = r.JS_Window_FromPoint(mx, my)
    local guard = 0
    while w and guard < 8 do
        local class = tkmb_drag.window_class(w)
        if class == "ImGuiWindow" or class:match("^reaper_imgui") then
            return tkmb_drag.window_title(w):lower():match("^rs5k manager") ~= nil
        end
        w = r.JS_Window_GetParent(w)
        guard = guard + 1
    end
    return false
end

function tkmb_drag.try_drop_on_rs5k_manager(file_path)
    if not file_path then return false end
    local mx, my = r.GetMousePosition()
    if not tkmb_drag.point_over_rs5k_manager(mx, my) then return false end
    local parent = get_mpl_manager_parent_track()
    if not parent then return false end
    local note = get_mpl_selected_pad_note(parent)
    if not note then return false end
    return load_sample_to_selected_mpl_pad(file_path, parent, note) == true
end

function tkmb_drag.clear_hover()
    insert_state.native_hover_hwnd = nil
    insert_state.native_hover_since = nil
end

function tkmb_drag.hover_settled(mx, my)
    if not r.JS_Window_FromPoint then return true end
    local hwnd = r.JS_Window_FromPoint(mx, my)
    local now = r.time_precise()
    if hwnd ~= insert_state.native_hover_hwnd or not insert_state.native_hover_since then
        insert_state.native_hover_hwnd = hwnd
        insert_state.native_hover_since = now
        return false
    end
    return (now - insert_state.native_hover_since) >= tkmb_drag.HOVER_DELAY
end

local function tkmb_try_native_drag(mx, my)
    if not tkmb_native_drag_available() then return false end
    if insert_state.native_drag_started then return false end
    -- An OS drag carries a file, not part of one: a plugin window would get the
    -- whole sample. A waveform section stays with the script's own insert.
    if insert_state.drop_is_section then return false end
    local file_path = insert_state.drop_file
    if not file_path then return false end
    local rect = insert_state.win_rect
    if rect then
        local inside_browser = mx >= rect.x and mx <= rect.x + rect.w and my >= rect.y and my <= rect.y + rect.h
        if inside_browser then
            tkmb_drag.clear_hover()
            return false
        end
    end
    if tkmb_point_over_main_window(mx, my) then
        tkmb_drag.clear_hover()
        return false
    end
    if not tkmb_drag.hover_settled(mx, my) then return false end
    tkmb_drag.clear_hover()
    insert_state.native_drag_started = true
    if insert_state.saved_cursor_pos then
        r.SetEditCurPos(insert_state.saved_cursor_pos, false, false)
    end
    r.TK_StartFileDrag(file_path)
    insert_state.is_dragging = false
    insert_state.drop_file = nil
    insert_state.drop_track = nil
    insert_state.drop_lane = nil
    insert_state.drop_new_lane = false
    insert_state.saved_cursor_pos = nil
    insert_state.native_drag_started = false
    tkmb_drag.unpublish()
    return true
end

local function handle_reaper_drop()
    local mouse_state = r.JS_Mouse_GetState(1)
    if mouse_state == 1 and insert_state.drop_file then
        if not insert_state.is_dragging then
            insert_state.saved_cursor_pos = r.GetCursorPosition()
        end
        insert_state.is_dragging = true
        insert_state.drop_new_lane = r.JS_Mouse_GetState(8) == 8
        local mx, my = r.GetMousePosition()
        if tkmb_try_native_drag(mx, my) then
            return
        end
        -- A waveform section is only known to this script, so other TK scripts are
        -- not told about it: they would load the whole file.
        if not insert_state.drop_is_section then
            tkmb_drag.publish(insert_state.drop_file)
        end
        local track, info = r.GetTrackFromPoint(mx, my)
        if track and tkmb_drag.claimed() then track = nil end   -- (another TK script takes this drop)
        -- Still over the browser: a section that has not left it yet must not
        -- land on whatever track happens to lie under the browser window.
        local rect = insert_state.win_rect
        if insert_state.drop_is_section and rect and mx >= rect.x and mx <= rect.x + rect.w
            and my >= rect.y and my <= rect.y + rect.h then
            track = nil
        end
        insert_state.drop_track = track
        insert_state.drop_lane = nil
        if track then
            if r.GetMediaTrackInfo_Value(track, "I_FREEMODE") == 2 then
                insert_state.drop_lane = math.floor((tonumber(info) or 0) / 256) % 256
            end
            local arrange = r.JS_Window_FindChildByID(r.GetMainHwnd(), 0x3E8)
            if arrange then
                local _, arr_left, _, arr_right, _ = r.JS_Window_GetRect(arrange)
                local arrange_width = arr_right - arr_left
                if arrange_width > 0 then
                    local arrange_x = mx - arr_left
                    local arr_start, arr_end = r.GetSet_ArrangeView2(0, false, 0, 0)
                    local drop_time = arr_start + (arrange_x / arrange_width) * (arr_end - arr_start)
                    local snapped_time = r.SnapToGrid(0, drop_time)
                    r.SetEditCurPos(snapped_time, false, false)
                end
            end
        end
    elseif mouse_state == 0 and insert_state.is_dragging then
        if insert_state.drop_file and not insert_state.drop_track then
            tkmb_drag.try_drop_on_rs5k_manager(insert_state.drop_file)
        end
        if insert_state.drop_file and insert_state.drop_track then
            local target_lane = insert_state.drop_lane
            if insert_state.drop_new_lane then
                if r.GetMediaTrackInfo_Value(insert_state.drop_track, "I_FREEMODE") ~= 2 then
                    r.SetMediaTrackInfo_Value(insert_state.drop_track, "I_FREEMODE", 2)
                    if r.UpdateTimeline then r.UpdateTimeline() end
                end
                target_lane = math.floor(r.GetMediaTrackInfo_Value(insert_state.drop_track, "I_NUMFIXEDLANES") or 0)
            end
            insert_media_on_track(insert_state.drop_file, insert_state.drop_track, playback.use_original_speed, playback.current_playrate, AK.insert_pitch(insert_state.drop_file), nil, target_lane)
        elseif insert_state.saved_cursor_pos then
            r.SetEditCurPos(insert_state.saved_cursor_pos, false, false)
        end
        insert_state.is_dragging = false
        insert_state.drop_file = nil
        insert_state.drop_track = nil
        insert_state.drop_lane = nil
        insert_state.drop_new_lane = false
        insert_state.drop_is_section = false
        insert_state.saved_cursor_pos = nil
        tkmb_drag.clear_hover()
        tkmb_drag.unpublish()
    end
end

-- Dragging a waveform selection to the arrange, as in REAPER's Media Explorer.
-- A press inside the selection picks the section up; once the mouse has moved a
-- few pixels it rides the same drop path as a file dragged from the list, and
-- the insert already trims to the selection of the file it belongs to. A press
-- that does not move is handed back as an ordinary click (new selection / seek).
-- Requested on the forum.
tkmb_section = { pressed = nil, DRAG_PX = 4 }

function tkmb_section.inside(file_path, x)
    if not file_path or file_path == "" or not waveform.selection_active then return false end
    if waveform.monitor_file_path ~= file_path then return false end
    local s, e = waveform.monitor_sel_start or 0, waveform.monitor_sel_end or 0
    if math.abs(e - s) <= 0.01 then return false end
    local a = math.min(waveform.selection_start or 0, waveform.selection_end or 0)
    local b = math.max(waveform.selection_start or 0, waveform.selection_end or 0)
    return (b - a) >= 0.01 and x >= a and x <= b
end

function tkmb_section.press(file_path, x, mouse_x)
    tkmb_section.pressed = {
        path = file_path, x = x, mouse_x = mouse_x, dragging = false,
        length = math.abs((waveform.monitor_sel_end or 0) - (waveform.monitor_sel_start or 0)),
    }
end

-- What a click on the waveform did before this existed: drop the selection and
-- start a new one at the mouse. The waveform's own release handling then sees a
-- selection too short to keep and turns it into a seek.
function tkmb_section.click(state)
    waveform.play_cursor_position = state.x
    waveform.slice_selected_index = nil
    waveform.monitor_sel_start = 0
    waveform.monitor_sel_end = 0
    waveform.normalized_sel_start = 0
    waveform.normalized_sel_end = 0
    waveform.monitor_file_path = ""
    waveform.is_dragging = true
    waveform.selection_start = state.x
    waveform.selection_end = state.x
    waveform.selection_active = true
    waveform.selection_auto = false
end

-- Once per frame, from the waveform, before its own release handling.
function tkmb_section.update()
    local state = tkmb_section.pressed
    if not state then return end
    if r.ImGui_IsMouseDown(ctx, 0) then
        if not state.dragging then
            local mx = r.ImGui_GetMousePos(ctx)
            if math.abs(mx - state.mouse_x) > tkmb_section.DRAG_PX then
                state.dragging = true
                insert_state.drop_file = state.path
                insert_state.drop_is_section = true
                local ext = (state.path:match("%.([^%.]+)$") or ""):lower()
                insert_state.is_midi = (ext == "mid" or ext == "midi")
            end
        end
        if state.dragging then
            r.ImGui_SetMouseCursor(ctx, r.ImGui_MouseCursor_Hand())
            r.ImGui_SetTooltip(ctx, string.format("Section of %.2f s - drop it on a track", state.length))
        end
    else
        if not state.dragging then tkmb_section.click(state) end
        tkmb_section.pressed = nil
    end
end

local function insert_with_reasamplomatic(file_path)
    local ext = file_path:match("%.([^%.]+)$")
    if not ext then return end
    ext = ext:lower()
    
    if ext == "mid" or ext == "midi" then
        return
    end
    
    r.Undo_BeginBlock()
    r.PreventUIRefresh(1)
    
    local track_idx = r.CountTracks(0)
    r.InsertTrackAtIndex(track_idx, true)
    local track = r.GetTrack(0, track_idx)
    
    if not track then
        r.PreventUIRefresh(-1)
        r.Undo_EndBlock("Insert with ReaSamplomatic5000", -1)
        return
    end
    
    local item_name = file_path:match("([^/\\]+)$")
    if item_name then
        local name_without_ext = item_name:match("(.+)%..+$") or item_name
        r.GetSetMediaTrackInfo_String(track, "P_NAME", name_without_ext, true)
    end
    
    local fx_idx = r.TrackFX_AddByName(track, "ReaSamploMatic5000", false, -1)
    
    if fx_idx >= 0 then
        r.TrackFX_SetNamedConfigParm(track, fx_idx, "FILE0", file_path)
        r.TrackFX_SetNamedConfigParm(track, fx_idx, "DONE", "")
    end
    
    r.PreventUIRefresh(-1)
    r.TrackList_AdjustWindows(false)
    r.UpdateArrange()
    r.Undo_EndBlock("Insert with ReaSamplomatic5000", -1)
    tkmb_stop_preview_after_insert()
end

local function cartridge_get_config_dir()
    local appdata = os.getenv("APPDATA")
    if not appdata then
        local home = os.getenv("HOME") or ""
        local os_str = r.GetOS()
        if os_str:match("OSX") or os_str:match("macOS") then
            appdata = home .. "/Library/Application Support"
        else
            appdata = home .. "/.config"
        end
    end
    local dir = appdata .. "/Cartridge"
    r.RecursiveCreateDirectory(dir, 0)
    return dir
end

local function cartridge_get_tk_selection(file_path)
    if not waveform or not waveform.selection_active then return nil, nil end
    if waveform.monitor_file_path ~= file_path then return nil, nil end
    local s = waveform.normalized_sel_start
    local e = waveform.normalized_sel_end
    if type(s) ~= "number" or type(e) ~= "number" then return nil, nil end
    if s > e then s, e = e, s end
    if s < 0 or s >= e or e > 1 then return nil, nil end
    if (e - s) < 0.001 then return nil, nil end
    return s, e
end

local function cartridge_trigger_load(track, fx_idx, sample_path)
    local dir = cartridge_get_config_dir()
    local f = io.open(dir .. "/pending_load.txt", "w")
    if f then
        f:write(sample_path)
        f:close()
    end
    for i = 0, r.TrackFX_GetNumParams(track, fx_idx) - 1 do
        local _, name = r.TrackFX_GetParamName(track, fx_idx, i, "")
        if name == "Load Trigger" then
            local val = r.TrackFX_GetParam(track, fx_idx, i)
            r.TrackFX_SetParam(track, fx_idx, i, val < 0.5 and 1 or 0)
            break
        end
    end
end

local function cartridge_apply_trim(track, fx_idx, sel_start, sel_end)
    if not sel_start or not sel_end then return end
    for i = 0, r.TrackFX_GetNumParams(track, fx_idx) - 1 do
        local _, name = r.TrackFX_GetParamName(track, fx_idx, i, "")
        if name == "Sample Start" then
            r.TrackFX_SetParam(track, fx_idx, i, sel_start)
        elseif name == "Sample End" then
            r.TrackFX_SetParam(track, fx_idx, i, sel_end)
        elseif name == "Zoom To Fit" then
            local val = r.TrackFX_GetParam(track, fx_idx, i)
            r.TrackFX_SetParam(track, fx_idx, i, val < 0.5 and 1 or 0)
        end
    end
end

local function cartridge_is_cartridge(track, fx_idx)
    local _, fx_name = r.TrackFX_GetFXName(track, fx_idx, "")
    return fx_name and fx_name:lower():find("cartridge") ~= nil
end

local function cartridge_find_focused()
    for t = 0, r.CountTracks(0) - 1 do
        local track = r.GetTrack(0, t)
        for fx = 0, r.TrackFX_GetCount(track) - 1 do
            if r.TrackFX_GetOpen(track, fx) and cartridge_is_cartridge(track, fx) then
                return track, fx
            end
        end
    end
    local master = r.GetMasterTrack(0)
    for fx = 0, r.TrackFX_GetCount(master) - 1 do
        if r.TrackFX_GetOpen(master, fx) and cartridge_is_cartridge(master, fx) then
            return master, fx
        end
    end
    return nil, nil
end

local function create_track_with_cartridge(file_path)
    local ext = file_path:match("%.([^%.]+)$")
    if not ext then return end
    ext = ext:lower()
    if ext == "mid" or ext == "midi" then return end

    r.Undo_BeginBlock()
    r.PreventUIRefresh(1)

    local idx = r.CountTracks(0)
    r.InsertTrackAtIndex(idx, true)
    local track = r.GetTrack(0, idx)
    if not track then
        r.PreventUIRefresh(-1)
        r.Undo_EndBlock("Create track with Cartridge", -1)
        return
    end

    local name = file_path:match("([^/\\]+)$") or "Cartridge"
    name = name:gsub("%.[^.]+$", "")
    r.GetSetMediaTrackInfo_String(track, "P_NAME", name, true)

    r.SetMediaTrackInfo_Value(track, "I_RECINPUT", 6112)
    r.SetMediaTrackInfo_Value(track, "I_RECARM", 1)
    r.SetMediaTrackInfo_Value(track, "I_RECMON", 1)

    local fx = r.TrackFX_AddByName(track, "Cartridge", false, -1)
    if fx < 0 then
        fx = r.TrackFX_AddByName(track, "VST3:Cartridge", false, -1)
    end
    if fx < 0 then
        r.PreventUIRefresh(-1)
        r.ShowMessageBox("Cartridge not found.\nMake sure it's installed.", "TK Media Browser", 0)
        r.Undo_EndBlock("Create track with Cartridge (plugin not found)", -1)
        return
    end

    cartridge_trigger_load(track, fx, file_path)
    local sel_start, sel_end = cartridge_get_tk_selection(file_path)
    cartridge_apply_trim(track, fx, sel_start, sel_end)

    r.TrackFX_Show(track, fx, 3)
    r.SetOnlyTrackSelected(track)

    r.PreventUIRefresh(-1)
    r.TrackList_AdjustWindows(false)
    r.UpdateArrange()
    r.Undo_EndBlock("Create track with Cartridge: " .. name, -1)
    tkmb_stop_preview_after_insert()
end

local function load_sample_to_cartridge_focused(file_path)
    local ext = file_path:match("%.([^%.]+)$")
    if not ext then return end
    ext = ext:lower()
    if ext == "mid" or ext == "midi" then return end

    local track, fx = cartridge_find_focused()
    if not track then
        r.ShowMessageBox("No open Cartridge instance found.\nOpen the Cartridge UI on a track first.", "TK Media Browser", 0)
        return
    end

    r.Undo_BeginBlock()
    cartridge_trigger_load(track, fx, file_path)
    local sel_start, sel_end = cartridge_get_tk_selection(file_path)
    cartridge_apply_trim(track, fx, sel_start, sel_end)
    r.Undo_EndBlock("Load sample to Cartridge", -1)
    tkmb_stop_preview_after_insert()
end

local function replace_reasamplomatic_sample(file_path)
    local ext = file_path:match("%.([^%.]+)$")
    if not ext then return end
    ext = ext:lower()
    
    if ext == "mid" or ext == "midi" then
        return
    end
    
    local track = r.GetSelectedTrack(0, 0)
    if not track then
        r.MB("No track selected. Please select a track with ReaSamplomatic5000.", "Error", 0)
        return
    end
    
    local fx_count = r.TrackFX_GetCount(track)
    local rs5k_idx = -1
    
    for i = 0, fx_count - 1 do
        local _, fx_name = r.TrackFX_GetFXName(track, i, "")
        if fx_name:match("ReaSamploMatic5000") or fx_name:match("RS5K") then
            rs5k_idx = i
            break
        end
    end
    
    r.Undo_BeginBlock()
    r.PreventUIRefresh(1)
    
    if rs5k_idx == -1 then
        rs5k_idx = r.TrackFX_AddByName(track, "ReaSamploMatic5000", false, -1)
        if rs5k_idx < 0 then
            r.PreventUIRefresh(-1)
            r.MB("Failed to add ReaSamplomatic5000 to selected track.", "Error", 0)
            r.Undo_EndBlock("Replace ReaSamplomatic5000 sample", -1)
            return
        end
    end
    
    r.TrackFX_SetNamedConfigParm(track, rs5k_idx, "FILE0", file_path)
    r.TrackFX_SetNamedConfigParm(track, rs5k_idx, "DONE", "")
    
    r.PreventUIRefresh(-1)
    r.UpdateArrange()
    r.Undo_EndBlock("Replace ReaSamplomatic5000 sample", -1)
    tkmb_stop_preview_after_insert()
end

local NOTE_NAMES = {"C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"}

local RS5K_PAD_RANGES = {
    {start_note = 20, end_note = 35, label = "G#0 - B1", is_standard = false},
    {start_note = 36, end_note = 51, label = "C2 - D#3 ★", is_standard = true},
    {start_note = 52, end_note = 67, label = "E3 - G4", is_standard = false},
    {start_note = 68, end_note = 83, label = "G#4 - B5", is_standard = false},
    {start_note = 84, end_note = 99, label = "C6 - D#7", is_standard = false},
}

function midi_note_to_name(note)
    local octave = math.floor(note / 12) - 1
    local note_idx = (note % 12) + 1
    return NOTE_NAMES[note_idx] .. octave
end

function get_rs5k_instances_on_track(track)
    if not track then return {} end
    
    local instances = {}
    local fx_count = r.TrackFX_GetCount(track)
    
    for i = 0, fx_count - 1 do
        local _, fx_name = r.TrackFX_GetFXName(track, i, "")
        if fx_name:match("ReaSamplO") or fx_name:match("RS5K") then
            local note_start = math.floor(r.TrackFX_GetParamNormalized(track, i, 3) * 127 + 0.5)
            local note_end = math.floor(r.TrackFX_GetParamNormalized(track, i, 4) * 127 + 0.5)
            
            local _, sample_file = r.TrackFX_GetNamedConfigParm(track, i, "FILE0")
            local sample_name = ""
            if sample_file and sample_file ~= "" then
                sample_name = sample_file:match("([^/\\]+)$") or sample_file
            end
            
            table.insert(instances, {
                fx_idx = i,
                fx_name = fx_name,
                note_start = note_start,
                note_end = note_end,
                note_name = midi_note_to_name(note_start),
                sample_file = sample_file,
                sample_name = sample_name
            })
        end
    end
    
    table.sort(instances, function(a, b) return a.note_start < b.note_start end)
    
    return instances
end

-- MPL's RS5k manager only rebuilds its rack data when something tells it to, so a pad
-- filled from outside stays empty (no name, no waveform) until the manager refreshes for
-- another reason. gmem 1025 = 10 is its "refresh rack" action.
function refresh_mpl_rs5k_manager()
    if not (r.gmem_attach and r.gmem_write) then return end
    r.gmem_attach("RS5K_manager")
    r.gmem_write(1025, 10)
end

function load_sample_to_rs5k_pad(file_path, track, fx_idx, note)
    if not file_path or not track then return false end
    
    local ext = file_path:match("%.([^%.]+)$")
    if ext then
        ext = ext:lower()
        if ext == "mid" or ext == "midi" then
            return false
        end
    end
    
    r.Undo_BeginBlock()
    r.PreventUIRefresh(1)
    
    local target_fx_idx = fx_idx
    
    if target_fx_idx == nil then
        target_fx_idx = r.TrackFX_AddByName(track, "ReaSamploMatic5000", false, -1000)
        if target_fx_idx < 0 then
            r.PreventUIRefresh(-1)
            r.Undo_EndBlock("Load sample to RS5K pad", -1)
            return false
        end
        
        if note then
            r.TrackFX_SetParamNormalized(track, target_fx_idx, 3, note / 127)
            r.TrackFX_SetParamNormalized(track, target_fx_idx, 4, note / 127)
        end
    end
    
    r.TrackFX_SetNamedConfigParm(track, target_fx_idx, "FILE0", file_path)
    r.TrackFX_SetNamedConfigParm(track, target_fx_idx, "DONE", "")
    
    local sample_name = file_path:match("([^/\\]+)$") or "Sample"
    local name_without_ext = sample_name:match("(.+)%..+$") or sample_name
    r.GetSetMediaTrackInfo_String(track, "P_NAME", name_without_ext, true)
    
    local src = r.PCM_Source_CreateFromFileEx(file_path, true)
    if src then
        local sample_len = r.GetMediaSourceLength(src)
        r.PCM_Source_Destroy(src)
        if sample_len > 0 then
            r.GetSetMediaTrackInfo_String(track, "P_EXT:MPLRS5KMAN_SAMPLELEN", tostring(sample_len), true)
        end
    end
    
    r.PreventUIRefresh(-1)
    r.UpdateArrange()
    r.Undo_EndBlock("Load sample to RS5K pad", -1)
    refresh_mpl_rs5k_manager()
    return true
end

local mpl_rs5k_cmd_id = nil

function get_mpl_rs5k_cmd_id()
    if mpl_rs5k_cmd_id and mpl_rs5k_cmd_id > 0 then
        return mpl_rs5k_cmd_id
    end
    
    local script_path = r.GetResourcePath() .. sep .. "Scripts" .. sep .. "MPL Scripts" .. sep .. "FX specific" .. sep .. "mpl_RS5k manager (background).lua"
    
    local file = io.open(script_path, "r")
    if not file then
        return nil
    end
    file:close()
    
    mpl_rs5k_cmd_id = r.AddRemoveReaScript(true, 0, script_path, true)
    return mpl_rs5k_cmd_id
end

function toggle_mpl_rs5k_manager()
    local cmd_id = get_mpl_rs5k_cmd_id()
    if cmd_id and cmd_id > 0 then
        r.Main_OnCommand(cmd_id, 0)
        return true
    end
    return false
end

function is_mpl_rs5k_parent_track(track)
    if not track then return false end
    
    local _, parent_guid = r.GetSetMediaTrackInfo_String(track, "P_EXT:MPLRS5KMAN_GUIDINTERNAL", "", false)
    if parent_guid and parent_guid ~= "" then return true end
    
    local folder_depth = r.GetMediaTrackInfo_Value(track, "I_FOLDERDEPTH")
    if folder_depth == 1 then
        local track_idx = r.GetMediaTrackInfo_Value(track, "IP_TRACKNUMBER") - 1
        local next_track = r.GetTrack(0, track_idx + 1)
        if next_track then
            local _, child_parent = r.GetSetMediaTrackInfo_String(next_track, "P_EXT:MPLRS5KMAN_CHILD_PARENTGUID", "", false)
            if child_parent and child_parent ~= "" then return true end
        end
    end
    
    return false
end

function get_mpl_parent_track_from_child(track)
    if not track then return nil end
    
    local _, child_parent_guid = r.GetSetMediaTrackInfo_String(track, "P_EXT:MPLRS5KMAN_CHILD_PARENTGUID", "", false)
    if child_parent_guid and child_parent_guid ~= "" then
        local track_count = r.CountTracks(0)
        for i = 0, track_count - 1 do
            local t = r.GetTrack(0, i)
            if t then
                local _, t_guid = r.GetSetMediaTrackInfo_String(t, "GUID", "", false)
                if t_guid == child_parent_guid then
                    return t
                end
            end
        end
    end
    
    return nil
end

function get_mpl_rs5k_track_and_parent(track)
    if is_mpl_rs5k_parent_track(track) then
        return track, true
    end
    
    local parent = get_mpl_parent_track_from_child(track)
    if parent then
        return parent, true
    end
    
    return track, false
end

function get_mpl_rs5k_used_notes(parent_track)
    if not parent_track then return {} end
    
    local used_notes = {}
    local parent_idx = r.GetMediaTrackInfo_Value(parent_track, "IP_TRACKNUMBER") - 1
    local _, parent_guid = r.GetSetMediaTrackInfo_String(parent_track, "GUID", "", false)
    
    local track_count = r.CountTracks(0)
    for i = parent_idx + 1, track_count - 1 do
        local track = r.GetTrack(0, i)
        if not track then break end
        
        local folder_depth = r.GetMediaTrackInfo_Value(track, "I_FOLDERDEPTH")
        
        local _, is_midibus = r.GetSetMediaTrackInfo_String(track, "P_EXT:MPLRS5KMAN_MIDIBUS", "", false)
        if is_midibus ~= "1" then
            local _, child_parent = r.GetSetMediaTrackInfo_String(track, "P_EXT:MPLRS5KMAN_CHILD_PARENTGUID", "", false)
            if child_parent == parent_guid then
                local fx_count = r.TrackFX_GetCount(track)
                local has_rs5k = false
                for fx = 0, fx_count - 1 do
                    local _, fx_name = r.TrackFX_GetFXName(track, fx, "")
                    if fx_name:lower():find("reasamplomatic") then
                        has_rs5k = true
                        break
                    end
                end
                
                if has_rs5k then
                    local _, note_str = r.GetSetMediaTrackInfo_String(track, "P_EXT:MPLRS5KMAN_NOTE", "", false)
                    local note = tonumber(note_str)
                    if note then
                        used_notes[note] = true
                    end
                end
            end
        end
        
        if folder_depth < 0 then break end
    end
    
    return used_notes
end

function find_next_available_note(used_notes, start_note)
    start_note = start_note or 36
    for note = start_note, 127 do
        if not used_notes[note] then
            return note
        end
    end
    for note = start_note - 1, 0, -1 do
        if not used_notes[note] then
            return note
        end
    end
    return nil
end

function find_mpl_midi_bus_track(parent_track, parent_guid)
    local parent_idx = r.GetMediaTrackInfo_Value(parent_track, "IP_TRACKNUMBER") - 1
    local track_count = r.CountTracks(0)
    
    for i = parent_idx + 1, track_count - 1 do
        local track = r.GetTrack(0, i)
        if not track then break end
        
        local _, is_midibus = r.GetSetMediaTrackInfo_String(track, "P_EXT:MPLRS5KMAN_MIDIBUS", "", false)
        if is_midibus == "1" then
            local _, bus_parent = r.GetSetMediaTrackInfo_String(track, "P_EXT:MPLRS5KMAN_CHILD_PARENTGUID", "", false)
            if bus_parent == parent_guid then
                return track, i
            end
        end
        
        local folder_depth = r.GetMediaTrackInfo_Value(track, "I_FOLDERDEPTH")
        if folder_depth < 0 then break end
    end
    
    return nil, nil
end

function create_mpl_midi_bus_track(parent_track, parent_guid, parent_idx)
    local insert_idx = parent_idx + 1
    r.InsertTrackAtIndex(insert_idx, false)
    local midi_bus = r.GetTrack(0, insert_idx)
    if not midi_bus then return nil, nil end
    
    r.GetSetMediaTrackInfo_String(midi_bus, "P_NAME", "MIDI bus", true)
    r.SetMediaTrackInfo_Value(midi_bus, "I_RECMON", 1)
    r.SetMediaTrackInfo_Value(midi_bus, "I_RECARM", 1)
    r.SetMediaTrackInfo_Value(midi_bus, "I_RECMODE", 0)
    r.SetMediaTrackInfo_Value(midi_bus, "I_RECINPUT", 4096 + 0 + (63 << 5))
    
    r.GetSetMediaTrackInfo_String(midi_bus, "P_EXT:MPLRS5KMAN_MIDIBUS", "1", true)
    r.GetSetMediaTrackInfo_String(midi_bus, "P_EXT:MPLRS5KMAN_CHILD_PARENTGUID", parent_guid, true)
    
    local parent_folder_depth = r.GetMediaTrackInfo_Value(parent_track, "I_FOLDERDEPTH")
    if parent_folder_depth ~= 1 then
        r.SetMediaTrackInfo_Value(parent_track, "I_FOLDERDEPTH", 1)
        r.SetMediaTrackInfo_Value(midi_bus, "I_FOLDERDEPTH", -1)
    else
        r.SetMediaTrackInfo_Value(midi_bus, "I_FOLDERDEPTH", 0)
    end
    
    return midi_bus, insert_idx
end

function create_midi_send_to_child(midi_bus, child_track)
    if not midi_bus or not child_track then return end
    
    local send_count = r.GetTrackNumSends(midi_bus, 0)
    for i = 0, send_count - 1 do
        local dest = r.GetTrackSendInfo_Value(midi_bus, 0, i, "P_DESTTRACK")
        if dest == child_track then
            return
        end
    end
    
    local send_idx = r.CreateTrackSend(midi_bus, child_track)
    if send_idx >= 0 then
        r.SetTrackSendInfo_Value(midi_bus, 0, send_idx, "I_SRCCHAN", -1)
        r.SetTrackSendInfo_Value(midi_bus, 0, send_idx, "I_MIDIFLAGS", 0)
    end
end

function get_mpl_available_pads(parent_track)
    if not parent_track then return {} end
    
    local available_pads = {}
    local parent_idx = r.GetMediaTrackInfo_Value(parent_track, "IP_TRACKNUMBER") - 1
    local _, parent_guid = r.GetSetMediaTrackInfo_String(parent_track, "GUID", "", false)
    
    local track_count = r.CountTracks(0)
    for i = parent_idx + 1, track_count - 1 do
        local track = r.GetTrack(0, i)
        if not track then break end
        
        local folder_depth = r.GetMediaTrackInfo_Value(track, "I_FOLDERDEPTH")
        
        local _, is_midibus = r.GetSetMediaTrackInfo_String(track, "P_EXT:MPLRS5KMAN_MIDIBUS", "", false)
        if is_midibus ~= "1" then
            local _, child_parent = r.GetSetMediaTrackInfo_String(track, "P_EXT:MPLRS5KMAN_CHILD_PARENTGUID", "", false)
            if child_parent == parent_guid then
                local _, note_str = r.GetSetMediaTrackInfo_String(track, "P_EXT:MPLRS5KMAN_NOTE", "", false)
                local note = tonumber(note_str)
                if note then
                    local fx_count = r.TrackFX_GetCount(track)
                    local has_rs5k = false
                    for fx = 0, fx_count - 1 do
                        local _, fx_name = r.TrackFX_GetFXName(track, fx, "")
                        if fx_name:lower():find("reasamplomatic") then
                            has_rs5k = true
                            break
                        end
                    end
                    if not has_rs5k then
                        table.insert(available_pads, {note = note, track = track})
                    end
                end
            end
        end
        
        if folder_depth < 0 then break end
    end
    
    table.sort(available_pads, function(a, b) return a.note < b.note end)
    return available_pads
end

function get_mpl_filled_pads(parent_track)
    if not parent_track then return {} end
    
    local filled_pads = {}
    local parent_idx = r.GetMediaTrackInfo_Value(parent_track, "IP_TRACKNUMBER") - 1
    local _, parent_guid_internal = r.GetSetMediaTrackInfo_String(parent_track, "P_EXT:MPLRS5KMAN_GUIDINTERNAL", "", false)
    local _, parent_guid = r.GetSetMediaTrackInfo_String(parent_track, "GUID", "", false)
    
    local track_count = r.CountTracks(0)
    local folder_depth_counter = 0
    
    for i = parent_idx + 1, track_count - 1 do
        local track = r.GetTrack(0, i)
        if not track then break end
        
        local folder_depth = r.GetMediaTrackInfo_Value(track, "I_FOLDERDEPTH")
        folder_depth_counter = folder_depth_counter + folder_depth
        
        local _, is_midibus = r.GetSetMediaTrackInfo_String(track, "P_EXT:MPLRS5KMAN_MIDIBUS", "", false)
        if is_midibus ~= "1" then
            local _, child_parent = r.GetSetMediaTrackInfo_String(track, "P_EXT:MPLRS5KMAN_CHILD_PARENTGUID", "", false)
            local is_child = (child_parent ~= "" and (child_parent == parent_guid_internal or child_parent == parent_guid))
            
            if not is_child then
                local parent_of_track = r.GetParentTrack(track)
                if parent_of_track == parent_track then
                    is_child = true
                end
            end
            
            if is_child then
                local fx_count = r.TrackFX_GetCount(track)
                for fx = 0, fx_count - 1 do
                    local _, fx_name = r.TrackFX_GetFXName(track, fx, "")
                    if fx_name:lower():find("reasamplomatic") or fx_name:lower():find("rs5k") then
                        local note = nil
                        local _, note_str = r.GetSetMediaTrackInfo_String(track, "P_EXT:MPLRS5KMAN_NOTE", "", false)
                        if note_str and note_str ~= "" then
                            note = tonumber(note_str)
                        end
                        if not note then
                            local note_start = r.TrackFX_GetParamNormalized(track, fx, 3)
                            note = math.floor(note_start * 127 + 0.5)
                        end
                        
                        local sample_name = ""
                        local _, file_path = r.TrackFX_GetNamedConfigParm(track, fx, "FILE0")
                        if file_path and file_path ~= "" then
                            sample_name = file_path:match("([^/\\]+)$") or ""
                            sample_name = sample_name:match("(.+)%..+$") or sample_name
                        end
                        table.insert(filled_pads, {
                            note = note,
                            track = track,
                            fx_idx = fx,
                            sample_name = sample_name
                        })
                        break
                    end
                end
            end
        end
        
        if folder_depth_counter < 0 then break end
    end
    
    table.sort(filled_pads, function(a, b) return a.note < b.note end)
    return filled_pads
end

function delete_rs5k_pad(pad)
    if not pad or not pad.track then return false end
    
    r.Undo_BeginBlock()
    r.PreventUIRefresh(1)
    
    r.DeleteTrack(pad.track)
    
    r.PreventUIRefresh(-1)
    r.Undo_EndBlock("Delete RS5K pad", -1)
    refresh_mpl_rs5k_manager()
    return true
end

function find_pad_by_note(filled_pads, note)
    for _, pad in ipairs(filled_pads) do
        if pad.note == note then
            return pad
        end
    end
    return nil
end

function find_empty_child_track_for_note(parent_track, parent_guid, note)
    local parent_idx = r.GetMediaTrackInfo_Value(parent_track, "IP_TRACKNUMBER") - 1
    local track_count = r.CountTracks(0)
    
    for i = parent_idx + 1, track_count - 1 do
        local track = r.GetTrack(0, i)
        if not track then break end
        
        local folder_depth = r.GetMediaTrackInfo_Value(track, "I_FOLDERDEPTH")
        
        local _, is_midibus = r.GetSetMediaTrackInfo_String(track, "P_EXT:MPLRS5KMAN_MIDIBUS", "", false)
        if is_midibus ~= "1" then
            local _, child_parent = r.GetSetMediaTrackInfo_String(track, "P_EXT:MPLRS5KMAN_CHILD_PARENTGUID", "", false)
            if child_parent == parent_guid then
                local _, note_str = r.GetSetMediaTrackInfo_String(track, "P_EXT:MPLRS5KMAN_NOTE", "", false)
                local track_note = tonumber(note_str)
                if track_note == note then
                    local fx_count = r.TrackFX_GetCount(track)
                    local has_rs5k = false
                    for fx = 0, fx_count - 1 do
                        local _, fx_name = r.TrackFX_GetFXName(track, fx, "")
                        if fx_name:lower():find("reasamplomatic") then
                            has_rs5k = true
                            break
                        end
                    end
                    if not has_rs5k then
                        return track
                    end
                end
            end
        end
        
        if folder_depth < 0 then break end
    end
    
    return nil
end

function get_last_child_in_folder(parent_track, parent_guid)
    local parent_idx = r.GetMediaTrackInfo_Value(parent_track, "IP_TRACKNUMBER") - 1
    local track_count = r.CountTracks(0)
    local last_child_idx = parent_idx
    local midi_bus_idx = nil
    
    for i = parent_idx + 1, track_count - 1 do
        local track = r.GetTrack(0, i)
        if not track then break end
        
        local folder_depth = r.GetMediaTrackInfo_Value(track, "I_FOLDERDEPTH")
        
        local _, is_midibus = r.GetSetMediaTrackInfo_String(track, "P_EXT:MPLRS5KMAN_MIDIBUS", "", false)
        if is_midibus == "1" then
            midi_bus_idx = i
        else
            last_child_idx = i
        end
        
        if folder_depth < 0 then break end
    end
    
    return last_child_idx, midi_bus_idx
end

function create_rs5k_pad_track(file_path, parent_track, note)
    if not file_path or not parent_track then return false end
    
    local ext = file_path:match("%.([^%.]+)$")
    if ext then
        ext = ext:lower()
        if ext == "mid" or ext == "midi" then
            return false
        end
    end
    
    r.Undo_BeginBlock()
    r.PreventUIRefresh(1)
    
    local _, parent_guid = r.GetSetMediaTrackInfo_String(parent_track, "GUID", "", false)
    local parent_idx = r.GetMediaTrackInfo_Value(parent_track, "IP_TRACKNUMBER") - 1
    
    local parent_folder_depth = r.GetMediaTrackInfo_Value(parent_track, "I_FOLDERDEPTH")
    if parent_folder_depth ~= 1 then
        r.SetMediaTrackInfo_Value(parent_track, "I_FOLDERDEPTH", 1)
    end
    
    r.GetSetMediaTrackInfo_String(parent_track, "P_EXT:MPLRS5KMAN_GUIDINTERNAL", parent_guid, true)
    
    local midi_bus, midi_bus_idx = find_mpl_midi_bus_track(parent_track, parent_guid)
    local created_midi_bus = false
    if not midi_bus then
        midi_bus, midi_bus_idx = create_mpl_midi_bus_track(parent_track, parent_guid, parent_idx)
        created_midi_bus = true
    end
    
    if created_midi_bus then
        midi_bus, midi_bus_idx = find_mpl_midi_bus_track(parent_track, parent_guid)
    end
    
    local existing_track = find_empty_child_track_for_note(parent_track, parent_guid, note)
    local new_track
    
    if existing_track then
        new_track = existing_track
        midi_bus, midi_bus_idx = find_mpl_midi_bus_track(parent_track, parent_guid)
        if midi_bus then
            create_midi_send_to_child(midi_bus, new_track)
        end
    else
        local insert_idx
        if midi_bus_idx then
            insert_idx = midi_bus_idx
        else
            insert_idx = parent_idx + 1
        end
        
        r.InsertTrackAtIndex(insert_idx, false)
        new_track = r.GetTrack(0, insert_idx)
        if not new_track then
            r.PreventUIRefresh(-1)
            r.Undo_EndBlock("Create RS5K pad", -1)
            return false
        end
        
        r.GetSetMediaTrackInfo_String(new_track, "P_EXT:MPLRS5KMAN_VERSION", "4.14", true)
        r.GetSetMediaTrackInfo_String(new_track, "P_EXT:MPLRS5KMAN_NOTE", tostring(note), true)
        r.GetSetMediaTrackInfo_String(new_track, "P_EXT:MPLRS5KMAN_CHILD_PARENTGUID", parent_guid, true)
        r.GetSetMediaTrackInfo_String(new_track, "P_EXT:MPLRS5KMAN_TYPE_REGCHILD", "1", true)
        r.GetSetMediaTrackInfo_String(new_track, "P_EXT:MPLRS5KMAN_TSADD", tostring(os.time()), true)
        
        r.SetMediaTrackInfo_Value(new_track, "I_FOLDERDEPTH", 0)
        
        midi_bus, midi_bus_idx = find_mpl_midi_bus_track(parent_track, parent_guid)
        if midi_bus then
            create_midi_send_to_child(midi_bus, new_track)
        end
    end
    
    local sample_name = file_path:match("([^/\\]+)$") or "Sample"
    local name_without_ext = sample_name:match("(.+)%..+$") or sample_name
    r.GetSetMediaTrackInfo_String(new_track, "P_NAME", name_without_ext, true)
    
    local src = r.PCM_Source_CreateFromFileEx(file_path, true)
    local sample_len = 0
    if src then
        sample_len = r.GetMediaSourceLength(src)
        r.PCM_Source_Destroy(src)
    end
    if sample_len > 0 then
        r.GetSetMediaTrackInfo_String(new_track, "P_EXT:MPLRS5KMAN_SAMPLELEN", tostring(sample_len), true)
    end
    
    local rs5k_idx = r.TrackFX_AddByName(new_track, "ReaSamploMatic5000", false, -1000)
    if rs5k_idx >= 0 then
        r.TrackFX_SetNamedConfigParm(new_track, rs5k_idx, "FILE0", file_path)
        r.TrackFX_SetNamedConfigParm(new_track, rs5k_idx, "DONE", "")
        r.TrackFX_SetNamedConfigParm(new_track, rs5k_idx, "MODE", "1")
        
        r.TrackFX_SetParamNormalized(new_track, rs5k_idx, 3, note / 127)
        r.TrackFX_SetParamNormalized(new_track, rs5k_idx, 4, note / 127)
        
        r.TrackFX_SetParamNormalized(new_track, rs5k_idx, 2, 0)
        r.TrackFX_SetParamNormalized(new_track, rs5k_idx, 11, 1)
        r.TrackFX_SetParamNormalized(new_track, rs5k_idx, 8, 0)
        
        r.TrackFX_SetOpen(new_track, rs5k_idx, false)
        
        local rs5k_guid = r.TrackFX_GetFXGUID(new_track, rs5k_idx)
        if rs5k_guid then
            r.GetSetMediaTrackInfo_String(new_track, "P_EXT:MPLRS5KMAN_CHILD_INSTR_FXGUID", rs5k_guid, true)
        end
        r.GetSetMediaTrackInfo_String(new_track, "P_EXT:MPLRS5KMAN_CHILD_ISRS5K", "1", true)
    end
    
    r.PreventUIRefresh(-1)
    r.TrackList_AdjustWindows(false)
    r.UpdateArrange()
    r.Undo_EndBlock("Create RS5K pad: " .. midi_note_to_name(note), -1)
    refresh_mpl_rs5k_manager()
    tkmb_stop_preview_after_insert()
    return true
end

function create_empty_rs5k_rack()
    r.Undo_BeginBlock()
    r.PreventUIRefresh(1)
    
    local track_idx = r.CountTracks(0)
    r.InsertTrackAtIndex(track_idx, true)
    local parent_track = r.GetTrack(0, track_idx)
    if not parent_track then
        r.PreventUIRefresh(-1)
        r.Undo_EndBlock("Create RS5K Rack", -1)
        return false
    end
    
    r.GetSetMediaTrackInfo_String(parent_track, "P_NAME", "RS5K Rack", true)
    r.SetMediaTrackInfo_Value(parent_track, "I_FOLDERDEPTH", 1)
    
    local _, parent_guid = r.GetSetMediaTrackInfo_String(parent_track, "GUID", "", false)
    r.GetSetMediaTrackInfo_String(parent_track, "P_EXT:MPLRS5KMAN_GUIDINTERNAL", parent_guid, true)
    r.GetSetMediaTrackInfo_String(parent_track, "P_EXT:MPLRS5KMAN_DRRACKSHIFT", "36", true)
    
    local parent_idx = r.GetMediaTrackInfo_Value(parent_track, "IP_TRACKNUMBER") - 1
    
    local midi_bus_idx = parent_idx + 1
    r.InsertTrackAtIndex(midi_bus_idx, false)
    local midi_bus = r.GetTrack(0, midi_bus_idx)
    if midi_bus then
        r.GetSetMediaTrackInfo_String(midi_bus, "P_NAME", "MIDI bus", true)
        r.SetMediaTrackInfo_Value(midi_bus, "I_RECMON", 1)
        r.SetMediaTrackInfo_Value(midi_bus, "I_RECARM", 1)
        r.SetMediaTrackInfo_Value(midi_bus, "I_RECMODE", 0)
        r.SetMediaTrackInfo_Value(midi_bus, "I_RECINPUT", 4096 + 0 + (63 << 5))
        r.GetSetMediaTrackInfo_String(midi_bus, "P_EXT:MPLRS5KMAN_VERSION", "4.14", true)
        r.GetSetMediaTrackInfo_String(midi_bus, "P_EXT:MPLRS5KMAN_MIDIBUS", "1", true)
        r.GetSetMediaTrackInfo_String(midi_bus, "P_EXT:MPLRS5KMAN_CHILD_PARENTGUID", parent_guid, true)
        r.SetMediaTrackInfo_Value(midi_bus, "I_FOLDERDEPTH", -1)
    end
    
    r.SetOnlyTrackSelected(parent_track)
    
    r.PreventUIRefresh(-1)
    r.TrackList_AdjustWindows(false)
    r.UpdateArrange()
    r.Undo_EndBlock("Create RS5K Rack", -1)
    return true
end

function find_track_by_guid(guid)
    if not guid or guid == "" then return nil end
    local wanted = guid:gsub("%p+", "")
    for i = 0, r.CountTracks(0) - 1 do
        local track = r.GetTrack(0, i)
        if track then
            local _, track_guid = r.GetSetMediaTrackInfo_String(track, "GUID", "", false)
            if track_guid and track_guid:gsub("%p+", "") == wanted then return track end
        end
    end
    return nil
end

-- Resolve the rack the RS5k manager is showing, the same way the manager itself does:
-- a device pinned with "stick to parent" wins, otherwise the selected track (or its parent).
function get_mpl_manager_parent_track()
    local _, stuck_guid = r.GetProjExtState(0, "MPLRS5KMAN", "STICKPARENTGUID")
    if stuck_guid and stuck_guid ~= "" then
        local track = find_track_by_guid(stuck_guid)
        if track then return track end
    end
    local sel = r.GetSelectedTrack(0, 0)
    if not sel then return nil end
    local parent, is_mpl_parent = get_mpl_rs5k_track_and_parent(sel)
    if is_mpl_parent then return parent end
    return nil
end

function get_mpl_selected_pad_note(parent_track)
    if not parent_track then return nil end
    local _, note_str = r.GetSetMediaTrackInfo_String(parent_track, "P_EXT:MPLRS5KMAN_LASTACTIVENOTE", "", false)
    local note = tonumber(note_str)
    if not note then return nil end
    note = math.floor(note)
    if note < 0 or note > 127 then return nil end
    return note
end

function load_sample_to_selected_mpl_pad(file_path, parent_track, note)
    if not (file_path and parent_track and note) then return false end
    local pad = find_pad_by_note(get_mpl_filled_pads(parent_track), note)
    if pad then
        return load_sample_to_rs5k_pad(file_path, pad.track, pad.fx_idx, nil)
    end
    return create_rs5k_pad_track(file_path, parent_track, note)
end

function render_rs5k_sampler_menu(file_path)
    local ext = file_path:match("%.([^%.]+)$")
    if not ext then return end
    ext = ext:lower()
    if ext == "mid" or ext == "midi" then return end

    if r.ImGui_MenuItem(ctx, "Add to new track with ReaSamplomatic5000") then
        insert_with_reasamplomatic(file_path)
    end
    if r.ImGui_MenuItem(ctx, "Replace or add sample on selected track") then
        replace_reasamplomatic_sample(file_path)
    end
    if r.ImGui_MenuItem(ctx, "Add to new track with Cartridge") then
        create_track_with_cartridge(file_path)
    end
    if r.ImGui_MenuItem(ctx, "Load sample to focused Cartridge") then
        load_sample_to_cartridge_focused(file_path)
    end

    local manager_parent = get_mpl_manager_parent_track()
    local selected_note = manager_parent and get_mpl_selected_pad_note(manager_parent)
    if selected_note then
        local label = "Load to selected RS5K Manager pad (" .. midi_note_to_name(selected_note) .. ")"
        if r.ImGui_MenuItem(ctx, label) then
            load_sample_to_selected_mpl_pad(file_path, manager_parent, selected_note)
        end
    end

    local track = r.GetSelectedTrack(0, 0)
    if track then
        local actual_track, is_mpl_parent = get_mpl_rs5k_track_and_parent(track)

        if is_mpl_parent then
            local filled_pads = get_mpl_filled_pads(actual_track)
            if r.ImGui_BeginMenu(ctx, "Load to RS5K Pad...") then
                if #filled_pads > 0 then
                    for _, pad in ipairs(filled_pads) do
                        local pad_label = midi_note_to_name(pad.note)
                        if pad.sample_name ~= "" then
                            pad_label = pad_label .. " - " .. pad.sample_name
                        end
                        if r.ImGui_MenuItem(ctx, pad_label) then
                            load_sample_to_rs5k_pad(file_path, pad.track, pad.fx_idx, nil)
                        end
                    end
                    r.ImGui_Separator(ctx)
                end
                for _, range in ipairs(RS5K_PAD_RANGES) do
                    local range_label = range.label
                    if r.ImGui_BeginMenu(ctx, range_label) then
                        for note = range.start_note, range.end_note do
                            local existing_pad = find_pad_by_note(filled_pads, note)
                            if not existing_pad then
                                if r.ImGui_MenuItem(ctx, midi_note_to_name(note)) then
                                    create_rs5k_pad_track(file_path, actual_track, note)
                                end
                            end
                        end
                        r.ImGui_EndMenu(ctx)
                    end
                end
                r.ImGui_EndMenu(ctx)
            end
            if #filled_pads > 0 then
                if r.ImGui_BeginMenu(ctx, "Delete RS5K Pad...") then
                    for _, pad in ipairs(filled_pads) do
                        local pad_label = midi_note_to_name(pad.note)
                        if pad.sample_name ~= "" then
                            pad_label = pad_label .. " - " .. pad.sample_name
                        end
                        if r.ImGui_MenuItem(ctx, pad_label) then
                            delete_rs5k_pad(pad)
                        end
                    end
                    r.ImGui_EndMenu(ctx)
                end
            end
        else
            local rs5k_instances = get_rs5k_instances_on_track(track)
            if #rs5k_instances > 0 then
                if r.ImGui_BeginMenu(ctx, "Load to RS5K Pad...") then
                    for _, inst in ipairs(rs5k_instances) do
                        local pad_label = inst.note_name
                        if inst.sample_name ~= "" then
                            pad_label = pad_label .. " - " .. inst.sample_name
                        end
                        if r.ImGui_MenuItem(ctx, pad_label) then
                            load_sample_to_rs5k_pad(file_path, track, inst.fx_idx, nil)
                        end
                    end
                    r.ImGui_Separator(ctx)
                    if r.ImGui_MenuItem(ctx, "+ Add new RS5K instance") then
                        local next_note = 36
                        if #rs5k_instances > 0 then
                            next_note = rs5k_instances[#rs5k_instances].note_start + 1
                            if next_note > 127 then next_note = 127 end
                        end
                        load_sample_to_rs5k_pad(file_path, track, nil, next_note)
                    end
                    r.ImGui_EndMenu(ctx)
                end
            else
                if r.ImGui_MenuItem(ctx, "Create RS5K pad (C2)") then
                    create_rs5k_pad_track(file_path, actual_track, 36)
                end
            end
        end
    end
    if r.ImGui_MenuItem(ctx, "Create empty RS5K Rack") then
        create_empty_rs5k_rack()
    end
    r.ImGui_Separator(ctx)
end

function get_audio_file_info(file_path)
    local source = r.PCM_Source_CreateFromFile(file_path)
    if not source then return nil end
    local sample_rate = r.GetMediaSourceSampleRate(source)
    local num_channels = r.GetMediaSourceNumChannels(source)
    local length = r.GetMediaSourceLength(source)
    return {
        sample_rate = sample_rate,
        num_channels = num_channels,
        length = length
    }
end

function get_audio_data()
    if use_cf_view and CF_Preview then
        local retval, pos = r.CF_Preview_GetValue(CF_Preview, "D_POSITION")
        local source = r.PCM_Source_CreateFromFile(playback.current_playing_file)
        if source then
            local samplerate = r.GetMediaSourceSampleRate(source)
            local samplebuffer = r.new_array(ui_settings.buffer_size * 2)
            r.PCM_Source_GetPeaks(source, samplerate, pos, 1, ui_settings.buffer_size, 0, samplebuffer)
            for i = 1, ui_settings.buffer_size do
                ui_settings.audio_buffer[i] = samplebuffer[i*2-1] or 0
            end
        end
    else
        if not preview_track then return end
        local item = r.GetTrackMediaItem(preview_track, 0)
        if not item then return end
        local take = r.GetActiveTake(item)
        if not take then return end
        local source = r.GetMediaItemTake_Source(take)
        if not source then return end
        local playpos = r.GetPlayPosition()
        local samplerate = r.GetMediaSourceSampleRate(source)
        local accessor = r.CreateTakeAudioAccessor(take)
        local samplebuffer = r.new_array(ui_settings.buffer_size * 2)
        r.GetAudioAccessorSamples(accessor, samplerate, 1, playpos, ui_settings.buffer_size, samplebuffer)
        for i = 1, ui_settings.buffer_size do
            ui_settings.audio_buffer[i] = samplebuffer[i*2-1] or 0
        end
        r.DestroyAudioAccessor(accessor)
    end
end

-- Flat view with folder headers (the "G" view mode). The renderer walks a row plan rather
-- than the file list itself: a plan entry is either a number - an index into the file list -
-- or a header table. files_to_display therefore stays exactly what it was, which matters
-- because the selection, the keyboard navigation and the file counter all index into it and
-- need to know nothing about headers.
tkmb_group = { key = nil, cache = nil, version = 0, dir_cache = {}, dir_location = nil }

-- Derived from full_path rather than read from the entry: the scan only stores the last
-- path segment in parent_folder, so two different "Kicks" folders would land under one
-- header. Deriving it here keeps the cache format - and 15k scanned files - untouched.
function tkmb_group.folder_of(path, location, memo)
    local dir = path:match("^(.*)[/\\][^/\\]*$") or ""
    -- Memoised per directory: a library of 15k files has a few hundred folders, and the
    -- normalising below is two gsubs - doing that per file rather than per folder was worth
    -- 128 ms on a location switch.
    if memo then
        local hit = memo[dir]
        if hit then return hit end
    end
    local out = dir
    if location and location ~= "" and #dir >= #location
        and dir:sub(1, #location):lower() == location:lower() then
        out = dir:sub(#location + 1)
    end
    out = (out:gsub("^[/\\]+", ""):gsub("\\", "/"))
    if memo then memo[dir] = out end
    return out
end

-- Folders start collapsed, so what is stored is which ones are open rather than which
-- ones are shut: a fresh location then costs nothing to remember, and the table only ever
-- holds the handful of folders actually being worked in.
function tkmb_group.is_collapsed(location, folder)
    local t = ui.folder_expanded
    return not (t and t[(location or "") .. "|" .. (folder or "")])
end

function tkmb_group.toggle(location, folder)
    ui.folder_expanded = ui.folder_expanded or {}
    local id = (location or "") .. "|" .. (folder or "")
    ui.folder_expanded[id] = (not ui.folder_expanded[id]) or nil
    tkmb_group.version = tkmb_group.version + 1
    save_options()
end

function tkmb_group.plan(files, location)
    -- Table identity alone will not do: presort_flat_files re-sorts in place, which leaves
    -- the identity untouched, so the sort and filter state go into the key as well.
    local key = tostring(files) .. "|" .. #files
        .. "|" .. tostring(search_filter.last_sort_column)
        .. "|" .. tostring(search_filter.last_sort_direction)
        .. "|" .. tostring(tkmb_shape.mode)
        .. "|" .. tostring(search_filter.search_term)
        .. "|" .. tostring(location)
        .. "|" .. tostring(tkmb_group.version)
    if tkmb_group.key == key and tkmb_group.cache then return tkmb_group.cache end

    -- Which folder a path belongs to never changes while the location does not, so it is
    -- cached across rebuilds rather than only within one. Typing in the search box rebuilds
    -- the plan on every keystroke, and this is what keeps that from costing anything.
    if tkmb_group.dir_location ~= location then
        tkmb_group.dir_location = location
        tkmb_group.dir_cache = {}
    end
    local pcache = tkmb_group.dir_cache
    local order, members, memo = {}, {}, {}
    for i = 1, #files do
        local f = files[i]
        if f and f.full_path then
            local folder = pcache[f.full_path]
            if not folder then
                folder = tkmb_group.folder_of(f.full_path, location, memo)
                pcache[f.full_path] = folder
            end
            local m = members[folder]
            if not m then
                m = {}
                members[folder] = m
                order[#order + 1] = folder
            end
            m[#m + 1] = i
        end
    end
    table.sort(order, function(a, b) return a:lower() < b:lower() end)

    -- Files sitting directly in the location carry an empty relative path; they read better
    -- under the location's own name than under a blank header.
    local root_label = (location or ""):match("([^/\\]+)[/\\]?$") or "/"
    local rows, file_to_row = {}, {}
    for _, folder in ipairs(order) do
        local m = members[folder]
        rows[#rows + 1] = { folder = folder, label = (folder == "" and root_label or folder), count = #m }
        if not tkmb_group.is_collapsed(location, folder) then
            for j = 1, #m do
                rows[#rows + 1] = m[j]
                file_to_row[m[j]] = #rows
            end
        end
    end
    tkmb_group.key = key
    tkmb_group.cache = { rows = rows, file_to_row = file_to_row }
    return tkmb_group.cache
end

-- Drawn as an ordinary table row on the ordinary row height: the clipper estimates its
-- scroll extent from a uniform row height, and a taller header makes scrolling jump.
function tkmb_group.draw_header(row, location)
    local collapsed = tkmb_group.is_collapsed(location, row.folder)
    r.ImGui_TableNextRow(ctx)
    if r.ImGui_TableSetBgColor and r.ImGui_TableBgTarget_RowBg0 then
        r.ImGui_TableSetBgColor(ctx, r.ImGui_TableBgTarget_RowBg0(),
            hsv_to_color(ui_settings.accent_hue, 0.35, 0.45, 0.45))
    end
    r.ImGui_TableNextColumn(ctx)
    local caret = collapsed and "> " or "v "
    local label = caret .. (row.label == "" and "/" or row.label) .. "   (" .. row.count .. ")"
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), hsv_to_color(ui_settings.accent_hue, 0.20, 1.0))
    if r.ImGui_Selectable(ctx, label .. "##tkgrp_" .. row.folder, false, r.ImGui_SelectableFlags_SpanAllColumns()) then
        tkmb_group.toggle(location, row.folder)
    end
    r.ImGui_PopStyleColor(ctx, 1)
    if r.ImGui_IsItemHovered(ctx) then
        r.ImGui_SetTooltip(ctx, row.label .. "   " .. row.count .. " files")
    end
end

-- Collections as tags. A collection already is a free-form label a file can
-- carry any number of, so instead of a third system next to the automatic
-- categories and the collections, the collections are shown as tags: a row of
-- chips above the file list. Click one to show only the files that carry it
-- (Ctrl+click to combine), right-click to tag or untag the selected files. The
-- chips of the file you are on are outlined. A file in Drums / Kick also counts
-- as tagged Drums. Requested on the forum.
tkmb_tags = {
    version = 0, built = -1,
    nodes = {}, by_path = {},
    active = {}, active_n = 0, active_sig = "",
    filter_key = nil, filter_cache = nil,
    count_key = nil, counts = {}, counted_frame = -10,
    MAX_ROWS = 3,
}

function tkmb_tags.key(group, sub, sub2)
    local key = group
    if sub and sub ~= "" then
        key = key .. "\1" .. sub
        if sub2 and sub2 ~= "" then key = key .. "\1" .. sub2 end
    end
    return key
end

function tkmb_tags.build()
    if tkmb_tags.built == tkmb_tags.version then return end
    tkmb_tags.built = tkmb_tags.version
    local ct = file_location.collections_tree or {}
    local by_path, group_used = {}, {}
    for _, it in ipairs(ct.items or {}) do
        if type(it.path) == "string" then
            local group = it.group or "Uncategorized"
            group_used[group] = true
            local set = by_path[it.path]
            if not set then set = {} by_path[it.path] = set end
            set[group] = true
            if it.subgroup and it.subgroup ~= "" then
                local k2 = group .. "\1" .. it.subgroup
                set[k2] = true
                if it.subgroup2 and it.subgroup2 ~= "" then set[k2 .. "\1" .. it.subgroup2] = true end
            end
        end
    end
    local nodes, names = {}, {}
    local function add(group, sub, sub2)
        local name = sub2 or sub or group
        nodes[#nodes + 1] = { key = tkmb_tags.key(group, sub, sub2), group = group, sub = sub, sub2 = sub2, name = name,
                              parent = sub2 and sub or (sub and group or nil),
                              path = group .. (sub and (" / " .. sub) or "") .. (sub2 and (" / " .. sub2) or "") }
        names[name] = (names[name] or 0) + 1
    end
    for _, group in ipairs(get_collections_groups()) do
        if group ~= "Uncategorized" or group_used[group] then
            add(group, nil, nil)
            for _, sub in ipairs(get_collections_subgroups(group)) do
                add(group, sub, nil)
                for _, sub2 in ipairs(get_collections_subgroups2(group, sub)) do
                    add(group, sub, sub2)
                end
            end
        end
    end
    -- Two subgroups called Kick in different groups get their parent in front.
    for _, node in ipairs(nodes) do
        node.label = (names[node.name] > 1 and node.parent) and (node.parent .. "/" .. node.name) or node.name
    end
    tkmb_tags.nodes, tkmb_tags.by_path = nodes, by_path
    local exists = {}
    for _, node in ipairs(nodes) do exists[node.key] = true end
    for key in pairs(tkmb_tags.active) do
        if not exists[key] then tkmb_tags.active[key] = nil end
    end
    tkmb_tags.update_sig()
end

function tkmb_tags.update_sig()
    local keys, n = {}, 0
    for key in pairs(tkmb_tags.active) do n = n + 1 keys[n] = key end
    table.sort(keys)
    tkmb_tags.active_n = n
    tkmb_tags.active_sig = table.concat(keys, "\2")
end

function tkmb_tags.clear_filter()
    tkmb_tags.active = {}
    tkmb_tags.update_sig()
end

function tkmb_tags.toggle(key, combine)
    if combine then
        tkmb_tags.active[key] = (not tkmb_tags.active[key]) or nil
    else
        local only_this = tkmb_tags.active[key] and tkmb_tags.active_n == 1
        tkmb_tags.active = {}
        if not only_this then tkmb_tags.active[key] = true end
    end
    tkmb_tags.update_sig()
    ui.scroll_to_top = true
end

-- Files on the list are counted per tag and, when tags are active, narrowed
-- down to the files that carry all of them. Both passes are cached on the list
-- they were made from.
function tkmb_tags.filter(files)
    if not ui_settings.show_tag_strip or ui.current_view_mode == "collections" then return files end
    tkmb_tags.build()
    local first = files[1] and files[1].full_path or ""
    local last = files[#files] and files[#files].full_path or ""
    local base = tostring(files) .. "\0" .. #files .. "\0" .. first .. "\0" .. last .. "\0" .. tkmb_tags.version
    if base ~= tkmb_tags.count_key then
        local counts = {}
        for index = 1, #files do
            local set = tkmb_tags.by_path[files[index].full_path]
            if set then
                for key in pairs(set) do counts[key] = (counts[key] or 0) + 1 end
            end
        end
        tkmb_tags.counts, tkmb_tags.count_key = counts, base
    end
    tkmb_tags.counted_frame = r.ImGui_GetFrameCount(ctx)
    if tkmb_tags.active_n == 0 then return files end
    local key = base .. "\0" .. tkmb_tags.active_sig
    if key == tkmb_tags.filter_key and tkmb_tags.filter_cache then return tkmb_tags.filter_cache end
    local kept = {}
    for index = 1, #files do
        local set = tkmb_tags.by_path[files[index].full_path]
        if set then
            local ok = true
            for active_key in pairs(tkmb_tags.active) do
                if not set[active_key] then ok = false break end
            end
            if ok then kept[#kept + 1] = files[index] end
        end
    end
    tkmb_tags.filter_key, tkmb_tags.filter_cache = key, kept
    return kept
end

-- The Collections filter in Tree view. The flat lists are narrowed in tkmb_tags.filter;
-- the tree draws from the folders on disk instead, so it asks per file (matches) and
-- per folder (tree_counts). The counts come from the collections themselves - every
-- path that passes the filter counts for each folder above it - so a folder is known
-- to hold a match without reading anything from disk, opened or not.
function tkmb_tags.tree_active()
    return ui_settings.show_tag_strip and ui.current_view_mode ~= "collections" and tkmb_tags.active_n > 0
end

function tkmb_tags.matches(set)
    if not set then return false end
    for active_key in pairs(tkmb_tags.active) do
        if not set[active_key] then return false end
    end
    return true
end

-- Matching files per folder (tkmb_treesearch.norm spelling), with the search term
-- applied the way the tree applies it: to the file name.
function tkmb_tags.tree_counts(search_lower)
    tkmb_tags.build()
    local key = tkmb_tags.version .. "\0" .. tkmb_tags.active_sig .. "\0" .. (search_lower or "")
        .. "\0" .. tostring(ui_settings.filter_audio) .. tostring(ui_settings.filter_midi)
        .. tostring(ui_settings.filter_video) .. tostring(ui_settings.filter_image)
    if tkmb_tags.tree_counts_key == key and tkmb_tags.tree_counts_cache then return tkmb_tags.tree_counts_cache end
    local counts = {}
    for stored, set in pairs(tkmb_tags.by_path) do
        if tkmb_tags.matches(set) then
            local name = stored:match("([^/\\]+)$") or stored
            local name_ok = is_file_visible(name)
            if name_ok and search_lower and search_lower ~= "" then
                name_ok = string.find(name:lower(), search_lower, 1, true) ~= nil
            end
            if name_ok then
                local dir = tkmb_treesearch.norm(stored):match("^(.*)/[^/]*$")
                while dir and dir ~= "" do
                    counts[dir] = (counts[dir] or 0) + 1
                    dir = dir:match("^(.*)/[^/]*$")
                end
            end
        end
    end
    tkmb_tags.tree_counts_key, tkmb_tags.tree_counts_cache = key, counts
    return counts
end

-- The collections a file is in, found by its path. A collection stores the path the
-- file had where it was added, and the tree builds its own from the folder names, so
-- the same file can arrive spelled differently (case, \ or /, a doubled separator).
-- The exact path is tried first; the spelling-proof lookup is only built once there
-- is a collection at all, and remembers every path it has normalised.
function tkmb_tags.set_for(path)
    tkmb_tags.build()
    if not path or path == "" then return nil end
    local set = tkmb_tags.by_path[path]
    if set or next(tkmb_tags.by_path) == nil then return set end
    if tkmb_tags.norm_built ~= tkmb_tags.version or not tkmb_tags.norm_index then
        local index = {}
        for stored, stored_set in pairs(tkmb_tags.by_path) do
            index[tkmb_tags.norm(stored)] = stored_set
        end
        tkmb_tags.norm_index, tkmb_tags.norm_built = index, tkmb_tags.version
    end
    local cache = tkmb_tags.norm_cache
    if not cache or tkmb_tags.norm_cache_n > 50000 then
        cache = {}
        tkmb_tags.norm_cache, tkmb_tags.norm_cache_n = cache, 0
    end
    local key = cache[path]
    if not key then
        key = tkmb_tags.norm(path)
        cache[path] = key
        tkmb_tags.norm_cache_n = tkmb_tags.norm_cache_n + 1
    end
    return tkmb_tags.norm_index[key]
end

function tkmb_tags.norm(path)
    return (path:lower():gsub("\\", "/"):gsub("/+", "/"))
end

-- One dot per collection group a file is in, in the group's own colour, for the tree.
-- Kept per set: the sets are rebuilt whenever a collection changes, so a stale entry
-- can never be found again.
tkmb_tags.dot_cache = setmetatable({}, { __mode = "k" })

function tkmb_tags.dots_for(path)
    local set = tkmb_tags.set_for(path)
    if not set then return nil end
    local dots = tkmb_tags.dot_cache[set]
    if dots then return dots end
    dots = {}
    local seen = {}
    for _, node in ipairs(tkmb_tags.nodes) do
        if set[node.key] and not seen[node.group] then
            seen[node.group] = true
            local color = get_collections_group_color(node.group) or hsv_to_color(ui_settings.accent_hue, 0.75, 0.70, 1.0)
            dots[#dots + 1] = math.floor(color) | 0xFF
        end
    end
    tkmb_tags.dot_cache[set] = dots
    return dots
end

-- Draws the dots after the name of the item just drawn, and names the collections
-- when the row is hovered. Returns true when the file is in a collection.
function tkmb_tags.draw_dots(path, label)
    local dots = tkmb_tags.dots_for(path)
    if not dots or #dots == 0 then return false end
    local min_x, min_y = r.ImGui_GetItemRectMin(ctx)
    local _, max_y = r.ImGui_GetItemRectMax(ctx)
    local text_w = r.ImGui_CalcTextSize(ctx, label)
    local radius = 3.5
    local step = radius * 2 + 3
    local x = min_x + text_w + 8 + radius
    local y = (min_y + max_y) * 0.5
    local dl = r.ImGui_GetWindowDrawList(ctx)
    local shown = math.min(#dots, 6)
    for index = 1, shown do
        r.ImGui_DrawList_AddCircleFilled(dl, x, y, radius, dots[index])
        x = x + step
    end
    if #dots > shown then
        r.ImGui_DrawList_AddText(dl, x - radius, y - r.ImGui_GetTextLineHeight(ctx) * 0.5,
            0xFFFFFFB0, "+" .. (#dots - shown))
    end
    if r.ImGui_IsItemHovered(ctx, r.ImGui_HoveredFlags_DelayNormal()) then
        r.ImGui_SetTooltip(ctx, "Collections: " .. tkmb_tags.names_for(path))
    end
    return true
end

-- The most specific tags of one file, for the row tooltip.
function tkmb_tags.names_for(path)
    local set = tkmb_tags.set_for(path)
    if not set then return "" end
    local out = {}
    for _, node in ipairs(tkmb_tags.nodes) do
        if set[node.key] then
            local deeper = false
            for key in pairs(set) do
                if #key > #node.key and key:sub(1, #node.key + 1) == node.key .. "\1" then deeper = true break end
            end
            if not deeper then out[#out + 1] = node.path end
        end
    end
    return table.concat(out, ", ")
end

-- What tagging acts on: the selection, or else the file you are on.
function tkmb_tags.targets()
    if #file_location.selected_files > 0 then return file_location.selected_files end
    local current = playback.current_playing_file
    if current and current ~= "" then return { current } end
    return {}
end

function tkmb_tags.menu(node)
    local targets = tkmb_tags.targets()
    r.ImGui_TextDisabled(ctx, node.path)
    r.ImGui_Separator(ctx)
    if r.ImGui_MenuItem(ctx, tkmb_tags.active[node.key] and "Stop filtering on this collection" or "Show only files in this collection") then
        tkmb_tags.toggle(node.key, false)
    end
    r.ImGui_Separator(ctx)
    if #targets == 0 then
        r.ImGui_TextDisabled(ctx, "Select files to add them")
        return
    end
    local tagged = 0
    for _, path in ipairs(targets) do
        local set = tkmb_tags.by_path[path]
        if set and set[node.key] then tagged = tagged + 1 end
    end
    local noun = #targets == 1 and "file" or string.format("%d files", #targets)
    if tagged < #targets and r.ImGui_MenuItem(ctx, "Add " .. noun .. " to \"" .. node.label .. "\"") then
        for _, path in ipairs(targets) do add_collections_item(path, node.group, node.sub, node.sub2) end
    end
    if tagged > 0 and r.ImGui_MenuItem(ctx, string.format("Remove %s from \"%s\"", tagged == 1 and "1 file" or (tagged .. " files"), node.label)) then
        for _, path in ipairs(targets) do remove_collections_item_by_path(path, node.group, node.sub, node.sub2) end
    end
end

function tkmb_tags.new_tag()
    local rv, name = r.GetUserInputs("New collection", 1, "Collection name:,extrawidth=160", "")
    if not rv then return end
    name = (name or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if name == "" or name == "Uncategorized" then return end
    local targets = tkmb_tags.targets()
    if #targets > 0 then
        for _, path in ipairs(targets) do add_collections_item(path, name, nil, nil) end
    else
        _ct_ensure_group_order(name)
        save_collections_tree()
    end
end

-- Colours are worked out opaque, against the window background the user set,
-- so the text colour can be chosen for what is really behind it: dark on a
-- light chip, light on a dark one, whatever the text brightness setting is.
-- A translucent chip would look different on every background and no single
-- text colour reads on all of them.
function tkmb_tags.mix(color, amount)
    local window = tkmb_tk.grey(ui_settings.window_bg_brightness or 0.12, 1.0)
    local out = 0xFF
    for shift = 8, 24, 8 do
        local bg = (window >> shift) & 0xFF
        local channel = (color >> shift) & 0xFF
        out = out | (math.floor(bg + (channel - bg) * amount + 0.5) << shift)
    end
    return out
end

function tkmb_tags.ink(color)
    local red, green, blue = (color >> 24) & 0xFF, (color >> 16) & 0xFF, (color >> 8) & 0xFF
    local luminance = (0.299 * red + 0.587 * green + 0.114 * blue) / 255
    return luminance > 0.55 and 0x141414FF or 0xF2F2F2FF
end

-- The selected folder button and view tab, drawn like a selected file in the tree:
-- the accent laid over the window background at the list's strength, with black or
-- white text, whichever reads. They used the full-strength accent with white text,
-- which looked different from the file list and was hard to read on light hues such
-- as green or yellow. Reported on the forum. Returns fill, hover, pressed, text.
function tkmb_tags.selected_colors()
    local accent = hsv_to_color(ui_settings.accent_hue, 1.0, 1.0)
    local fill = tkmb_tags.mix(accent, 0.62)
    return fill, tkmb_tags.mix(accent, 0.72), tkmb_tags.mix(accent, 0.5), tkmb_tags.ink(fill)
end

-- A button in the accent colour, the way the other action buttons are drawn.
function tkmb_tags.accent_button(label, small)
    local base = hsv_to_color(ui_settings.accent_hue, 0.75, 0.70, 1.0)
    local hover = hsv_to_color(ui_settings.accent_hue, 0.75, 0.85, 1.0)
    local press = hsv_to_color(ui_settings.accent_hue, 0.75, 0.55, 1.0)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), base)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), hover)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonActive(), press)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), tkmb_tags.ink(base))
    -- Not "small and SmallButton() or Button()": an unclicked SmallButton returns
    -- false, and the or would then draw a second, full-size button.
    local clicked
    if small then
        clicked = r.ImGui_SmallButton(ctx, label)
    else
        clicked = r.ImGui_Button(ctx, label)
    end
    r.ImGui_PopStyleColor(ctx, 4)
    return clicked
end

function tkmb_tags.chip(node, count, file_set)
    local base = get_collections_group_color(node.group) or hsv_to_color(ui_settings.accent_hue, 0.75, 0.70, 1.0)
    base = math.floor(base) | 0xFF
    local active = tkmb_tags.active[node.key]
    local bg = active and base or tkmb_tags.mix(base, 0.35)
    local hover = active and base or tkmb_tags.mix(base, 0.6)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), bg)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), hover)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonActive(), base)
    -- Hovered draws the hover colour, so the text follows that one then.
    local x, y = r.ImGui_GetCursorScreenPos(ctx)
    local label = count and (node.label .. "  " .. count) or node.label
    local w, h = r.ImGui_CalcTextSize(ctx, label)
    local mx, my = r.ImGui_GetMousePos(ctx)
    local _, pad_y = r.ImGui_GetStyleVar(ctx, r.ImGui_StyleVar_FramePadding())
    local under_mouse = mx >= x and mx <= x + w + 12 and my >= y and my <= y + h + pad_y * 2
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), tkmb_tags.ink(under_mouse and hover or bg))
    local clicked = r.ImGui_Button(ctx, label .. "##tag_" .. node.key)
    r.ImGui_PopStyleColor(ctx, 4)
    if file_set and file_set[node.key] then
        local x1, y1 = r.ImGui_GetItemRectMin(ctx)
        local x2, y2 = r.ImGui_GetItemRectMax(ctx)
        local window_bg = tkmb_tags.mix(0x000000FF, 0)
        r.ImGui_DrawList_AddRect(r.ImGui_GetWindowDrawList(ctx), x1 - 1, y1 - 1, x2 + 1, y2 + 1, tkmb_tags.ink(window_bg), 4, 0, 1.5)
    end
    if clicked then
        tkmb_tags.toggle(node.key, r.ImGui_IsKeyDown(ctx, r.ImGui_Mod_Ctrl()))
    end
    if r.ImGui_IsItemHovered(ctx, r.ImGui_HoveredFlags_DelayNormal()) then
        r.ImGui_SetTooltip(ctx, node.path .. "\nClick: show only this collection   Ctrl+Click: combine\nRight-click: add / remove the selected files")
    end
    if r.ImGui_BeginPopupContextItem(ctx, "##tagctx_" .. node.key) then
        tkmb_tags.menu(node)
        r.ImGui_EndPopup(ctx)
    end
end

function tkmb_tags.draw_strip()
    if not ui_settings.show_tag_strip then return end
    local mode = ui.current_view_mode
    if mode == "collections" or mode == "settings" or mode == "shortcuts" then return end
    tkmb_tags.build()
    local nodes = tkmb_tags.nodes
    local frame = r.ImGui_GetFrameCount(ctx)
    local counts = (frame - tkmb_tags.counted_frame <= 2) and tkmb_tags.counts or nil
    local file_set = tkmb_tags.by_path[playback.current_playing_file or ""]

    r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FrameRounding(), 4)
    r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FramePadding(), 6, 1)
    r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_ItemSpacing(), 4, 4)
    local open = ui_settings.tag_strip_open
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), 0x00000000)
    if r.ImGui_ArrowButton(ctx, "##tagstrip_toggle", open and r.ImGui_Dir_Down() or r.ImGui_Dir_Right()) then
        ui_settings.tag_strip_open = not open
        save_options()
    end
    r.ImGui_PopStyleColor(ctx, 1)
    r.ImGui_SameLine(ctx)
    r.ImGui_AlignTextToFramePadding(ctx)
    if tkmb_tags.active_n > 0 then
        local names = {}
        for _, node in ipairs(nodes) do
            if tkmb_tags.active[node.key] then names[#names + 1] = node.label end
        end
        r.ImGui_Text(ctx, "Collections: " .. table.concat(names, " + "))
        r.ImGui_SameLine(ctx)
        if tkmb_tags.accent_button("clear##tagstrip_clear", true) then tkmb_tags.clear_filter() end
        if not counts then
            r.ImGui_SameLine(ctx)
            r.ImGui_TextDisabled(ctx, "(tree: only the folders that hold them)")
        end
    else
        r.ImGui_TextDisabled(ctx, #nodes > 0 and "Collections" or "Collections - none yet: make one with +")
    end

    if open then
        local avail = r.ImGui_GetContentRegionAvail(ctx)
        local spacing = 4
        local pad = 12
        local x_used, rows, overflow = 0, 1, nil
        for index, node in ipairs(nodes) do
            local count = counts and counts[node.key] or nil
            local text = count and (node.label .. "  " .. count) or node.label
            local w = r.ImGui_CalcTextSize(ctx, text) + pad
            if x_used > 0 and x_used + spacing + w > avail - 60 then
                rows = rows + 1
                if rows > tkmb_tags.MAX_ROWS then overflow = index break end
                x_used = 0
            elseif x_used > 0 then
                r.ImGui_SameLine(ctx)
            end
            tkmb_tags.chip(node, count, file_set)
            x_used = x_used + w + spacing
        end
        if x_used > 0 then r.ImGui_SameLine(ctx) end
        if overflow then
            if tkmb_tags.accent_button(string.format("+%d more##tagstrip_more", #nodes - overflow + 1)) then
                r.ImGui_OpenPopup(ctx, "##tagstrip_overflow")
            end
            r.ImGui_SameLine(ctx)
            if r.ImGui_BeginPopup(ctx, "##tagstrip_overflow") then
                for index = overflow, #nodes do
                    local node = nodes[index]
                    local count = counts and counts[node.key]
                    if r.ImGui_Selectable(ctx, node.path .. (count and ("  (" .. count .. ")") or "") .. "##tagmore_" .. node.key, tkmb_tags.active[node.key] and true or false, r.ImGui_SelectableFlags_DontClosePopups()) then
                        tkmb_tags.toggle(node.key, r.ImGui_IsKeyDown(ctx, r.ImGui_Mod_Ctrl()))
                    end
                    if r.ImGui_BeginPopupContextItem(ctx, "##tagmorectx_" .. node.key) then
                        tkmb_tags.menu(node)
                        r.ImGui_EndPopup(ctx)
                    end
                end
                r.ImGui_EndPopup(ctx)
            end
        end
        if tkmb_tags.accent_button("+##tagstrip_new") then tkmb_tags.new_tag() end
        if r.ImGui_IsItemHovered(ctx) then
            r.ImGui_SetTooltip(ctx, "New collection.\nThe selected files go into it straight away.")
        end
    end
    r.ImGui_PopStyleVar(ctx, 3)
    r.ImGui_Separator(ctx)
end

function draw_file_list()
    if file_location.current_location ~= "" then
            tkmb_tags.draw_strip()
            -- The list's vertical scrollbar belongs to the table, not to this child:
            -- the table is built with TableFlags_ScrollY and a table scrollbar ignores
            -- WindowFlags_NoScrollbar entirely. Zeroing ScrollbarSize is what the rest of
            -- the script already uses for the folder pane, and it covers the child, the
            -- table and the horizontal bar in one go - scrolling itself keeps working.
            if ui_settings.hide_scrollbar then
                r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_ScrollbarSize(), 0)
            end
            local child_flags = r.ImGui_WindowFlags_HorizontalScrollbar() | r.ImGui_WindowFlags_NoBackground()
            if r.ImGui_BeginChild(ctx, "file_list", 0, 0, 1, child_flags) then
                r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_ItemSpacing(), 0, 8)
                r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowPadding(), 2, 8)
                local function folder_match_count(items, search_lower)
                    if search_lower == "" then return 1 end
                    local count = 0
                    for _, item in ipairs(items) do
                        if item.is_dir then
                            if item.search_match_term ~= search_lower then
                                if not item.children_loaded and item.path then
                                    item.items = read_directory_recursive(item.path, true)
                                    item.children_loaded = true
                                end
                                item.search_match_term = search_lower
                                item.search_match_count = folder_match_count(item.items or {}, search_lower)
                            end
                            count = count + (item.search_match_count or 0)
                        else
                            if is_file_visible(item.name) then
                                local name_lower = item.name_lower or string.lower(item.name)
                                if string.find(name_lower, search_lower, 1, true) then
                                    count = count + 1
                                end
                            end
                        end
                    end
                    return count
                end
                local function display_tree(items, path, parent_row)
                    local search_lower = search_filter.search_term ~= "" and string.lower(search_filter.search_term) or ""
                    -- Match counts per folder come from the location's file cache in
                    -- one pass per term. Only without a cache does the tree still read
                    -- every folder from disk to count them, the way it used to.
                    local tree_counts = search_lower ~= "" and tkmb_treesearch.counts_for(file_location.current_location, search_lower) or nil
                    -- With collections chosen in the Collections row, only their files
                    -- and the folders that hold them (see tkmb_tags.tree_counts).
                    local tag_counts = tkmb_tags.tree_active() and tkmb_tags.tree_counts(search_lower) or nil
                    for _, item in ipairs(items) do
                        local icon = item.is_dir and FOLDER_ICON or FILE_ICON
                        if item.is_dir then
                            local match_count
                            if tag_counts then
                                match_count = tag_counts[tkmb_treesearch.norm(item.path or (path .. sep .. item.name))] or 0
                            elseif tree_counts then
                                match_count = tree_counts[tkmb_treesearch.norm(item.path or (path .. sep .. item.name))] or 0
                            else
                                if search_lower ~= "" and not item.children_loaded and item.path then
                                    item.items = read_directory_recursive(item.path, true)
                                    item.children_loaded = true
                                end
                                match_count = folder_match_count(item.items or {}, search_lower)
                            end
                            if match_count > 0 then
                                local folder_path = item.path or (path .. sep .. item.name)
                                local label = icon .. " " .. item.name
                                if search_lower ~= "" or tag_counts then
                                    label = label .. "  (" .. match_count .. ")"
                                end
                                -- Collapse all (tkmb_tree.collapse_all) bumps tree_gen: new ids
                                -- start closed, deeper folders included. Generation 0 keeps
                                -- the id it always had, so an update opens nothing it closed.
                                local tree_gen = ui.tree_gen or 0
                                label = label .. (tree_gen > 0 and ("###tk_tree_" .. tree_gen .. "_") or "###tk_tree_") .. folder_path
                                if ui.reveal_tree_file then
                                    local target = ui.reveal_tree_file:lower():gsub("\\", "/")
                                    local folder = folder_path:lower():gsub("\\", "/"):gsub("/+$", "")
                                    if target:sub(1, #folder + 1) == folder .. "/" then
                                        r.ImGui_SetNextItemOpen(ctx, true, r.ImGui_Cond_Always())
                                    end
                                end
                                -- Left / Right / Enter from tkmb_tree.handle.
                                if ui.tree_set_open and ui.tree_set_open.path == folder_path then
                                    r.ImGui_SetNextItemOpen(ctx, ui.tree_set_open.open, r.ImGui_Cond_Always())
                                    ui.tree_set_open = nil
                                end
                                local is_cursor = tkmb_tree.cursor_dir() == folder_path
                                local tree_open = r.ImGui_TreeNode(ctx, label, is_cursor and r.ImGui_TreeNodeFlags_Selected() or r.ImGui_TreeNodeFlags_None())
                                local folder_row = #ui.tree_rows_fill + 1
                                ui.tree_rows_fill[folder_row] = { path = folder_path, is_dir = true, open = tree_open, parent = parent_row }
                                if r.ImGui_IsItemClicked(ctx, 0) then
                                    tkmb_tree.select_dir(folder_path, true)
                                end
                                if ui.tree_scroll_path == folder_path then
                                    if r.ImGui_SetScrollHereY then r.ImGui_SetScrollHereY(ctx, 0.5) end
                                    ui.tree_scroll_path = nil
                                end
                                if r.ImGui_BeginPopupContextItem(ctx, "tree_folder_context_" .. folder_path) then
                                    render_lufs_folder_context_menu(folder_path)
                                    if r.ImGui_MenuItem(ctx, "Collapse all folders", "Shift+Left") then
                                        tkmb_tree.collapse_all()
                                    end
                                    r.ImGui_Separator(ctx)
                                    if r.ImGui_MenuItem(ctx, "Add this folder to Folders list") then
                                        if not table.contains(file_location.locations, folder_path) then
                                            table.insert(file_location.locations, folder_path)
                                            save_locations()
                                        end
                                    end
                                    r.ImGui_EndPopup(ctx)
                                end
                                
                                if ui_settings.show_folder_add_buttons then
                                    r.ImGui_SameLine(ctx)

                                    local button_id = "##add_folder_" .. path .. sep .. item.name
                                    local button_size = 16
                                    local cursor_x, cursor_y = r.ImGui_GetCursorScreenPos(ctx)

                                    if r.ImGui_InvisibleButton(ctx, button_id, button_size, button_size) then
                                        if not table.contains(file_location.locations, folder_path) then
                                            table.insert(file_location.locations, folder_path)
                                            save_locations()
                                        end
                                    end

                                    if r.ImGui_IsItemHovered(ctx) then
                                        r.ImGui_SetTooltip(ctx, "Add this folder to Folders list")
                                    end

                                    local drawList = r.ImGui_GetWindowDrawList(ctx)
                                    local accent_color = hsv_to_color(ui_settings.accent_hue, 0.8, 0.9)
                                    local hover_color = hsv_to_color(ui_settings.accent_hue, 1.0, 1.0)
                                    local plus_color = r.ImGui_IsItemHovered(ctx) and hover_color or accent_color

                                    local center_x = cursor_x + button_size * 0.5
                                    local center_y = cursor_y + button_size * 0.5
                                    local plus_size = button_size * 0.4

                                    r.ImGui_DrawList_AddLine(drawList, center_x - plus_size, center_y, center_x + plus_size, center_y, plus_color, 2)
                                    r.ImGui_DrawList_AddLine(drawList, center_x, center_y - plus_size, center_x, center_y + plus_size, plus_color, 2)
                                end
                                
                                if tree_open then
                                    if not item.children_loaded then
                                        local sub_path = item.path or (path .. sep .. item.name)
                                        item.items = read_directory_recursive(sub_path, true)
                                        item.children_loaded = true
                                    end
                                    display_tree(item.items, path .. sep .. item.name, folder_row)
                                    r.ImGui_TreePop(ctx)
                                end
                            end
                        else
                            local show_file = is_file_visible(item.name)
                            local file_path = path .. sep .. item.name
                            if ui.reveal_tree_file and file_path:lower():gsub("\\", "/") == ui.reveal_tree_file:lower():gsub("\\", "/") then
                                show_file = true
                            end
                            if show_file and search_lower ~= "" then
                                local name_lower = string.lower(item.name)
                                -- Plain find: a search with ( or [ in it used to be read as
                                -- a pattern here, unlike everywhere else.
                                show_file = string.find(name_lower, search_lower, 1, true) ~= nil
                            end
                            if show_file and tag_counts then
                                show_file = tkmb_tags.matches(tkmb_tags.set_for(file_path))
                            end
                            if show_file then
                                ui.tree_rows_fill[#ui.tree_rows_fill + 1] = { path = file_path, name = item.name, is_dir = false, parent = parent_row }
                                -- With the cursor on a folder that folder is the one shown selected.
                                local tree_cursor_dir = tkmb_tree.cursor_dir()
                                local is_current_file = item.name == playback.selected_file and not tree_cursor_dir
                                local did_push_text = is_current_file
                                if did_push_text then
                                    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), 0xFFFFFFFF)
                                end
                                tkmb_sel.tree_fill[#tkmb_sel.tree_fill + 1] = file_path
                                local tree_ctrl = r.ImGui_IsKeyDown(ctx, r.ImGui_Mod_Ctrl())
                                local tree_shift = r.ImGui_IsKeyDown(ctx, r.ImGui_Mod_Shift())
                                local tree_alt = r.ImGui_IsKeyDown(ctx, r.ImGui_Mod_Alt())
                                local tree_clicked = r.ImGui_Selectable(ctx, icon .. " " .. item.name .. "##" .. file_path, is_current_file or is_file_selected(file_path))
                                -- A dot per collection the file is in, so favourites stand
                                -- out inside a folder. Requested on the forum.
                                tkmb_tags.draw_dots(file_path, icon .. " " .. item.name)
                                if tree_clicked and tree_alt and not tree_ctrl and not tree_shift then
                                    tkmb_sel.alt_insert(file_path)
                                    tree_clicked = false
                                elseif tree_clicked and (tree_ctrl or tree_shift) then
                                    tkmb_sel.modifier_click(file_path, tree_ctrl, tree_shift)
                                    tree_clicked = false
                                elseif tree_clicked then
                                    clear_file_selection()
                                    tkmb_sel.anchor = file_path
                                end
                                if tkmb_sel.double_clicked() then
                                    tkmb_sel.insert(file_path)
                                end
                                if tree_clicked then
                                    ui.tree_cursor_dir = nil
                                    if not playback.auto_play and playback.current_playing_file ~= file_path then
                                        if playback.playing_preview or playback.is_midi_playback or playback.is_video_playback then
                                            stop_playback()
                                        end
                                    end
                                    
                                    playback.selected_file = item.name
                                    playback.current_playing_file = file_path
                                    
                                    waveform.selection_active = false
                                    waveform.is_dragging = false
                                    waveform.selection_start = 0
                                    waveform.selection_end = 0
                                    waveform.monitor_sel_start = 0
                                    waveform.monitor_sel_end = 0
                                    waveform.normalized_sel_start = 0
                                    waveform.normalized_sel_end = 0
                                    waveform.monitor_file_path = ""
                                    waveform.play_cursor_position = 0 
                                    
                                    for i, file in ipairs(ui.visible_files) do
                                        if file.name == item.name and file.path == file_path then
                                            ui.selected_index = i
                                            break
                                        end
                                    end
                                    if playback.auto_play then
                                        play_media(file_path)
                                    end
                                end
                                if ui.reveal_tree_file and file_path:lower():gsub("\\", "/") == ui.reveal_tree_file:lower():gsub("\\", "/") then
                                    playback.selected_file = item.name
                                    playback.current_playing_file = file_path
                                    if r.ImGui_SetScrollHereY then
                                        r.ImGui_SetScrollHereY(ctx, 0.5)
                                    end
                                    ui.reveal_tree_file = nil
                                end
                                -- The arrow keys moved the selection: keep that file in the
                                -- middle of the tree, as the flat list does.
                                if ui.scroll_selected_file and file_path == playback.current_playing_file then
                                    if r.ImGui_SetScrollHereY then
                                        r.ImGui_SetScrollHereY(ctx, 0.5)
                                    end
                                    ui.scroll_selected_file = false
                                end

                                -- A clicked file keeps ImGui's focus after the click. This acts
                                -- only at the moment the focus arrives, not on every frame it
                                -- stays: done per frame, the clicked file took the selection
                                -- back from anything that moved it on - the arrow keys, Next,
                                -- auto progress - and played its own first transient again.
                                local tree_focus_arrived = false
                                if r.ImGui_IsItemFocused(ctx) then
                                    tree_focus_arrived = ui.tree_focus_path ~= file_path
                                    ui.tree_focus_path = file_path
                                end
                                if tree_focus_arrived then
                                    playback.selected_file = item.name
                                    playback.current_playing_file = file_path
                                    
                                    waveform.selection_active = false
                                    waveform.is_dragging = false
                                    waveform.selection_start = 0
                                    waveform.selection_end = 0
                                    waveform.monitor_sel_start = 0
                                    waveform.monitor_sel_end = 0
                                    waveform.normalized_sel_start = 0
                                    waveform.normalized_sel_end = 0
                                    waveform.monitor_file_path = ""
                                    waveform.play_cursor_position = 0
                                    
                                    for i, file in ipairs(ui.visible_files) do
                                        if file.name == item.name and file.path == file_path then
                                            ui.selected_index = i
                                            break
                                        end
                                    end
                                    
                                    if playback.auto_play and not r.ImGui_IsMouseDown(ctx, 0) then
                                        play_media(file_path)
                                    end
                                end
                                
                                if r.ImGui_BeginPopupContextItem(ctx, "tree_file_context_" .. item.name) then
                                    local insert_track = r.GetSelectedTrack(0, 0)
                                    local tree_targets = tkmb_sel.targets(file_path)
                                    tkmb_sel.insert_menu(file_path, tree_targets)
                                    render_lufs_context_menu(file_path, tree_targets, insert_track)

                                    tkmb_catfix.menu(tree_targets)
                                    r.ImGui_Separator(ctx)

                                    render_remove_from_collection_menu(file_path, #tree_targets > 1 and tree_targets or nil)

                                    render_rs5k_sampler_menu(file_path)

                                    r.ImGui_Text(ctx, "Add to Collection:")
                                    r.ImGui_Separator(ctx)
                                    render_add_to_collection_menu(file_path, #tree_targets > 1 and tree_targets or nil)
                                    
                                    r.ImGui_EndPopup(ctx)
                                end
                                
                                if did_push_text then
                                    r.ImGui_PopStyleColor(ctx)
                                end
                                handle_drag_drop(file_path)
                            end
                        end
                    end
                end
                if file_location.flat_view or (ui_settings.flatten_search_results and search_filter.search_term ~= "" and ui.current_view_mode ~= "collections" and ui.current_view_mode ~= "auto") then
                    local flat_files
                    if ui.current_view_mode == "collections" then
                        flat_files = search_filter.filtered_files
                    elseif ui.current_view_mode == "auto" then
                        if file_location.current_location ~= search_filter.cached_location or #search_filter.cached_flat_files == 0 then
                            local fetched = get_flat_file_list(file_location.current_location)
                            presort_flat_files(fetched)
                            search_filter.cached_flat_files = fetched
                            search_filter.cached_location = file_location.current_location
                        end
                        local base = search_filter.cached_flat_files
                        if ui.auto_selected_category ~= "All" then
                            local filter_key = ui.auto_selected_category .. "_" .. tostring(#base)
                            if filter_key == cached_cat_filter_key and #cached_cat_filter > 0 then
                                flat_files = cached_cat_filter
                            else
                                flat_files = {}
                                for _, file in ipairs(base) do
                                    local cat = category_cache[file.full_path]
                                    if not cat then
                                        local folder = file.full_path:match("(.+)[/\\]") or ""
                                        cat = categorizer.classify(file.name or "", folder)
                                        category_cache[file.full_path] = cat
                                    end
                                    if cat == ui.auto_selected_category then
                                        table.insert(flat_files, file)
                                    end
                                end
                                cached_cat_filter = flat_files
                                cached_cat_filter_key = filter_key
                            end
                        else
                            flat_files = base
                        end
                        if search_filter.search_term ~= "" then
                            local search_key = "a\0" .. tostring(search_filter.cached_location) .. "\0" .. tostring(ui.auto_selected_category) .. "\0" .. string.lower(search_filter.search_term) .. "\0" .. tostring(#flat_files)
                            if search_filter._search_render_key == search_key and search_filter._search_render_cache then
                                flat_files = search_filter._search_render_cache
                            else
                                local searched = tkmb_search.match(flat_files, search_filter.search_term,
                                    "a\0" .. tostring(search_filter.cached_location) .. "\0" .. tostring(ui.auto_selected_category))
                                flat_files = searched
                                search_filter._search_render_key = search_key
                                search_filter._search_render_cache = searched
                                search_filter.sorted_files = {}
                            end
                        end
                        search_filter.filtered_files = flat_files
                    else
                        if file_location.search_all then
                            if search_filter.cached_location ~= "\0ALL_LOCATIONS\0" then
                                flat_files = build_all_locations_flat_list()
                                presort_flat_files(flat_files)
                                search_filter.cached_flat_files = flat_files
                                search_filter.cached_location = "\0ALL_LOCATIONS\0"
                            else
                                flat_files = search_filter.cached_flat_files
                            end
                        elseif file_location.current_location ~= search_filter.cached_location or #search_filter.cached_flat_files == 0 then
                            flat_files = get_flat_file_list(file_location.current_location)
                            presort_flat_files(flat_files)
                            search_filter.cached_flat_files = flat_files
                            search_filter.cached_location = file_location.current_location
                        else
                            flat_files = search_filter.cached_flat_files
                        end
                        if search_filter.search_term ~= "" then
                            local search_key = "n\0" .. tostring(search_filter.cached_location) .. "\0" .. string.lower(search_filter.search_term) .. "\0" .. tostring(#flat_files)
                            if search_filter._search_render_key == search_key and search_filter._search_render_cache then
                                flat_files = search_filter._search_render_cache
                            else
                                local searched = tkmb_search.match(flat_files, search_filter.search_term,
                                    "n\0" .. tostring(search_filter.cached_location))
                                flat_files = searched
                                search_filter._search_render_key = search_key
                                search_filter._search_render_cache = searched
                                search_filter.sorted_files = {}
                            end
                        end
                        search_filter.filtered_files = flat_files
                    end

                    local table_flags = r.ImGui_TableFlags_Resizable() |
                                       r.ImGui_TableFlags_Sortable() |
                                       r.ImGui_TableFlags_RowBg() |
                                       r.ImGui_TableFlags_BordersOuter() |
                                       r.ImGui_TableFlags_BordersV() |
                                       r.ImGui_TableFlags_ScrollY()

                    local compact = ui_settings.compact_view
                    if compact then
                        table_flags = r.ImGui_TableFlags_RowBg() | r.ImGui_TableFlags_ScrollY()
                    end

                    local function format_compact_tags(file, meta)
                        local vc = ui_settings.visible_columns
                        local parts = {}
                        local function add(v) if v and v ~= "" and v ~= "--" then parts[#parts+1] = v end end
                        if vc.type then add(meta.type) end
                        if vc.size then add(meta.size) end
                        if vc.duration then add(meta.duration) end
                        if vc.sample_rate then add(meta.sample_rate) end
                        if vc.channels then add(meta.channels) end
                        if vc.bpm then add(meta.bpm) end
                        if vc.lufs then
                            local lufs_text = format_lufs_value(file.full_path)
                            if lufs_text ~= "--" then add(lufs_text .. " LUFS") end
                        end
                        if vc.key then add(meta.key) end
                        if vc.artist then add(meta.artist) end
                        if vc.album then add(meta.album) end
                        if vc.title then add(meta.title) end
                        if vc.year then add(meta.year) end
                        if vc.genre then add(meta.genre) end
                        if vc.date then add(meta.date) end
                        return table.concat(parts, " - ")
                    end
                    
                    local header_bg_color = tkmb_tk.grey(ui_settings.window_bg_brightness * 0.8, 1.0)
                    
                    local row_bg_1 = tkmb_tk.grey(ui_settings.window_bg_brightness * 0.95, 1.0)
                    local row_bg_2 = tkmb_tk.grey(ui_settings.window_bg_brightness * 1.05, 1.0)
                    
                    local accent_color = hsv_to_color(ui_settings.accent_hue, 1.0, 1.0, 0.62)
                    local accent_hover_color = r.ImGui_ColorConvertDouble4ToU32(0.34, 0.34, 0.34, 0.55)
                    local accent_active_color = hsv_to_color(ui_settings.accent_hue, 1.0, 0.85, 0.78)
                    
                    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_TableHeaderBg(), header_bg_color)
                    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_TableRowBg(), row_bg_1)
                    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_TableRowBgAlt(), row_bg_2)
                    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Header(), accent_color)
                    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_HeaderHovered(), accent_hover_color)
                    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_HeaderActive(), accent_active_color)
                    if r.ImGui_Col_NavCursor then
                        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_NavCursor(), 0)
                    elseif r.ImGui_Col_NavHighlight then
                        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_NavHighlight(), 0)
                    end
                    
                    r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_CellPadding(), 4, 4)  
                    
                    local table_id = "files_table##" .. (file_location.current_location or "") .. "_r" .. tostring(table_reset_id)
                    local col_count = compact and 1 or get_visible_column_count()
                    if r.ImGui_BeginTable(ctx, table_id, col_count, table_flags) then
                        local S = r.ImGui_TableColumnFlags_WidthStretch()
                        local F = r.ImGui_TableColumnFlags_WidthFixed()
                        local fit = table_columns_fitted
                        if compact then
                            r.ImGui_TableSetupColumn(ctx, "Name", S, 0)
                        else
                        if ui_settings.visible_columns.name then
                            r.ImGui_TableSetupColumn(ctx, "Name", S, fit and 4.0 or 0)
                        end
                        if ui_settings.visible_columns.wave then
                            r.ImGui_TableSetupColumn(ctx, "Wave", fit and S or F, fit and 2.0 or 140)
                        end
                        if ui_settings.visible_columns.category then
                            r.ImGui_TableSetupColumn(ctx, "Cat", fit and S or F, fit and 1.0 or 55)
                        end
                        if ui_settings.visible_columns.type then
                            r.ImGui_TableSetupColumn(ctx, "Type", fit and S or F, fit and 0.8 or 50)
                        end
                        if ui_settings.visible_columns.size then
                            r.ImGui_TableSetupColumn(ctx, "Size", fit and S or F, fit and 1.0 or 70)
                        end
                        if ui_settings.visible_columns.duration then
                            r.ImGui_TableSetupColumn(ctx, "Duration", fit and S or F, fit and 1.0 or 60)
                        end
                        if ui_settings.visible_columns.sample_rate then
                            r.ImGui_TableSetupColumn(ctx, "SR", fit and S or F, fit and 0.8 or 50)
                        end
                        if ui_settings.visible_columns.channels then
                            r.ImGui_TableSetupColumn(ctx, "Ch", fit and S or F, fit and 0.6 or 50)
                        end
                        if ui_settings.visible_columns.bpm then
                            r.ImGui_TableSetupColumn(ctx, "BPM", fit and S or F, fit and 0.8 or 50)
                        end
                        if ui_settings.visible_columns.lufs then
                            r.ImGui_TableSetupColumn(ctx, "LUFS", fit and S or F, fit and 0.8 or 55)
                        end
                        if ui_settings.visible_columns.key then
                            r.ImGui_TableSetupColumn(ctx, "Key", fit and S or F, fit and 0.6 or 40)
                        end
                        if ui_settings.visible_columns.artist then
                            r.ImGui_TableSetupColumn(ctx, "Artist", fit and S or F, fit and 1.8 or 100)
                        end
                        if ui_settings.visible_columns.album then
                            r.ImGui_TableSetupColumn(ctx, "Album", fit and S or F, fit and 1.8 or 100)
                        end
                        if ui_settings.visible_columns.title then
                            r.ImGui_TableSetupColumn(ctx, "Title", fit and S or F, fit and 2.5 or 150)
                        end
                        if ui_settings.visible_columns.track then
                            r.ImGui_TableSetupColumn(ctx, "Track", fit and S or F, fit and 0.6 or 50)
                        end
                        if ui_settings.visible_columns.year then
                            r.ImGui_TableSetupColumn(ctx, "Year", fit and S or F, fit and 0.6 or 50)
                        end
                        if ui_settings.visible_columns.genre then
                            r.ImGui_TableSetupColumn(ctx, "Genre", fit and S or F, fit and 1.2 or 80)
                        end
                        if ui_settings.visible_columns.comment then
                            r.ImGui_TableSetupColumn(ctx, "Comment", fit and S or F, fit and 2.5 or 150)
                        end
                        if ui_settings.visible_columns.composer then
                            r.ImGui_TableSetupColumn(ctx, "Composer", fit and S or F, fit and 1.8 or 100)
                        end
                        if ui_settings.visible_columns.publisher then
                            r.ImGui_TableSetupColumn(ctx, "Publisher", fit and S or F, fit and 1.8 or 100)
                        end
                        if ui_settings.visible_columns.timesignature then
                            r.ImGui_TableSetupColumn(ctx, "Time Sig", fit and S or F, fit and 1.0 or 60)
                        end
                        if ui_settings.visible_columns.bitrate then
                            r.ImGui_TableSetupColumn(ctx, "Bitrate", fit and S or F, fit and 1.0 or 60)
                        end
                        if ui_settings.visible_columns.bitspersample then
                            r.ImGui_TableSetupColumn(ctx, "Bit Depth", fit and S or F, fit and 1.0 or 70)
                        end
                        if ui_settings.visible_columns.encoder then
                            r.ImGui_TableSetupColumn(ctx, "Encoder", fit and S or F, fit and 1.8 or 100)
                        end
                        if ui_settings.visible_columns.copyright then
                            r.ImGui_TableSetupColumn(ctx, "Copyright", fit and S or F, fit and 2.5 or 150)
                        end
                        if ui_settings.visible_columns.desc then
                            r.ImGui_TableSetupColumn(ctx, "Description", fit and S or F, fit and 2.5 or 150)
                        end
                        if ui_settings.visible_columns.originator then
                            r.ImGui_TableSetupColumn(ctx, "Originator", fit and S or F, fit and 1.8 or 100)
                        end
                        if ui_settings.visible_columns.originatorref then
                            r.ImGui_TableSetupColumn(ctx, "Orig Ref", fit and S or F, fit and 1.8 or 100)
                        end
                        if ui_settings.visible_columns.date then
                            r.ImGui_TableSetupColumn(ctx, "Date", fit and S or F, fit and 1.2 or 80)
                        end
                        if ui_settings.visible_columns.time then
                            r.ImGui_TableSetupColumn(ctx, "Time", fit and S or F, fit and 1.2 or 80)
                        end
                        if ui_settings.visible_columns.umid then
                            r.ImGui_TableSetupColumn(ctx, "UMID", fit and S or F, fit and 3.5 or 200)
                        end
                        end
                        if not compact then
                            r.ImGui_TableSetupScrollFreeze(ctx, 0, 1)
                            r.ImGui_TableHeadersRow(ctx)
                        end
                        
                        if search_filter.remembered_sort_column >= 0 and r.ImGui_TableSetColumnSortDirection then
                            r.ImGui_TableSetColumnSortDirection(ctx, search_filter.remembered_sort_column, search_filter.remembered_sort_direction, false)
                            search_filter.remembered_sort_column = -1
                            search_filter.remembered_sort_direction = 0
                        end
                        
                        if r.ImGui_BeginPopupContextItem(ctx, "##table_header_context") then
                            if r.ImGui_MenuItem(ctx, "Fit All Columns to Window") then
                                table_columns_fitted = true
                                table_reset_id = table_reset_id + 1
                                clear_sort_cache()
                            end
                            if r.ImGui_MenuItem(ctx, "Reset to Default Widths") then
                                table_columns_fitted = false
                                table_reset_id = table_reset_id + 1
                                clear_sort_cache()
                            end
                            r.ImGui_EndPopup(ctx)
                        end
                        
                        if r.ImGui_TableNeedSort and r.ImGui_TableGetColumnSortSpecs then
                            local need_sort, has_specs = r.ImGui_TableNeedSort(ctx)
                            if need_sort and has_specs then
                                if search_filter._presorted then
                                    search_filter._presorted = false
                                else
                                local sort_specs_list = {}
                                local id = 0
                                while true do
                                    local rv, column_index, col_user_id, sort_direction = r.ImGui_TableGetColumnSortSpecs(ctx, id)
                                    if not rv then break end
                                    sort_specs_list[#sort_specs_list + 1] = {
                                        column_index = column_index,
                                        sort_direction = sort_direction
                                    }
                                    id = id + 1
                                end
                                
                                if #sort_specs_list > 0 then
                                    local spec = sort_specs_list[1]
                                    local column_index = spec.column_index
                                    local sort_direction = spec.sort_direction
                                    
                                    if #search_filter.sorted_files > 0 and search_filter.last_sort_column == -1 then
                                        search_filter.last_sort_column = column_index
                                        search_filter.last_sort_direction = sort_direction
                                    elseif column_index ~= search_filter.last_sort_column or 
                                       sort_direction ~= search_filter.last_sort_direction then
                                        
                                        search_filter.last_sort_column = column_index
                                        search_filter.last_sort_direction = sort_direction
                                        
                                        search_filter.sorted_files = {}
                                        for i, file in ipairs(search_filter.filtered_files) do
                                            search_filter.sorted_files[i] = file
                                        end
                                        
                                        local col_name = get_column_name_by_index(column_index)
                                        if col_name == "name" then
                                            local sort_keys = {}
                                            for i, file in ipairs(search_filter.sorted_files) do
                                                sort_keys[file] = file.name_lower or file.name:lower()
                                            end
                                            local desc = sort_direction == r.ImGui_SortDirection_Descending()
                                            table.sort(search_filter.sorted_files, function(a, b)
                                                local ka, kb = sort_keys[a], sort_keys[b]
                                                if ka ~= kb then
                                                    if desc then return ka > kb else return ka < kb end
                                                end
                                                return false
                                            end)
                                        else
                                        table.sort(search_filter.sorted_files, function(a, b)
                                            local val_a, val_b
                                            
                                            if col_name == "name" then
                                                val_a = (a.name or ""):lower()
                                                val_b = (b.name or ""):lower()
                                            elseif col_name == "category" then
                                                local folder_a = a.full_path:match("(.+)[/\\]") or ""
                                                local folder_b = b.full_path:match("(.+)[/\\]") or ""
                                                if not category_cache[a.full_path] then
                                                    category_cache[a.full_path] = categorizer.classify(a.name or "", folder_a)
                                                end
                                                if not category_cache[b.full_path] then
                                                    category_cache[b.full_path] = categorizer.classify(b.name or "", folder_b)
                                                end
                                                val_a = category_cache[a.full_path]
                                                val_b = category_cache[b.full_path]
                                            else
                                                local meta_a = cached_metadata[a.full_path] or {}
                                                local meta_b = cached_metadata[b.full_path] or {}
                                                if col_name == "type" then
                                                    val_a = (meta_a.type or ""):lower()
                                                    val_b = (meta_b.type or ""):lower()
                                                elseif col_name == "size" then
                                                    val_a = meta_a.size_bytes or 0
                                                    val_b = meta_b.size_bytes or 0
                                                elseif col_name == "duration" then
                                                    val_a = meta_a.duration_seconds or 0
                                                    val_b = meta_b.duration_seconds or 0
                                                elseif col_name == "sample_rate" then
                                                    val_a = meta_a.sample_rate_hz or 0
                                                    val_b = meta_b.sample_rate_hz or 0
                                                elseif col_name == "channels" then
                                                    val_a = meta_a.channels_num or 0
                                                    val_b = meta_b.channels_num or 0
                                                elseif col_name == "bpm" then
                                                    val_a = meta_a.bpm_num or 0
                                                    val_b = meta_b.bpm_num or 0
                                                elseif col_name == "lufs" then
                                                    val_a = get_lufs_sort_value(a.full_path)
                                                    val_b = get_lufs_sort_value(b.full_path)
                                                elseif col_name == "key" then
                                                    val_a = (meta_a.key or ""):lower()
                                                    val_b = (meta_b.key or ""):lower()
                                                elseif col_name == "bitrate" then
                                                    val_a = meta_a.bitrate_num or 0
                                                    val_b = meta_b.bitrate_num or 0
                                                elseif col_name == "bitspersample" then
                                                    val_a = meta_a.bitspersample_num or 0
                                                    val_b = meta_b.bitspersample_num or 0
                                                else
                                                    val_a = (meta_a[col_name] or ""):lower()
                                                    val_b = (meta_b[col_name] or ""):lower()
                                                end
                                            end
                                            
                                            if val_a ~= val_b then
                                                if sort_direction == r.ImGui_SortDirection_Descending() then
                                                    return val_a > val_b
                                                else
                                                    return val_a < val_b
                                                end
                                            end
                                            
                                            return false
                                        end)
                                        end
                                    end
                                end
                                end
                            end
                        end
                        
                        -- Sort order from the sorted list, membership from the
                        -- filtered one, then the loops / one-shots filter. Doing
                        -- this here rather than only where filtered_files is
                        -- built is what makes a filter survive a restart:
                        -- presort_flat_files fills the sorted list from the raw
                        -- scan when a location first loads, and that used to win.
                        local files_to_display = tkmb_display.list(search_filter.sorted_files, search_filter.filtered_files)
                        files_to_display = tkmb_shape.filter(files_to_display)
                        files_to_display = tkmb_tags.filter(files_to_display)
                        ui.visible_files = files_to_display
                        
                        if ui.scroll_to_top then
                            r.ImGui_SetScrollY(ctx, 0)
                            ui.scroll_to_top = false
                        end
                        local row_h = r.ImGui_GetTextLineHeight(ctx)
                        local group_plan = (ui_settings.group_by_folder and not ui_settings.compact_view)
                            and tkmb_group.plan(files_to_display, file_location.current_location) or nil
                        scroll_selected_file_into_view(row_h, files_to_display, group_plan)
                        
                        local clipper_valid = ui.list_clipper and r.ImGui_ValidatePtr(ui.list_clipper, 'ImGui_ListClipper*')
                        if not clipper_valid then
                            ui.list_clipper = r.ImGui_CreateListClipper(ctx)
                        end
                        
                        local total_items = group_plan and #group_plan.rows or #files_to_display
                        tkmb_sel.list, tkmb_sel.plan = files_to_display, group_plan
                        r.ImGui_ListClipper_Begin(ui.list_clipper, total_items)
                        
                        while r.ImGui_ListClipper_Step(ui.list_clipper) do
                            local display_start, display_end = r.ImGui_ListClipper_GetDisplayRange(ui.list_clipper)

                            if not display_start or not display_end then
                                break
                            end
                            tkmb_peaks.note_scroll(r.ImGui_GetScrollY and r.ImGui_GetScrollY(ctx) or 0)
                            
                            for i = display_start + 1, display_end do
                                local file
                                if group_plan then
                                    -- A plan entry is either a header table or an index into
                                    -- files_to_display, so everything below this point still
                                    -- sees exactly the file it always saw.
                                    local row = group_plan.rows[i]
                                    if type(row) == "table" then
                                        tkmb_group.draw_header(row, file_location.current_location)
                                        goto continue
                                    end
                                    file = row and files_to_display[row] or nil
                                else
                                    file = files_to_display[i]
                                end
                                if not file then
                                    goto continue
                                end
                                local icon = FILE_ICON
                                
                                local ext = file.ext or string.lower(string.match(file.full_path, "%.([^%.]+)$") or "")
                                local video_exts = {mp4=true, mov=true, avi=true, wmv=true, mkv=true, mpg=true, mpeg=true, flv=true, webm=true, m4v=true}
                                
                                local metadata = cached_metadata[file.full_path]
                                if not metadata then
                                    if video_exts[ext] then
                                        metadata = {
                                            duration = "--",
                                            duration_val = 0,
                                            sample_rate = "--",
                                            sample_rate_val = 0,
                                            channels = "--",
                                            channels_val = 0,
                                            bit_depth = "--",
                                            bit_depth_val = 0,
                                            bitrate = "--",
                                            bitrate_val = 0,
                                            artist = "",
                                            album = "",
                                            date = "",
                                            genre = "",
                                            comment = "",
                                            track_number = "",
                                            track_number_val = 0,
                                            bpm = "--",
                                            bpm_val = 0,
                                            key = "--",
                                            time_signature = "",
                                            composer = "",
                                            publisher = "",
                                            encoded_by = "",
                                            copyright = "",
                                            url = "",
                                            isrc = "",
                                            description = "",
                                            originator = "",
                                            originator_ref = "",
                                            time_reference = "",
                                            time_reference_val = 0,
                                            coding_history = ""
                                        }
                                    else
                                        metadata = get_file_metadata(file.full_path)
                                        cached_metadata[file.full_path] = metadata
                                    end
                                end
                                
                                local display_name = file.name 
                                local is_multi_selected = is_file_selected(file.full_path)
                                local is_single_selected = file.full_path == playback.current_playing_file
                                r.ImGui_TableNextRow(ctx)
                                if is_single_selected and r.ImGui_TableSetBgColor and r.ImGui_TableBgTarget_RowBg0 then
                                    r.ImGui_TableSetBgColor(ctx, r.ImGui_TableBgTarget_RowBg0(), hsv_to_color(ui_settings.accent_hue, 0.65, 0.45, 0.55))
                                end
                                r.ImGui_TableNextColumn(ctx)
                                
                                local did_push_text = (is_single_selected or is_multi_selected)
                                if did_push_text then
                                    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), 0xFFFFFFFF)
                                end
                                
                                if r.ImGui_Selectable(ctx, icon .. " " .. display_name .. "##" .. file.full_path, is_single_selected or is_multi_selected, r.ImGui_SelectableFlags_SpanAllColumns()) then
                                    local ctrl_pressed = r.ImGui_IsKeyDown(ctx, r.ImGui_Mod_Ctrl())
                                    local shift_pressed = r.ImGui_IsKeyDown(ctx, r.ImGui_Mod_Shift())
                                    local alt_pressed = r.ImGui_IsKeyDown(ctx, r.ImGui_Mod_Alt())

                                    if alt_pressed and not ctrl_pressed and not shift_pressed then
                                        tkmb_sel.alt_insert(file.full_path)
                                    elseif shift_pressed or ctrl_pressed then
                                        tkmb_sel.modifier_click(file.full_path, ctrl_pressed, shift_pressed)
                                        file_location.last_selected_index = i
                                    else
                                        clear_file_selection()
                                        tkmb_sel.anchor = file.full_path

                                        if not playback.auto_play and playback.current_playing_file ~= file.full_path then
                                            if playback.playing_preview or playback.is_midi_playback or playback.is_video_playback then
                                                stop_playback()
                                            end
                                        end

                                        playback.selected_file = file.name
                                        playback.current_playing_file = file.full_path
                                        file_location.last_selected_index = i

                                        waveform.selection_active = false
                                        waveform.is_dragging = false
                                        waveform.selection_start = 0
                                        waveform.selection_end = 0
                                        waveform.monitor_sel_start = 0
                                        waveform.monitor_sel_end = 0
                                        waveform.normalized_sel_start = 0
                                        waveform.normalized_sel_end = 0
                                        waveform.monitor_file_path = ""
                                        waveform.play_cursor_position = 0

                                        if playback.auto_play then
                                            play_media(file.full_path)
                                        end
                                    end
                                end
                                
                                if tkmb_sel.double_clicked() then
                                    tkmb_sel.insert(file.full_path)
                                end

                                if ui.scroll_selected_file and ui.scroll_target_index == i and r.ImGui_SetScrollHereY then
                                    r.ImGui_SetScrollHereY(ctx, 0.5)
                                    ui.scroll_selected_file = false
                                end

                                if r.ImGui_IsItemHovered(ctx, r.ImGui_HoveredFlags_DelayNormal()) then
                                    if r.ImGui_BeginTooltip(ctx) then
                                        r.ImGui_PushFont(ctx, small_font, small_font_size)
                                        if is_audio_media_file(file.full_path) then
                                            local kind, why = tkmb_shape.classify(file.full_path, file.name, file.parent_folder,
                                                metadata.duration_seconds, metadata.bpm_num)
                                            local label = (kind == "loop" and "Loop") or (kind == "oneshot" and "One-shot") or "Unclear"
                                            r.ImGui_Text(ctx, label .. " - " .. tostring(why))
                                            r.ImGui_Separator(ctx)
                                        end
                                        local row_tags = tkmb_tags.names_for(file.full_path)
                                        if row_tags ~= "" then
                                            r.ImGui_Text(ctx, "Collections: " .. row_tags)
                                            r.ImGui_Separator(ctx)
                                        end
                                        r.ImGui_Text(ctx, ui_settings.double_click_insert and "Double-Click / Alt+Click: Insert at Edit Cursor" or "Alt+Click: Insert at Edit Cursor")
                                        r.ImGui_Text(ctx, "Shift+Click: Select Range   Ctrl+Click: Toggle   Ctrl+A: All")
                                        r.ImGui_Text(ctx, "Right-Click: Context Menu")
                                        r.ImGui_PopFont(ctx)
                                        r.ImGui_EndTooltip(ctx)
                                    end
                                end

                                if r.ImGui_BeginPopupContextItem(ctx, "file_context_" .. tostring(i)) then
                                    local files_to_process = tkmb_sel.targets(file.full_path)

                                    if #files_to_process > 1 then
                                        r.ImGui_Text(ctx, string.format("%d files selected", #files_to_process))
                                        r.ImGui_Separator(ctx)
                                    end
                                    
                                    local insert_track = r.GetSelectedTrack(0, 0)
                                    tkmb_sel.insert_menu(file.full_path, files_to_process)

                                    render_lufs_context_menu(file.full_path, files_to_process, insert_track)

                                    tkmb_catfix.menu(files_to_process)
                                    r.ImGui_Separator(ctx)

                                    render_remove_from_collection_menu(file.full_path, files_to_process)

                                    render_rs5k_sampler_menu(file.full_path)

                                    r.ImGui_Text(ctx, "Add to Collection:")
                                    r.ImGui_Separator(ctx)
                                    render_add_to_collection_menu(file.full_path, files_to_process)
                                    
                                    r.ImGui_EndPopup(ctx)
                                end
                                
                                if did_push_text then
                                    r.ImGui_PopStyleColor(ctx)
                                end
                                handle_drag_drop(file.full_path)
                                if compact then
                                    local tag_str = format_compact_tags(file, metadata or {})
                                    if tag_str ~= "" then
                                        r.ImGui_Indent(ctx, 18)
                                        r.ImGui_PushFont(ctx, small_font, small_font_size)
                                        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), 0xAAAAAAFF)
                                        r.ImGui_Text(ctx, tag_str)
                                        r.ImGui_PopStyleColor(ctx)
                                        r.ImGui_PopFont(ctx)
                                        r.ImGui_Unindent(ctx, 18)
                                    end
                                    goto continue
                                end
                                if ui_settings.visible_columns.wave then
                                    r.ImGui_TableNextColumn(ctx)
                                    tkmb_peaks.draw_cell(ctx, file.full_path, is_audio_media_file(file.full_path),
                                        hsv_to_color(ui_settings.accent_hue, 0.45, 0.95, 0.85))
                                end
                                if ui_settings.visible_columns.category then
                                    r.ImGui_TableNextColumn(ctx)
                                    local cat = category_cache[file.full_path]
                                    if not cat then
                                        local folder = file.full_path:match("(.+)[/\\]") or ""
                                        cat = categorizer.classify(file.name or "", folder)
                                        category_cache[file.full_path] = cat
                                    end
                                    if cat ~= "other" then
                                        local cat_color = categorizer.get_category_color(cat)
                                        local dl = r.ImGui_GetWindowDrawList(ctx)
                                        local dx, dy = r.ImGui_GetCursorScreenPos(ctx)
                                        r.ImGui_DrawList_AddCircleFilled(dl, dx + 4, dy + 7, 4, cat_color)
                                        r.ImGui_SetCursorPosX(ctx, r.ImGui_GetCursorPosX(ctx) + 12)
                                        r.ImGui_Text(ctx, cat)
                                    end
                                end
                                if ui_settings.visible_columns.type then
                                    r.ImGui_TableNextColumn(ctx)
                                    r.ImGui_Text(ctx, metadata.type)
                                end
                                if ui_settings.visible_columns.size then
                                    r.ImGui_TableNextColumn(ctx)
                                    r.ImGui_Text(ctx, metadata.size)
                                end
                                if ui_settings.visible_columns.duration then
                                    r.ImGui_TableNextColumn(ctx)
                                    r.ImGui_Text(ctx, metadata.duration)
                                end
                                if ui_settings.visible_columns.sample_rate then
                                    r.ImGui_TableNextColumn(ctx)
                                    r.ImGui_Text(ctx, metadata.sample_rate)
                                end
                                if ui_settings.visible_columns.channels then
                                    r.ImGui_TableNextColumn(ctx)
                                    r.ImGui_Text(ctx, metadata.channels)
                                end
                                if ui_settings.visible_columns.bpm then
                                    r.ImGui_TableNextColumn(ctx)
                                    r.ImGui_Text(ctx, metadata.bpm)
                                end
                                if ui_settings.visible_columns.lufs then
                                    r.ImGui_TableNextColumn(ctx)
                                    r.ImGui_Text(ctx, format_lufs_value(file.full_path))
                                end
                                if ui_settings.visible_columns.key then
                                    r.ImGui_TableNextColumn(ctx)
                                    r.ImGui_Text(ctx, metadata.key)
                                end
                                if ui_settings.visible_columns.artist then
                                    r.ImGui_TableNextColumn(ctx)
                                    r.ImGui_Text(ctx, metadata.artist)
                                end
                                if ui_settings.visible_columns.album then
                                    r.ImGui_TableNextColumn(ctx)
                                    r.ImGui_Text(ctx, metadata.album)
                                end
                                if ui_settings.visible_columns.title then
                                    r.ImGui_TableNextColumn(ctx)
                                    r.ImGui_Text(ctx, metadata.title)
                                end
                                if ui_settings.visible_columns.track then
                                    r.ImGui_TableNextColumn(ctx)
                                    r.ImGui_Text(ctx, metadata.track)
                                end
                                if ui_settings.visible_columns.year then
                                    r.ImGui_TableNextColumn(ctx)
                                    r.ImGui_Text(ctx, metadata.year)
                                end
                                if ui_settings.visible_columns.genre then
                                    r.ImGui_TableNextColumn(ctx)
                                    r.ImGui_Text(ctx, metadata.genre)
                                end
                                if ui_settings.visible_columns.comment then
                                    r.ImGui_TableNextColumn(ctx)
                                    r.ImGui_Text(ctx, metadata.comment)
                                end
                                if ui_settings.visible_columns.composer then
                                    r.ImGui_TableNextColumn(ctx)
                                    r.ImGui_Text(ctx, metadata.composer)
                                end
                                if ui_settings.visible_columns.publisher then
                                    r.ImGui_TableNextColumn(ctx)
                                    r.ImGui_Text(ctx, metadata.publisher)
                                end
                                if ui_settings.visible_columns.timesignature then
                                    r.ImGui_TableNextColumn(ctx)
                                    r.ImGui_Text(ctx, metadata.timesignature)
                                end
                                if ui_settings.visible_columns.bitrate then
                                    r.ImGui_TableNextColumn(ctx)
                                    r.ImGui_Text(ctx, metadata.bitrate)
                                end
                                if ui_settings.visible_columns.bitspersample then
                                    r.ImGui_TableNextColumn(ctx)
                                    r.ImGui_Text(ctx, metadata.bitspersample)
                                end
                                if ui_settings.visible_columns.encoder then
                                    r.ImGui_TableNextColumn(ctx)
                                    r.ImGui_Text(ctx, metadata.encoder)
                                end
                                if ui_settings.visible_columns.copyright then
                                    r.ImGui_TableNextColumn(ctx)
                                    r.ImGui_Text(ctx, metadata.copyright)
                                end
                                if ui_settings.visible_columns.desc then
                                    r.ImGui_TableNextColumn(ctx)
                                    r.ImGui_Text(ctx, metadata.desc)
                                end
                                if ui_settings.visible_columns.originator then
                                    r.ImGui_TableNextColumn(ctx)
                                    r.ImGui_Text(ctx, metadata.originator)
                                end
                                if ui_settings.visible_columns.originatorref then
                                    r.ImGui_TableNextColumn(ctx)
                                    r.ImGui_Text(ctx, metadata.originatorref)
                                end
                                if ui_settings.visible_columns.date then
                                    r.ImGui_TableNextColumn(ctx)
                                    r.ImGui_Text(ctx, metadata.date)
                                end
                                if ui_settings.visible_columns.time then
                                    r.ImGui_TableNextColumn(ctx)
                                    r.ImGui_Text(ctx, metadata.time)
                                end
                                if ui_settings.visible_columns.umid then
                                    r.ImGui_TableNextColumn(ctx)
                                    r.ImGui_Text(ctx, metadata.umid)
                                end
                                ::continue::
                            end
                        end
                        
                        r.ImGui_ListClipper_End(ui.list_clipper)
                        
                        r.ImGui_EndTable(ctx)
                    end
                    r.ImGui_PopStyleVar(ctx, 1)  
                    r.ImGui_PopStyleColor(ctx, (r.ImGui_Col_NavCursor or r.ImGui_Col_NavHighlight) and 7 or 6)  
                else
                    local accent_color = hsv_to_color(ui_settings.accent_hue, 1.0, 1.0, 0.62)
                    local accent_hover_color = r.ImGui_ColorConvertDouble4ToU32(0.34, 0.34, 0.34, 0.55)
                    local accent_active_color = hsv_to_color(ui_settings.accent_hue, 1.0, 0.85, 0.78)

                    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Header(), accent_color)
                    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_HeaderHovered(), accent_hover_color)
                    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_HeaderActive(), accent_active_color)
                    
                    ui.tree_rows_fill = {}
                    display_tree(file_location.current_files, file_location.current_location)
                    -- A file to reveal that never gets drawn - filtered out by the search
                    -- or the Collections row - would keep forcing its folders open. The
                    -- whole path opens within a frame, so a few frames is plenty.
                    if ui.reveal_tree_file then
                        ui.reveal_tree_tries = (ui.reveal_tree_tries or 0) + 1
                        if ui.reveal_tree_tries > 10 then ui.reveal_tree_file = nil end
                    end
                    if not ui.reveal_tree_file then ui.reveal_tree_tries = 0 end
                    ui.tree_rows, ui.tree_rows_frame = ui.tree_rows_fill, r.ImGui_GetFrameCount(ctx)
                    
                    r.ImGui_PopStyleColor(ctx, 3)  
                end
                
                r.ImGui_PopStyleVar(ctx, 2)
                r.ImGui_EndChild(ctx)
            end
            if ui_settings.hide_scrollbar then
                r.ImGui_PopStyleVar(ctx, 1)
            end
        end
end
function draw_file_info()
    if playback.current_playing_file ~= "" and not playback.current_playing_file:match("%.midi?$") then
        local info = get_audio_file_info(playback.current_playing_file)
        if info then
            r.ImGui_Separator(ctx)
            draw_cover_art_preview(playback.current_playing_file)
            local file_name = playback.current_playing_file:match("([^/\\]+)$")
            r.ImGui_Text(ctx, "Selected file:")
            r.ImGui_TextWrapped(ctx, file_name)
            r.ImGui_Separator(ctx)
            r.ImGui_Text(ctx, "Sample rate: " .. info.sample_rate .. " Hz")
            r.ImGui_Text(ctx, "Channels: " .. info.num_channels)
            r.ImGui_Text(ctx, "Length: " .. string.format("%.2f", info.length) .. " seconds")
            r.ImGui_Dummy(ctx, 0, 20)
        end
    else
        r.ImGui_Text(ctx, "Select a file")
        r.ImGui_TextWrapped(ctx, "Click on a file in the list to see details")
    end
end
function calculate_window_height()
    local min_height = 500
    if not show_browser_section then
        min_height = 200
    end
    return min_height
end

-- A name field with an OK button next to it; returns whether Enter was pressed, and the text.
-- Not with EnterReturnsTrue: that gives the typed text only on Enter, so OK got the old name.
function tkmb_name_input(id, text)
    local _, new_text = r.ImGui_InputText(ctx, id, text or "")
    local enter = r.ImGui_IsItemDeactivated(ctx)
        and (r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_Enter(), false) or r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_KeypadEnter(), false))
    return enter, new_text
end

function draw_rename_folder_popup()
    if not file_location.rename_popup_location then return end
    if file_location.renaming_location ~= nil then
        file_location.rename_popup_location = nil
        file_location.rename_popup_initialized = false
        return
    end
    
    if not file_location.rename_popup_initialized then
        ui_settings.new_name = ""
        ui_settings.last_nonempty_new_name = nil
        r.ImGui_OpenPopup(ctx, "Rename Folder##renamefolder")
        file_location.rename_popup_initialized = true
    end
    
    r.ImGui_SetNextWindowSize(ctx, 400, 140, r.ImGui_Cond_Always())
    local visible, is_open = r.ImGui_BeginPopupModal(ctx, "Rename Folder##renamefolder", true, r.ImGui_WindowFlags_NoResize())
    
    if visible then
        local location = file_location.rename_popup_location
        local original_name = location:match("([^/\\]+)[/\\]?$") or location
        
    r.ImGui_Text(ctx, "Enter new display name:")
    r.ImGui_Text(ctx, "Original: " .. original_name)
        r.ImGui_Spacing(ctx)
        
        if r.ImGui_IsWindowAppearing(ctx) then
            r.ImGui_SetKeyboardFocusHere(ctx)
        end
        local submit_pressed, new_text = tkmb_name_input("##renameinput", ui_settings.new_name)
        ui_settings.new_name = new_text
        -- Only on Enter: the text now changes per key, and a name you wiped must not come back as its last letter
        if submit_pressed and new_text ~= nil and new_text ~= "" then
            ui_settings.last_nonempty_new_name = new_text
        end
        
        r.ImGui_Spacing(ctx)
        
    local effective_text = (ui_settings.new_name or ""):gsub("^%s+", ""):gsub("%s+$", "")
    local ok_disabled = (effective_text == "")
    if ok_disabled then r.ImGui_BeginDisabled(ctx, true) end
    local ok_clicked = r.ImGui_Button(ctx, "OK", 120, 0)
    if ok_disabled then r.ImGui_EndDisabled(ctx) end
        r.ImGui_SameLine(ctx)
        local cancel_clicked = r.ImGui_Button(ctx, "Cancel", 120, 0)
        
        local do_commit = ok_clicked or submit_pressed
        local do_cancel = cancel_clicked
        if do_commit or do_cancel then
            r.ImGui_CloseCurrentPopup(ctx)
        end
        
        r.ImGui_EndPopup(ctx)
        
        if do_commit then
            local current = ui_settings.new_name or ""
            local trimmed = current:gsub("^%s+", ""):gsub("%s+$", "")
            if trimmed == "" then
                local fallback = (ui_settings.last_nonempty_new_name or ""):gsub("^%s+", ""):gsub("%s+$", "")
                trimmed = fallback
            end
            if trimmed == "" then
                file_location.custom_folder_names[location] = nil
            else
                file_location.custom_folder_names[location] = trimmed
            end
            save_options()
            ui_settings.new_name = ""
            ui_settings.last_nonempty_new_name = nil
            file_location.rename_popup_location = nil
            file_location.rename_popup_initialized = false
        elseif do_cancel then
            ui_settings.new_name = ""
            ui_settings.last_nonempty_new_name = nil
            file_location.rename_popup_location = nil
            file_location.rename_popup_initialized = false
        end
        
        if not is_open then
            ui_settings.new_name = ""
            ui_settings.last_nonempty_new_name = nil
            file_location.rename_popup_location = nil
            file_location.rename_popup_initialized = false
        end
    else
        if not is_open then
            ui_settings.new_name = ""
            ui_settings.last_nonempty_new_name = nil
            file_location.rename_popup_location = nil
            file_location.rename_popup_initialized = false
        end
    end
end

-- Keyboard navigation in Tree view, done here rather than by ImGui (whose keyboard
-- navigation is off, see tkmb_no_keyboard_nav). The rows are what display_tree drew
-- last frame - folders and files, in order, with the row of their parent folder -
-- so the arrows only ever reach what is on screen. The cursor sits on the current
-- file, or on a folder: a folder cursor lasts until another file is picked.
--   Up / Down, Page Up / Down, Home / End   move over folders and files
--   Left    close the folder, or go to the folder above
--   Right   open the folder, or go to its first row
--   Enter   open / close the folder (on a file: play / pause, as before)
tkmb_tree = {}

function tkmb_tree.cursor_dir()
    if ui.tree_cursor_dir and ui.tree_cursor_file == playback.current_playing_file then
        return ui.tree_cursor_dir
    end
    return nil
end

function tkmb_tree.select_dir(path, from_click)
    if playback.auto_play and (playback.playing_preview or playback.is_midi_playback or playback.is_video_playback) then
        stop_playback()
    end
    ui.tree_cursor_dir = path
    ui.tree_cursor_file = playback.current_playing_file
    if not from_click then ui.tree_scroll_path = path end
end

-- Closes every open folder at once: the tree in Tree view, the folder headers in
-- Grouped view. Requested on the forum.
function tkmb_tree.collapse_all()
    if file_location.flat_view then
        if ui_settings.group_by_folder and not ui_settings.compact_view and ui.folder_expanded then
            local prefix = (file_location.current_location or "") .. "|"
            for id in pairs(ui.folder_expanded) do
                if id:sub(1, #prefix) == prefix then ui.folder_expanded[id] = nil end
            end
            tkmb_group.version = tkmb_group.version + 1
            save_options()
        end
        return
    end
    ui.tree_gen = (ui.tree_gen or 0) + 1
    ui.tree_set_open = nil
    ui.reveal_tree_file = nil
end

-- Whether Collapse all has anything to act on in the current view.
function tkmb_tree.can_collapse()
    if file_location.current_location == "" then return false end
    if file_location.flat_view then
        return ui_settings.group_by_folder and not ui_settings.compact_view
    end
    return ui.current_view_mode ~= "collections" and ui.current_view_mode ~= "auto"
end

function tkmb_tree.select_file(path, name)
    ui.tree_cursor_dir = nil
    for i, file in ipairs(ui.visible_files) do
        if (file.full_path or file.path) == path then
            ui.selected_index = i
            break
        end
    end
    playback.selected_file = name
    waveform.selection_active = false
    waveform.is_dragging = false
    waveform.selection_start = 0
    waveform.selection_end = 0
    waveform.monitor_sel_start = 0
    waveform.monitor_sel_end = 0
    waveform.normalized_sel_start = 0
    waveform.normalized_sel_end = 0
    waveform.monitor_file_path = ""
    waveform.play_cursor_position = 0
    if not playback.auto_play and playback.current_playing_file ~= path then
        if playback.playing_preview or playback.is_midi_playback or playback.is_video_playback then
            stop_playback()
        end
    end
    playback.current_playing_file = path
    if playback.auto_play then
        play_media(path)
    end
    request_scroll_selected_file()
end

-- True when the key was dealt with here.
function tkmb_tree.handle(up, down, page_up, page_down, home, end_key, left, right, enter)
    if not (up or down or page_up or page_down or home or end_key or left or right or enter) then return false end
    local rows = ui.tree_rows
    if not rows or #rows == 0 or r.ImGui_GetFrameCount(ctx) - (ui.tree_rows_frame or -10) > 2 then return false end
    -- Random play picks among the files, which the file list code already does.
    if down and playback.random_play then return false end

    local dir = tkmb_tree.cursor_dir()
    local current
    for i = 1, #rows do
        local row = rows[i]
        if (dir and row.is_dir and row.path == dir) or (not dir and not row.is_dir and row.path == playback.current_playing_file) then
            current = i
            break
        end
    end

    local target
    if up then
        target = current and math.max(1, current - 1) or 1
    elseif down then
        target = current and math.min(#rows, current + 1) or 1
    elseif page_up then
        target = current and math.max(1, current - 10) or 1
    elseif page_down then
        target = math.min(#rows, (current or 0) + 10)
    elseif home then
        target = 1
    elseif end_key then
        target = #rows
    elseif not current then
        return left or right
    else
        local row = rows[current]
        if left then
            if row.is_dir and row.open then
                ui.tree_set_open = { path = row.path, open = false }
                return true
            end
            target = row.parent
        elseif right then
            if not row.is_dir then return true end
            if not row.open then
                ui.tree_set_open = { path = row.path, open = true }
                return true
            end
            local next_row = rows[current + 1]
            if next_row and next_row.parent == current then target = current + 1 end
        elseif enter then
            if not row.is_dir then return false end
            ui.tree_set_open = { path = row.path, open = not row.open }
            return true
        end
    end

    if target and target ~= current then
        local row = rows[target]
        if row.is_dir then
            tkmb_tree.select_dir(row.path)
        else
            tkmb_tree.select_file(row.path, row.name)
        end
    end
    return true
end

function handle_keyboard_navigation()
    local is_any_item_active = r.ImGui_IsAnyItemActive(ctx)
    local is_any_popup_open = r.ImGui_IsPopupOpen(ctx, '', r.ImGui_PopupFlags_AnyPopupId())
    
    if is_any_item_active or is_any_popup_open then
        return false
    end
    
    if r.ImGui_IsKeyDown(ctx, r.ImGui_Mod_Ctrl()) and r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_A()) then
        tkmb_sel.select_all()
        return true
    end
    local key_up = r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_UpArrow())
    local key_down = r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_DownArrow())
    local key_enter = r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_Enter())
    local key_page_up = r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_PageUp())
    local key_page_down = r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_PageDown())
    local key_home = r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_Home())
    local key_end = r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_End())
    local key_space = r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_Space())
    if key_space then
        local is_playing = playback.playing_preview or playback.is_midi_playback or playback.is_video_playback or playback.is_paused
        if is_playing then
            stop_playback()
        elseif #ui.visible_files > 0 and ui.visible_files[ui.selected_index] then
            local file = ui.visible_files[ui.selected_index]
            local file_path = file.full_path or file.path
            if file_path then
                playback.selected_file = file.name
                playback.current_playing_file = file_path
                play_media(file_path)
            end
        end
        return true
    end
    local tree_view = file_location.current_location ~= "" and not file_location.flat_view
        and not (ui_settings.flatten_search_results and search_filter.search_term ~= ""
            and ui.current_view_mode ~= "collections" and ui.current_view_mode ~= "auto")
    local key_left = r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_LeftArrow())
    if key_left and r.ImGui_IsKeyDown(ctx, r.ImGui_Mod_Shift()) and tkmb_tree.can_collapse() then
        tkmb_tree.collapse_all()
        return true
    end
    if tree_view and tkmb_tree.handle(key_up, key_down, key_page_up, key_page_down, key_home, key_end,
            key_left, r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_RightArrow()), key_enter) then
        return true
    end
    if #ui.visible_files > 0 then
        if key_up and ui.selected_index > 1 then
            ui.selected_index = ui.selected_index - 1
            request_scroll_selected_file()
            playback.selected_file = ui.visible_files[ui.selected_index].name
            
            waveform.selection_active = false
            waveform.is_dragging = false
            waveform.selection_start = 0
            waveform.selection_end = 0
            waveform.monitor_sel_start = 0
            waveform.monitor_sel_end = 0
            waveform.normalized_sel_start = 0
            waveform.normalized_sel_end = 0
            waveform.monitor_file_path = ""
            waveform.play_cursor_position = 0
            
            local file_path = ui.visible_files[ui.selected_index].full_path or ui.visible_files[ui.selected_index].path
            
            if not playback.auto_play and playback.current_playing_file ~= file_path then
                if playback.playing_preview or playback.is_midi_playback or playback.is_video_playback then
                    stop_playback()
                end
            end
            
            playback.current_playing_file = file_path
            
            if playback.auto_play then
                play_media(file_path)
            end
            return true
        elseif key_down and (playback.random_play or ui.selected_index < #ui.visible_files) then
            local next_index = playback.random_play and get_random_visible_file_index(ui.selected_index) or (ui.selected_index + 1)
            if not next_index then return false end
            ui.selected_index = next_index
            request_scroll_selected_file()
            playback.selected_file = ui.visible_files[ui.selected_index].name
            
            waveform.selection_active = false
            waveform.is_dragging = false
            waveform.selection_start = 0
            waveform.selection_end = 0
            waveform.monitor_sel_start = 0
            waveform.monitor_sel_end = 0
            waveform.normalized_sel_start = 0
            waveform.normalized_sel_end = 0
            waveform.monitor_file_path = ""
            waveform.play_cursor_position = 0
            
            local file_path = ui.visible_files[ui.selected_index].full_path or ui.visible_files[ui.selected_index].path
            
            if not playback.auto_play and playback.current_playing_file ~= file_path then
                if playback.playing_preview or playback.is_midi_playback or playback.is_video_playback then
                    stop_playback()
                end
            end
            
            playback.current_playing_file = file_path
            
            if playback.auto_play then
                play_media(file_path)
            end
            return true
        elseif key_page_up then
            local new_index = math.max(1, ui.selected_index - 10)
            if new_index ~= ui.selected_index then
                ui.selected_index = new_index
                request_scroll_selected_file()
                playback.selected_file = ui.visible_files[ui.selected_index].name
                
                waveform.selection_active = false
                waveform.is_dragging = false
                waveform.selection_start = 0
                waveform.selection_end = 0
                waveform.monitor_sel_start = 0
                waveform.monitor_sel_end = 0
                waveform.normalized_sel_start = 0
                waveform.normalized_sel_end = 0
                waveform.monitor_file_path = ""
                waveform.play_cursor_position = 0
                
                local file_path = ui.visible_files[ui.selected_index].full_path or ui.visible_files[ui.selected_index].path
                
                if not playback.auto_play and playback.current_playing_file ~= file_path then
                    if playback.playing_preview or playback.is_midi_playback or playback.is_video_playback then
                        stop_playback()
                    end
                end
                
                playback.current_playing_file = file_path
                if playback.auto_play then
                    play_media(file_path)
                end
            end
            return true
        elseif key_page_down then
            local new_index = math.min(#ui.visible_files, ui.selected_index + 10)
            if new_index ~= ui.selected_index then
                ui.selected_index = new_index
                request_scroll_selected_file()
                playback.selected_file = ui.visible_files[ui.selected_index].name
                
                waveform.selection_active = false
                waveform.is_dragging = false
                waveform.selection_start = 0
                waveform.selection_end = 0
                waveform.monitor_sel_start = 0
                waveform.monitor_sel_end = 0
                waveform.normalized_sel_start = 0
                waveform.normalized_sel_end = 0
                waveform.monitor_file_path = ""
                waveform.play_cursor_position = 0
                
                local file_path = ui.visible_files[ui.selected_index].full_path or ui.visible_files[ui.selected_index].path
                
                if not playback.auto_play and playback.current_playing_file ~= file_path then
                    if playback.playing_preview or playback.is_midi_playback or playback.is_video_playback then
                        stop_playback()
                    end
                end
                
                playback.current_playing_file = file_path
                if playback.auto_play then
                    play_media(file_path)
                end
            end
            return true
        elseif key_home then
            if #ui.visible_files > 0 then
                ui.selected_index = 1
                request_scroll_selected_file()
                playback.selected_file = ui.visible_files[ui.selected_index].name
                
                waveform.selection_active = false
                waveform.is_dragging = false
                waveform.selection_start = 0
                waveform.selection_end = 0
                waveform.monitor_sel_start = 0
                waveform.monitor_sel_end = 0
                waveform.normalized_sel_start = 0
                waveform.normalized_sel_end = 0
                waveform.monitor_file_path = ""
                waveform.play_cursor_position = 0
                
                local file_path = ui.visible_files[ui.selected_index].full_path or ui.visible_files[ui.selected_index].path
                
                if not playback.auto_play and playback.current_playing_file ~= file_path then
                    if playback.playing_preview or playback.is_midi_playback or playback.is_video_playback then
                        stop_playback()
                    end
                end
                
                playback.current_playing_file = file_path
                if playback.auto_play then
                    play_media(file_path)
                end
            end
            return true
        elseif key_end then
            if #ui.visible_files > 0 then
                ui.selected_index = #ui.visible_files
                request_scroll_selected_file()
                playback.selected_file = ui.visible_files[ui.selected_index].name
                
                waveform.selection_active = false
                waveform.is_dragging = false
                waveform.selection_start = 0
                waveform.selection_end = 0
                waveform.monitor_sel_start = 0
                waveform.monitor_sel_end = 0
                waveform.normalized_sel_start = 0
                waveform.normalized_sel_end = 0
                waveform.monitor_file_path = ""
                waveform.play_cursor_position = 0
                
                local file_path = ui.visible_files[ui.selected_index].full_path or ui.visible_files[ui.selected_index].path
                
                if not playback.auto_play and playback.current_playing_file ~= file_path then
                    if playback.playing_preview or playback.is_midi_playback or playback.is_video_playback then
                        stop_playback()
                    end
                end
                
                playback.current_playing_file = file_path
                if playback.auto_play then
                    play_media(file_path)
                end
            end
            return true
        elseif key_enter and ui.selected_index >= 1 and ui.selected_index <= #ui.visible_files then
            local is_active = playback.playing_preview or playback.is_midi_playback or playback.is_video_playback or playback.is_paused
            if is_active then
                local was_paused = playback.is_paused
                pause_playback()
                if playback.link_transport and not playback.is_video_playback then
                    local reaper_state = r.GetPlayState()
                    if playback.is_paused and not was_paused then
                        if reaper_state & 1 == 1 then r.CSurf_OnPause() end
                    elseif not playback.is_paused and was_paused then
                        if reaper_state & 1 == 0 then r.CSurf_OnPlay() end
                    end
                end
            else
                local file_path = ui.visible_files[ui.selected_index].full_path or ui.visible_files[ui.selected_index].path
                playback.current_playing_file = file_path
                play_media(file_path)
            end
            return true
        end
    end
    return false
end
function draw_progress_window()
    if not cache_mgmt.show_progress then
        return
    end
    
    local window_flags = r.ImGui_WindowFlags_NoCollapse() | 
                        r.ImGui_WindowFlags_NoResize() |
                        r.ImGui_WindowFlags_AlwaysAutoResize() |
                        r.ImGui_WindowFlags_NoScrollbar()
    
    r.ImGui_SetNextWindowSize(ctx, 400, 0)
    
    local viewport = r.ImGui_GetMainViewport(ctx)
    local center_x, center_y = r.ImGui_Viewport_GetCenter(viewport)
    r.ImGui_SetNextWindowPos(ctx, center_x, center_y, r.ImGui_Cond_Appearing(), 0.5, 0.5)
    
    local visible, open = r.ImGui_Begin(ctx, "Scanning Files...", true, window_flags)
    if visible then
        r.ImGui_Text(ctx, "Building file cache and loading metadata...")
        r.ImGui_Spacing(ctx)
        
        if cache_mgmt.total_files > 0 then
            local total = cache_mgmt.total_files
            local progress = cache_mgmt.processed_files / total
            r.ImGui_ProgressBar(ctx, progress, -1, 0, 
                string.format("%d / %d files", cache_mgmt.processed_files, cache_mgmt.total_files))
        else
            local t = r.ImGui_GetTime(ctx)
            local sweep = (t % 1.2) / 1.2
            local overlay = cache_mgmt.scan_message ~= "" and cache_mgmt.scan_message or "Scanning..."
            r.ImGui_ProgressBar(ctx, sweep, -1, 0, overlay)
        end
        
        r.ImGui_Spacing(ctx)
        
        local fun_messages = {
            "Time to grab a coffee...",
            "Perfect moment for a bathroom break!",
            "Why not check your phone?",
            "Great time to stretch those legs!",
            "Maybe organize your desktop?",
            "Dream about that vacation...",
            "Practice your air guitar!",
            "Count the ceiling tiles...",
            "Contemplate life's mysteries...",
            "Do some desk push-ups!"
        }
        
        if cache_mgmt.total_files > 10000 then
            local message_index = ((cache_mgmt.total_files // 1000) % #fun_messages) + 1
            r.ImGui_TextWrapped(ctx, fun_messages[message_index])
            r.ImGui_Spacing(ctx)
        end
        
        r.ImGui_TextWrapped(ctx, "This only happens once per folder. Subsequent loads will be instant.")
        
        r.ImGui_End(ctx)
    end
    
    if not open then
        cache_mgmt.show_progress = false
    end
end

function tk_handle_rnd_button(draw_list, slice_y, fd_x, fd_w, accent_color, text_color)
    local rnd_text = "RND"
    local has_order = waveform.slice_random_order and #waveform.slice_random_order == #waveform.slices and #waveform.slices > 1
    local rnd_color = has_order and accent_color or text_color
    local rnd_w, rnd_h = r.ImGui_CalcTextSize(ctx, rnd_text)
    local rnd_x = fd_x + fd_w + 10
    r.ImGui_DrawList_AddText(draw_list, rnd_x, slice_y, rnd_color, rnd_text)
    local nmx, nmy = r.ImGui_GetMousePos(ctx)
    local rnd_hovered = nmx >= rnd_x - 4 and nmx <= rnd_x + rnd_w + 4 and nmy >= slice_y - 4 and nmy <= slice_y + rnd_h + 4
    if not rnd_hovered then return end
    if r.ImGui_BeginTooltip(ctx) then
        if has_order then
            r.ImGui_Text(ctx, "RND: random order set (numbers shown above slices)")
            r.ImGui_Text(ctx, "Click: re-shuffle  |  Right-click: clear order")
        else
            r.ImGui_Text(ctx, "RND: click to generate a random slice order")
            r.ImGui_Text(ctx, "INS will play in that order. Right-click to clear")
        end
        r.ImGui_EndTooltip(ctx)
    end
    if r.ImGui_IsMouseClicked(ctx, 0) then
        local n = #waveform.slices
        if n > 1 then
            math.randomseed(math.floor(r.time_precise() * 1000))
            local order = {}
            for i = 1, n do order[i] = i end
            for i = n, 2, -1 do
                local j = math.random(i)
                order[i], order[j] = order[j], order[i]
            end
            waveform.slice_random_order = order
        else
            waveform.slice_random_order = nil
        end
    elseif r.ImGui_IsMouseClicked(ctx, 1) then
        waveform.slice_random_order = nil
    end
end

function tk_draw_slice_play_numbers(draw_list, footer_x, footer_width, waveform_y, footer_y, footer_height, length, visible_start, visible_duration)
    if waveform.slice_selected_index then return end
    local order = waveform.slice_random_order
    if not order or #order ~= #waveform.slices then return end
    local segs = waveform.shuffle_play_segs
    local total_play = waveform.shuffle_total_len
    if not segs or not total_play or total_play <= 0 then return end
    local boundary_col = r.ImGui_ColorConvertDouble4ToU32(1.0, 0.5, 0.1, 0.85)
    local boundary_top = r.ImGui_ColorConvertDouble4ToU32(1.0, 0.5, 0.1, 1.0)
    for play_idx = 1, #segs do
        local seg = segs[play_idx]
        local boundary_t = seg.play_start
        local norm_b = boundary_t / total_play
        if waveform.slice_reverse then norm_b = 1.0 - norm_b end
        if play_idx > 1 and norm_b >= visible_start and norm_b <= visible_start + visible_duration then
            local vp = (norm_b - visible_start) / visible_duration
            local sx = footer_x + vp * footer_width
            r.ImGui_DrawList_AddLine(draw_list, sx, waveform_y, sx, footer_y + footer_height, boundary_col, 1)
            r.ImGui_DrawList_AddTriangleFilled(draw_list, sx - 4, waveform_y, sx + 4, waveform_y, sx, waveform_y + 6, boundary_top)
        end
    end
end

function tk_get_shuffle_cache()
    local order = waveform.slice_random_order
    if not order or not waveform.cache or #waveform.cache == 0 then return nil end
    if waveform.slice_selected_index then return nil end
    if not waveform.slices or #order ~= #waveform.slices then return nil end
    if not waveform.cache_file or waveform.cache_file == "" then return nil end

    local sorted_t = {}
    for _, t in ipairs(waveform.slices) do table.insert(sorted_t, t) end
    table.sort(sorted_t)

    local sig = ""
    for _, t in ipairs(sorted_t) do sig = sig .. string.format("%.3f,", t) end
    local key = waveform.cache_file .. "|" .. table.concat(order, ",") .. "|" .. sig .. "|" .. tostring(#waveform.cache)
    if waveform.shuffle_cache_key == key and waveform.shuffle_cache then
        return waveform.shuffle_cache
    end

    local length = get_file_display_length(waveform.cache_file) or 0
    if length <= 0 then return nil end
    local total = #waveform.cache

    local play_segs = {}
    local cur_t = 0
    for play_idx = 1, #order do
        local src = order[play_idx]
        local s = sorted_t[src]
        local e = sorted_t[src + 1] or length
        local dur = e - s
        play_segs[play_idx] = { play_start = cur_t, src_start = s, dur = dur }
        cur_t = cur_t + dur
    end

    local out = {}
    local src_map = {}
    for i = 1, total do
        local play_t = ((i - 0.5) / total) * length
        local mapped = play_t
        for k = 1, #play_segs do
            local seg = play_segs[k]
            if play_t >= seg.play_start and play_t < seg.play_start + seg.dur then
                mapped = seg.src_start + (play_t - seg.play_start)
                break
            end
        end
        local src_idx = math.floor((mapped / length) * total) + 1
        if src_idx < 1 then src_idx = 1 elseif src_idx > total then src_idx = total end
        out[i] = waveform.cache[src_idx]
        src_map[i] = src_idx
    end

    waveform.shuffle_cache = out
    waveform.shuffle_src_map = src_map
    waveform.shuffle_cache_key = key
    waveform.shuffle_play_segs = play_segs
    waveform.shuffle_total_len = cur_t
    return out
end

function tk_insert_slices_at_cursor(current_file)
    if not current_file or current_file == "" then return end
    local source_main = r.PCM_Source_CreateFromFile(current_file)
    if not source_main then return end
    local file_len = r.GetMediaSourceLength(source_main) or 0
    r.PCM_Source_Destroy(source_main)
    if file_len <= 0 then return end

    local target_track = nil
    if ui_settings.use_selected_track_for_audio then
        target_track = r.GetSelectedTrack(0, 0)
    end
    if not target_track then
        local idx = r.CountTracks(0)
        r.InsertTrackAtIndex(idx, true)
        target_track = r.GetTrack(0, idx)
    end
    if not target_track then return end

    r.Undo_BeginBlock()
    r.PreventUIRefresh(1)

    local sorted = {}
    for _, t in ipairs(waveform.slices) do table.insert(sorted, t) end
    table.sort(sorted)

    local sel_idx = waveform.slice_selected_index
    local only_start, only_end = nil, nil
    if sel_idx and sorted[sel_idx] then
        only_start = sorted[sel_idx]
        only_end = sorted[sel_idx + 1] or file_len
    end

    local segments = {}
    for i = 1, #sorted do
        local s = sorted[i]
        local e = sorted[i + 1] or file_len
        local include = (only_start == nil) or (s == only_start and e == only_end)
        if include then
            table.insert(segments, { s = s, e = e, idx = i })
        end
    end

    local random_order = waveform.slice_random_order
    if (not sel_idx) and random_order and #random_order == #waveform.slices and #segments > 1 then
        local reordered = {}
        for i = 1, #random_order do
            local target = segments[random_order[i]]
            if target then table.insert(reordered, target) end
        end
        if #reordered == #segments then
            segments = reordered
        end
    end

    local playrate = 1.0
    if not playback.use_original_speed and playback.effective_playrate and playback.effective_playrate > 0 then
        playrate = playback.effective_playrate
    end

    local cur = r.GetCursorPosition()
    local created_items = {}
    local fname = current_file:match("[^/\\]+$") or "slice"
    local no_fades = waveform.slice_no_fades

    for i = 1, #segments do
        local seg = segments[i]
        local s = seg.s
        local e = seg.e
        local seg_len_proj = (e - s) / playrate
        if seg_len_proj > 0.001 then
            local item = r.AddMediaItemToTrack(target_track)
            local take = r.AddTakeToMediaItem(item)
            local seg_src = r.PCM_Source_CreateFromFile(current_file)
            r.SetMediaItemTake_Source(take, seg_src)
            r.SetMediaItemTakeInfo_Value(take, "D_STARTOFFS", s)
            r.SetMediaItemTakeInfo_Value(take, "D_PLAYRATE", playrate)
            r.SetMediaItemInfo_Value(item, "D_POSITION", cur)
            r.SetMediaItemInfo_Value(item, "D_LENGTH", seg_len_proj)
            if no_fades then
                r.SetMediaItemInfo_Value(item, "D_FADEINLEN", 0)
                r.SetMediaItemInfo_Value(item, "D_FADEOUTLEN", 0)
                r.SetMediaItemInfo_Value(item, "D_FADEINLEN_AUTO", 0)
                r.SetMediaItemInfo_Value(item, "D_FADEOUTLEN_AUTO", 0)
            end
            r.GetSetMediaItemTakeInfo_String(take, "P_NAME", fname .. " #" .. seg.idx, true)
            r.UpdateItemInProject(item)
            table.insert(created_items, item)
            cur = cur + seg_len_proj
        end
    end

    if waveform.slice_reverse and #created_items > 0 then
        r.SelectAllMediaItems(0, false)
        for _, it in ipairs(created_items) do
            r.SetMediaItemSelected(it, true)
        end
        r.Main_OnCommand(41051, 0)
    end

    if #created_items > 0 then
        r.SelectAllMediaItems(0, false)
        for _, it in ipairs(created_items) do
            r.SetMediaItemSelected(it, true)
        end
        r.Main_OnCommand(40441, 0)
    end

    r.UpdateArrange()
    r.PreventUIRefresh(-1)
    r.Undo_EndBlock("TK Media Browser: Insert sliced sample", -1)
end

-- ---------------------------------------------------------------------------
-- UI regions. One table rather than seven top-level locals: the main chunk is
-- close to Lua's 200 local limit (191 in use). Each function draws one region
-- and leaves the cursor where it found it, so a layout is a matter of calling
-- them in an order - see the layout drivers in loop().
-- ---------------------------------------------------------------------------
local tkmb_ui = {}

function tkmb_ui.draw_view_tabs(pane_width)
    local LEFT_HEADER_H = 0  
    local header_button_width = (pane_width - 2) / 2
    r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FrameRounding(), 3)

    local button_color = tkmb_tk.grey(ui_settings.button_brightness, 1.0)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), button_color)

    local accent_color, accent_hover_color, accent_active_color, accent_text_color = tkmb_tags.selected_colors()
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), accent_hover_color)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonActive(), accent_active_color)

    local button_text_color = tkmb_tk.grey(ui_settings.button_text_brightness, 1.0)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), button_text_color)

    if ui.current_view_mode == "folders" then
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), accent_color)
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), accent_text_color)
        ui_settings.pushed_color = 2
    end
    if r.ImGui_Button(ctx, "Folders", header_button_width, LEFT_HEADER_H) then
        if ui.current_view_mode == "auto" then
            file_location.saved_folder_flat_view = file_location.flat_view
        end

        if search_filter.last_sort_column >= 0 then
            search_filter.remembered_sort_column = search_filter.last_sort_column
            search_filter.remembered_sort_direction = search_filter.last_sort_direction
        end

        clear_sort_cache()  
        ui.current_view_mode = "folders"
        clear_file_selection()
        file_location.flat_view = file_location.saved_folder_flat_view


        if file_location.last_folder_location ~= "" and file_location.last_folder_index > 0 then
            file_location.selected_location_index = file_location.last_folder_index
            file_location.current_location = file_location.last_folder_location
            file_location.current_files = read_directory_recursive(file_location.current_location, false)
        end

        save_options()
    end
    if ui_settings.pushed_color > 0 then
        r.ImGui_PopStyleColor(ctx, ui_settings.pushed_color)
        ui_settings.pushed_color = 0
    end

    r.ImGui_SameLine(ctx, 0, 2)

    if ui.current_view_mode == "collections" then
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), accent_color)
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), accent_text_color)
        ui_settings.pushed_color = 2
    end
    if r.ImGui_Button(ctx, "Collections", header_button_width, LEFT_HEADER_H) then
        if ui.current_view_mode == "folders" and file_location.current_location ~= "" then
            file_location.last_folder_location = file_location.current_location
            file_location.last_folder_index = file_location.selected_location_index
            file_location.saved_folder_flat_view = file_location.flat_view  
        end
        if ui.current_view_mode == "auto" then
            file_location.saved_folder_flat_view = file_location.flat_view
        end

        if search_filter.last_sort_column >= 0 then
            search_filter.remembered_sort_column = search_filter.last_sort_column
            search_filter.remembered_sort_direction = search_filter.last_sort_direction
        end

        clear_sort_cache()  
        ui.current_view_mode = "collections"
        clear_file_selection()

        file_location.current_files = {}
        search_filter.cached_flat_files = {}
        search_filter.filtered_files = {}
        if file_location.collections_selected_group then
            apply_collections_selection(file_location.collections_selected_group, file_location.collections_selected_subgroup, file_location.collections_selected_subgroup2)
        else
            file_location.current_location = "Collections"
            search_filter.cached_location = file_location.current_location
            file_location.flat_view = true
        end

        save_options()
    end
    if ui_settings.pushed_color > 0 then
        r.ImGui_PopStyleColor(ctx, ui_settings.pushed_color)
        ui_settings.pushed_color = 0
    end

    if ui.current_view_mode == "auto" then
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), accent_color)
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), accent_text_color)
        ui_settings.pushed_color = 2
    end
    if r.ImGui_Button(ctx, "Auto", header_button_width, LEFT_HEADER_H) then
        if ui.current_view_mode == "folders" and file_location.current_location ~= "" then
            file_location.last_folder_location = file_location.current_location
            file_location.last_folder_index = file_location.selected_location_index
            file_location.saved_folder_flat_view = file_location.flat_view
        end

        if search_filter.last_sort_column >= 0 then
            search_filter.remembered_sort_column = search_filter.last_sort_column
            search_filter.remembered_sort_direction = search_filter.last_sort_direction
        end

        clear_sort_cache()
        ui.current_view_mode = "auto"
        clear_file_selection()

        if ui.auto_source_location ~= "" then
            file_location.current_location = ui.auto_source_location
            file_location.selected_location_index = ui.auto_source_index
        elseif file_location.last_folder_location ~= "" then
            file_location.current_location = file_location.last_folder_location
            file_location.selected_location_index = file_location.last_folder_index
            ui.auto_source_location = file_location.last_folder_location
            ui.auto_source_index = file_location.last_folder_index
        elseif #file_location.locations > 0 then
            file_location.current_location = file_location.locations[1]
            file_location.selected_location_index = 1
            ui.auto_source_location = file_location.locations[1]
            ui.auto_source_index = 1
        end

        file_location.flat_view = true

        local flat = get_flat_file_list(file_location.current_location)
        presort_flat_files(flat)
        search_filter.cached_flat_files = flat
        search_filter.cached_location = file_location.current_location

        if cached_cat_counts_loc ~= file_location.current_location then
            category_cache = tkmb_catfix.fresh()
            build_category_counts(flat)
        end

        save_options()
    end
    if ui_settings.pushed_color > 0 then
        r.ImGui_PopStyleColor(ctx, ui_settings.pushed_color)
        ui_settings.pushed_color = 0
    end

    r.ImGui_SameLine(ctx, 0, 2)

    if ui.current_view_mode == "searches" then
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), accent_color)
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), accent_text_color)
        ui_settings.pushed_color = 2
    end
    if r.ImGui_Button(ctx, "Searches", header_button_width, LEFT_HEADER_H) then
        if ui.current_view_mode == "folders" and file_location.current_location ~= "" then
            file_location.last_folder_location = file_location.current_location
            file_location.last_folder_index = file_location.selected_location_index
            file_location.saved_folder_flat_view = file_location.flat_view
        end
        if ui.current_view_mode ~= "searches" then
            saved_searches.previous_view_mode = ui.current_view_mode
        end
        if search_filter.last_sort_column >= 0 then
            search_filter.remembered_sort_column = search_filter.last_sort_column
            search_filter.remembered_sort_direction = search_filter.last_sort_direction
        end
        clear_sort_cache()
        ui.current_view_mode = "searches"
        save_options()
    end
    if ui_settings.pushed_color > 0 then
        r.ImGui_PopStyleColor(ctx, ui_settings.pushed_color)
        ui_settings.pushed_color = 0
    end

    r.ImGui_PopStyleColor(ctx, 4)  
    r.ImGui_PopStyleVar(ctx, 1)
    r.ImGui_Separator(ctx)
end

function tkmb_ui.draw_nav_pane()
    if ui.current_view_mode == "folders" then
        local total_width = reaper.ImGui_GetContentRegionAvail(ctx)
        r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FrameRounding(), 3)

        local unselected_button_color = tkmb_tk.grey(ui_settings.button_brightness, 1.0)
        local folder_button_color = ui_settings.folder_pane_match_results and tkmb_tk.grey(ui_settings.window_bg_brightness, 1.0) or unselected_button_color
        local button_text_color = tkmb_tk.grey(ui_settings.button_text_brightness, 1.0)
        local accent_color, accent_hover_color, accent_active_color, accent_text_color = tkmb_tags.selected_colors()

        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), accent_hover_color)
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonActive(), accent_active_color)
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), button_text_color)

        -- Grid geometry, worked out once: how many tiles fit across, how wide one ends up
        -- after dividing the leftover evenly, and how tall it is with room for its caption.
        local grid_mode = ui_settings.folder_grid
        local grid_gap = 4
        local tile_w = math.max(48, ui_settings.folder_tile_size or 96)
        if tile_w > total_width then tile_w = math.max(24, total_width) end
        local grid_cols = math.max(1, math.floor((total_width + grid_gap) / (tile_w + grid_gap)))
        tile_w = math.floor((total_width - (grid_cols - 1) * grid_gap) / grid_cols)
        local tile_h = tile_w + r.ImGui_GetTextLineHeight(ctx) + 4
        local grid_col = 0

        for i, location in ipairs(file_location.locations) do
            local is_selected = (i == file_location.selected_location_index)
            local folder_name = file_location.custom_folder_names[location] or (location:match("([^/\\]+)[/\\]?$") or location)

            local base_color
            if is_selected then
                base_color = accent_color
            elseif file_location.custom_folder_colors[location] then
                local c = file_location.custom_folder_colors[location]
                base_color = hsv_to_color(c.h, c.s, c.v)
            else
                base_color = folder_button_color
            end

            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), base_color)

            local is_renaming = (file_location.renaming_location == location)
            if is_renaming then
                if not file_location.renaming_initialized then
                    local original_name = location:match("([^/\\]+)[/\\]?$") or location
                    ui_settings.rename_inline_text = file_location.custom_folder_names[location] or original_name
                    file_location.renaming_initialized = true
                end
                r.ImGui_PushItemWidth(ctx, total_width - 260)
                local enter_pressed, new_inline = tkmb_name_input("##inline_rename_" .. i, ui_settings.rename_inline_text)
                ui_settings.rename_inline_text = new_inline
                r.ImGui_PopItemWidth(ctx)
                r.ImGui_SameLine(ctx)
                local ok_disabled = (ui_settings.rename_inline_text:gsub("^%s+", ""):gsub("%s+$", "") == "")
                if ok_disabled then r.ImGui_BeginDisabled(ctx, true) end
                local ok_clicked = r.ImGui_Button(ctx, "OK", 120, ui_settings.button_height)
                if ok_disabled then r.ImGui_EndDisabled(ctx) end
                r.ImGui_SameLine(ctx)
                local cancel_clicked = r.ImGui_Button(ctx, "Cancel", 120, ui_settings.button_height)
                grid_col = 0
                if ok_clicked or enter_pressed then
                    local trimmed = ui_settings.rename_inline_text:gsub("^%s+", ""):gsub("%s+$", "")
                    if trimmed == "" then
                        file_location.custom_folder_names[location] = nil
                    else
                        file_location.custom_folder_names[location] = trimmed
                    end
                    save_options()
                    file_location.renaming_location = nil
                    file_location.renaming_initialized = false
                    ui_settings.rename_inline_text = ""
                elseif cancel_clicked then
                    file_location.renaming_location = nil
                    file_location.renaming_initialized = false
                    ui_settings.rename_inline_text = ""
                end
            else
                if grid_mode then
                    if grid_col > 0 then r.ImGui_SameLine(ctx, 0, grid_gap) end
                    tkmb_ui.draw_folder_tile(i, location, folder_name, is_selected, tile_w, tile_h, base_color)
                    grid_col = (grid_col + 1) % grid_cols
                else
                    r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_ButtonTextAlign(), ui_settings.folder_pane_left_align and 0.0 or 0.5, 0.5)
                    if is_selected then r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), accent_text_color) end
                    if r.ImGui_Button(ctx, folder_name, total_width, ui_settings.button_height) then
                        tkmb_ui.select_location(i, location)
                    end
                    if is_selected then r.ImGui_PopStyleColor(ctx, 1) end
                    r.ImGui_PopStyleVar(ctx, 1)
                end
                if r.ImGui_BeginDragDropSource(ctx, 0) then
                    r.ImGui_SetDragDropPayload(ctx, "FOLDER_REORDER", tostring(i))
                    r.ImGui_Text(ctx, folder_name)
                    r.ImGui_EndDragDropSource(ctx)
                end
                if r.ImGui_BeginDragDropTarget(ctx) then
                    local ok, payload = r.ImGui_AcceptDragDropPayload(ctx, "FOLDER_REORDER")
                    if ok then
                        local src = tonumber(payload)
                        if src and src ~= i then
                            local selected_path = file_location.locations[file_location.selected_location_index]
                            local item = table.remove(file_location.locations, src)
                            table.insert(file_location.locations, i, item)
                            for idx, loc in ipairs(file_location.locations) do
                                if loc == selected_path then
                                    file_location.selected_location_index = idx
                                    break
                                end
                            end
                            save_locations()
                        end
                    end
                    r.ImGui_EndDragDropTarget(ctx)
                end
            end
            r.ImGui_PopStyleColor(ctx, 1)
            if r.ImGui_BeginPopupContextItem(ctx) then
                if r.ImGui_MenuItem(ctx, "Rename (Display Only)") then
                    file_location.rename_popup_location = nil
                    file_location.rename_popup_initialized = false
                    file_location.renaming_location = location
                    file_location.renaming_initialized = false
                end

                if file_location.custom_folder_names[location] then
                    if r.ImGui_MenuItem(ctx, "Reset to Original Name") then
                        file_location.custom_folder_names[location] = nil
                        save_options()
                    end
                end

                r.ImGui_Separator(ctx)

                if r.ImGui_BeginMenu(ctx, "Set Custom Color") then
                    local current_color = file_location.custom_folder_colors[location] or {h = 0.55, s = 0.8, v = 0.6}

                    local r_val, g_val, b_val
                    local hue, sat, val = current_color.h, current_color.s, current_color.v
                    local i = math.floor(hue * 6)
                    local f = hue * 6 - i
                    local p = val * (1 - sat)
                    local q = val * (1 - f * sat)
                    local t = val * (1 - (1 - f) * sat)
                    i = i % 6
                    if i == 0 then r_val, g_val, b_val = val, t, p
                    elseif i == 1 then r_val, g_val, b_val = q, val, p
                    elseif i == 2 then r_val, g_val, b_val = p, val, t
                    elseif i == 3 then r_val, g_val, b_val = p, q, val
                    elseif i == 4 then r_val, g_val, b_val = t, p, val
                    else r_val, g_val, b_val = val, p, q
                    end

                    local packed_color = (math.floor(r_val * 255) << 16) | (math.floor(g_val * 255) << 8) | math.floor(b_val * 255)

                    local changed, new_color = r.ImGui_ColorPicker3(ctx, "##folder_color", packed_color, r.ImGui_ColorEditFlags_DisplayHSV())
                    if changed then
                        local new_r = ((new_color >> 16) & 0xFF) / 255
                        local new_g = ((new_color >> 8) & 0xFF) / 255
                        local new_b = (new_color & 0xFF) / 255
                        local h, s, v = rgb_to_hsv(new_r, new_g, new_b)
                        file_location.custom_folder_colors[location] = {h = h, s = s, v = v}
                        save_options()
                    end
                    r.ImGui_EndMenu(ctx)
                end

                if file_location.custom_folder_colors[location] then
                    if r.ImGui_MenuItem(ctx, "Reset to Default Color") then
                        file_location.custom_folder_colors[location] = nil
                        save_options()
                    end
                end

                if r.ImGui_MenuItem(ctx, "Set Image...") then
                    local ok, picked = r.GetUserFileNameForRead(location .. sep, "Select folder image", ".png")
                    if ok and picked and picked ~= "" then
                        tkmb_thumb.forget(location)
                        file_location.custom_folder_images[location] = picked
                        save_options()
                    end
                end
                if file_location.custom_folder_images[location] then
                    -- Clearing the choice lets a cover.* in the folder take over again.
                    if r.ImGui_MenuItem(ctx, "Reset Image") then
                        tkmb_thumb.forget(location)
                        file_location.custom_folder_images[location] = nil
                        save_options()
                    end
                end

                r.ImGui_Separator(ctx)

                if r.ImGui_MenuItem(ctx, "Open in Explorer/Finder") then
                    local full_path = location
                    local command
                    if reaper.GetOS():match("Win") then
                        full_path = full_path:gsub("/", "\\")
                        command = string.format('explorer "%s"', full_path)
                    else
                        command = string.format('open "%s"', full_path)
                    end
                    os.execute(command)
                end

                render_lufs_folder_context_menu(location)

                if r.ImGui_MenuItem(ctx, "Clear Cache for this Folder") then
                    local cache_file = cache_dir .. "file_cache_" .. location:gsub("[^%w]", "_") .. ".json"
                    if reaper.file_exists(cache_file) then
                        os.remove(cache_file)
                        cache_mgmt.scan_message = "Cache cleared for this folder"
                        cache_mgmt.message_timer = os.time()
                        if file_location.current_location == location then
                            search_filter.cached_location = ""
                            search_filter.cached_flat_files = {}
                            cached_metadata = {}
                            category_cache = tkmb_catfix.fresh()
                            cached_cat_counts = {}
                            cached_cat_counts_loc = ""
                            cached_cat_filter = {}
                            cached_cat_filter_key = ""
                        end
                    else
                        cache_mgmt.scan_message = "No cache found for this folder"
                        cache_mgmt.message_timer = os.time()
                    end
                end

                if r.ImGui_MenuItem(ctx, "Refresh Folder Cache") then
                    if file_location.current_location == location then
                        refresh_file_cache(file_location.current_location)
                        search_filter.cached_location = ""
                        search_filter.cached_flat_files = {}
                        get_flat_file_list(file_location.current_location)

                        if not file_location.flat_view then
                            file_location.current_files = read_directory_recursive(file_location.current_location, false)
                        end
                    else
                        local cache_file = cache_dir .. "file_cache_" .. location:gsub("[^%w]", "_") .. ".json"
                        if reaper.file_exists(cache_file) then
                            os.remove(cache_file)
                        end
                        cache_mgmt.scan_message = "Cache will refresh when folder is opened"
                        cache_mgmt.message_timer = os.time()
                    end
                end

                r.ImGui_Separator(ctx)

                if r.ImGui_MenuItem(ctx, "Move Up") and i > 1 then
                    file_location.locations[i], file_location.locations[i-1] = file_location.locations[i-1], file_location.locations[i]
                    if file_location.selected_location_index == i then
                        file_location.selected_location_index = i - 1
                    elseif file_location.selected_location_index == i - 1 then
                        file_location.selected_location_index = i
                    end
                    save_locations()
                end
                if r.ImGui_MenuItem(ctx, "Move Down") and i < #file_location.locations then
                    file_location.locations[i], file_location.locations[i+1] = file_location.locations[i+1], file_location.locations[i]
                    if file_location.selected_location_index == i then
                        file_location.selected_location_index = i + 1
                    elseif file_location.selected_location_index == i + 1 then
                        file_location.selected_location_index = i
                    end
                    save_locations()
                end
                if r.ImGui_MenuItem(ctx, "Remove") then
                    table.remove(file_location.locations, i)
                    save_locations()
                    if i == file_location.selected_location_index then
                        file_location.selected_location_index = 1
                        file_location.current_location = file_location.locations[1] or ""
                        file_location.current_files = file_location.current_location ~= "" and read_directory_recursive(file_location.current_location) or {}
                    end
                end
                r.ImGui_EndPopup(ctx)
            end
        end
        local button_size = 24
        local pos_x, pos_y = r.ImGui_GetCursorScreenPos(ctx)
        local center_x = pos_x + total_width / 2
        local center_y = pos_y + button_size / 2
        if r.ImGui_InvisibleButton(ctx, "##AddLocation", total_width, button_size) then
            local retval, folder = r.JS_Dialog_BrowseForFolder("Select Folder", "")
            if retval and folder ~= "" then
                if not table.contains(file_location.locations, folder) then
                    table.insert(file_location.locations, folder)
                    save_locations()
                end
            end
        end
        local drawList = r.ImGui_GetWindowDrawList(ctx)
        local circle_color = r.ImGui_IsItemHovered(ctx) and 0x808080FF or 0x606060FF
        local radius = button_size * 0.4
        r.ImGui_DrawList_AddCircle(drawList, center_x, center_y, radius, circle_color, 0, 1.5)
        local plus_size = radius * 0.6
        r.ImGui_DrawList_AddLine(drawList,
            center_x - plus_size, center_y,
            center_x + plus_size, center_y,
            circle_color, 1.5)
        r.ImGui_DrawList_AddLine(drawList,
            center_x, center_y - plus_size,
            center_x, center_y + plus_size,
            circle_color, 1.5)
        r.ImGui_PopStyleColor(ctx, 3) 
        r.ImGui_PopStyleVar(ctx, 1)
    end

    if ui.current_view_mode == "collections" then
        local total_width = reaper.ImGui_GetContentRegionAvail(ctx)
        r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FrameRounding(), 3)

        local unselected_button_color = tkmb_tk.grey(ui_settings.button_brightness, 1.0)
        local button_text_color = tkmb_tk.grey(ui_settings.button_text_brightness, 1.0)
        local accent_color, accent_hover_color, accent_active_color, accent_text_color = tkmb_tags.selected_colors()

        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), accent_hover_color)
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonActive(), accent_active_color)
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), button_text_color)

        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), unselected_button_color)
        if r.ImGui_Button(ctx, "+ New group", total_width, ui_settings.button_height) then
            local rv, nn = r.GetUserInputs("New group", 1, "Group name:,extrawidth=200", "")
            if rv then
                local t = (nn or ""):gsub("^%s+", ""):gsub("%s+$", "")
                if t ~= "" and t ~= "Uncategorized" then
                    _ct_ensure_group_order(t)
                    local ct = file_location.collections_tree
                    ct.group_meta = ct.group_meta or {}
                    ct.group_meta[t] = ct.group_meta[t] or {}
                    save_collections_tree()
                end
            end
        end
        r.ImGui_PopStyleColor(ctx, 1)

        r.ImGui_Spacing(ctx)
        r.ImGui_Separator(ctx)
        r.ImGui_Spacing(ctx)

        local function ct_rgba32_to_rgb24(c) return (c >> 8) & 0xFFFFFF end
        local function ct_rgb24_to_rgba32(c) return ((c & 0xFFFFFF) << 8) | 0xFF end
        local function ct_darken(c, f)
            local r8 = math.floor(((c >> 24) & 0xFF) * f)
            local g8 = math.floor(((c >> 16) & 0xFF) * f)
            local b8 = math.floor(((c >> 8)  & 0xFF) * f)
            local a8 = c & 0xFF
            return (r8 << 24) | (g8 << 16) | (b8 << 8) | a8
        end
        local function ct_lighten(c, f)
            local r8 = (c >> 24) & 0xFF
            local g8 = (c >> 16) & 0xFF
            local b8 = (c >> 8)  & 0xFF
            local a8 = c & 0xFF
            r8 = math.floor(r8 + (255 - r8) * f)
            g8 = math.floor(g8 + (255 - g8) * f)
            b8 = math.floor(b8 + (255 - b8) * f)
            return (r8 << 24) | (g8 << 16) | (b8 << 8) | a8
        end
        local function ct_color_picker_menu(current_rgba32, on_pick, on_reset, opts)
            if r.ImGui_BeginMenu(ctx, "Set color") then
                local cur24 = current_rgba32 and ct_rgba32_to_rgb24(current_rgba32) or 0x4078A0
                local changed, new24 = r.ImGui_ColorPicker3(ctx, "##ct_color", cur24, r.ImGui_ColorEditFlags_DisplayHSV())
                if changed then on_pick(ct_rgb24_to_rgba32(new24)) end
                r.ImGui_EndMenu(ctx)
            end
            if opts and opts.on_inherit then
                if r.ImGui_MenuItem(ctx, "Inherit parent color", nil, opts.inherit_active and true or false) then
                    opts.on_inherit()
                end
            end
            if opts and opts.on_gradient then
                if r.ImGui_MenuItem(ctx, "Use gradient on children", nil, opts.gradient_active and true or false) then
                    opts.on_gradient()
                end
            end
            if current_rgba32 or (opts and opts.has_extra) then
                if r.ImGui_MenuItem(ctx, "Reset color") then on_reset() end
            end
        end

        local function ct_group_header_context(group)
            if r.ImGui_BeginPopupContextItem(ctx, "ctx_ctgroup_" .. group) then
                if r.ImGui_MenuItem(ctx, "New subgroup...") then
                    local rv, nn = r.GetUserInputs("New subgroup", 1, "Subgroup name:,extrawidth=200", "")
                    if rv then
                        local t = (nn or ""):gsub("^%s+", ""):gsub("%s+$", "")
                        if t ~= "" then
                            _ct_ensure_subgroup_order(group, t)
                            save_collections_tree()
                        end
                    end
                end                    r.ImGui_Separator(ctx)
                ct_color_picker_menu(
                    get_collections_group_color(group),
                    function(c) set_collections_group_color(group, c) end,
                    function()
                        local ct = file_location.collections_tree
                        ct.group_meta[group] = ct.group_meta[group] or {}
                        ct.group_meta[group].color = nil
                        ct.group_meta[group].gradient = nil
                        save_collections_tree()
                    end,
                    {
                        on_gradient = function()
                            local ct = file_location.collections_tree
                            ct.group_meta[group] = ct.group_meta[group] or {}
                            ct.group_meta[group].gradient = not ct.group_meta[group].gradient
                            save_collections_tree()
                        end,
                        gradient_active = (file_location.collections_tree.group_meta[group] or {}).gradient and true or false,
                        has_extra = (file_location.collections_tree.group_meta[group] or {}).gradient and true or false,
                    }
                )
                r.ImGui_Separator(ctx)
                if r.ImGui_MenuItem(ctx, "Move up") then move_collections_group(group, -1) end
                if r.ImGui_MenuItem(ctx, "Move down") then move_collections_group(group, 1) end
                if group ~= "Uncategorized" then
                    r.ImGui_Separator(ctx)
                    if r.ImGui_MenuItem(ctx, "Rename group...") then
                        local rv, nn = r.GetUserInputs("Rename group", 1, "New name:,extrawidth=200", group)
                        if rv then
                            local t = (nn or ""):gsub("^%s+", ""):gsub("%s+$", "")
                            if t ~= "" then rename_collections_group(group, t) end
                        end
                    end
                    if r.ImGui_BeginMenu(ctx, "Delete group") then
                        if r.ImGui_MenuItem(ctx, "Move items to Uncategorized") then
                            delete_collections_group(group, "move")
                            if file_location.collections_selected_group == group then
                                file_location.collections_selected_group = nil
                                file_location.collections_selected_subgroup = nil
                                file_location.collections_selected_subgroup2 = nil
                                file_location.current_files = {}
                                search_filter.cached_flat_files = {}
                                search_filter.filtered_files = {}
                            end
                        end
                        if r.ImGui_MenuItem(ctx, "Delete group AND all items") then
                            delete_collections_group(group, "delete_items")
                            if file_location.collections_selected_group == group then
                                file_location.collections_selected_group = nil
                                file_location.collections_selected_subgroup = nil
                                file_location.collections_selected_subgroup2 = nil
                                file_location.current_files = {}
                                search_filter.cached_flat_files = {}
                                search_filter.filtered_files = {}
                            end
                        end
                        r.ImGui_EndMenu(ctx)
                    end
                end
                r.ImGui_EndPopup(ctx)
            end
        end

        local function ct_subgroup_header_context(group, subgroup)
            if r.ImGui_BeginPopupContextItem(ctx, "ctx_ctsub_" .. group .. "__" .. subgroup) then
                if r.ImGui_MenuItem(ctx, "New sub-subgroup...") then
                    local rv, nn = r.GetUserInputs("New sub-subgroup", 1, "Sub-subgroup name:,extrawidth=200", "")
                    if rv then
                        local t = (nn or ""):gsub("^%s+", ""):gsub("%s+$", "")
                        if t ~= "" then
                            _ct_ensure_subgroup2_order(group, subgroup, t)
                            save_collections_tree()
                        end
                    end
                end
                if r.ImGui_MenuItem(ctx, "Rename subgroup...") then
                    local rv, nn = r.GetUserInputs("Rename subgroup", 1, "New name:,extrawidth=200", subgroup)
                    if rv then
                        local t = (nn or ""):gsub("^%s+", ""):gsub("%s+$", "")
                        if t ~= "" then rename_collections_subgroup(group, subgroup, t) end
                    end
                end
                r.ImGui_Separator(ctx)
                ct_color_picker_menu(
                    get_collections_subgroup_color(group, subgroup),
                    function(c)
                        local ct = file_location.collections_tree
                        local key = group .. "::" .. subgroup
                        ct.subgroup_meta[key] = ct.subgroup_meta[key] or {}
                        ct.subgroup_meta[key].inherit = nil
                        set_collections_subgroup_color(group, subgroup, c)
                    end,
                    function()
                        local ct = file_location.collections_tree
                        local key = group .. "::" .. subgroup
                        ct.subgroup_meta[key] = ct.subgroup_meta[key] or {}
                        ct.subgroup_meta[key].color = nil
                        ct.subgroup_meta[key].inherit = nil
                        ct.subgroup_meta[key].gradient = nil
                        save_collections_tree()
                    end,
                    {
                        on_inherit = function()
                            local ct = file_location.collections_tree
                            local key = group .. "::" .. subgroup
                            ct.subgroup_meta[key] = ct.subgroup_meta[key] or {}
                            ct.subgroup_meta[key].inherit = not ct.subgroup_meta[key].inherit
                            ct.subgroup_meta[key].color = nil
                            save_collections_tree()
                        end,
                        inherit_active = (file_location.collections_tree.subgroup_meta[group .. "::" .. subgroup] or {}).inherit and true or false,
                        on_gradient = function()
                            local ct = file_location.collections_tree
                            local key = group .. "::" .. subgroup
                            ct.subgroup_meta[key] = ct.subgroup_meta[key] or {}
                            ct.subgroup_meta[key].gradient = not ct.subgroup_meta[key].gradient
                            save_collections_tree()
                        end,
                        gradient_active = (file_location.collections_tree.subgroup_meta[group .. "::" .. subgroup] or {}).gradient and true or false,
                        has_extra = ((file_location.collections_tree.subgroup_meta[group .. "::" .. subgroup] or {}).inherit
                            or (file_location.collections_tree.subgroup_meta[group .. "::" .. subgroup] or {}).gradient) and true or false,
                    }
                )
                r.ImGui_Separator(ctx)
                if r.ImGui_MenuItem(ctx, "Move up") then move_collections_subgroup(group, subgroup, -1) end
                if r.ImGui_MenuItem(ctx, "Move down") then move_collections_subgroup(group, subgroup, 1) end
                r.ImGui_Separator(ctx)
                if r.ImGui_BeginMenu(ctx, "Delete subgroup") then
                    if r.ImGui_MenuItem(ctx, "Move items out of subgroup") then
                        delete_collections_subgroup(group, subgroup, "move")
                        if file_location.collections_selected_group == group and file_location.collections_selected_subgroup == subgroup then
                            file_location.collections_selected_subgroup = nil
                            file_location.collections_selected_subgroup2 = nil
                            apply_collections_selection(group, nil, nil)
                        end
                    end
                    if r.ImGui_MenuItem(ctx, "Delete subgroup AND all items") then
                        delete_collections_subgroup(group, subgroup, "delete_items")
                        if file_location.collections_selected_group == group and file_location.collections_selected_subgroup == subgroup then
                            file_location.collections_selected_group = nil
                            file_location.collections_selected_subgroup = nil
                            file_location.collections_selected_subgroup2 = nil
                            file_location.current_files = {}
                            search_filter.cached_flat_files = {}
                            search_filter.filtered_files = {}
                        end
                    end
                    r.ImGui_EndMenu(ctx)
                end
                r.ImGui_EndPopup(ctx)
            end
        end

        local function ct_subgroup2_header_context(group, subgroup, subgroup2)
            if r.ImGui_BeginPopupContextItem(ctx, "ctx_ctsub2_" .. group .. "__" .. subgroup .. "__" .. subgroup2) then
                if r.ImGui_MenuItem(ctx, "Rename sub-subgroup...") then
                    local rv, nn = r.GetUserInputs("Rename sub-subgroup", 1, "New name:,extrawidth=200", subgroup2)
                    if rv then
                        local t = (nn or ""):gsub("^%s+", ""):gsub("%s+$", "")
                        if t ~= "" then rename_collections_subgroup2(group, subgroup, subgroup2, t) end
                    end
                end
                r.ImGui_Separator(ctx)
                ct_color_picker_menu(
                    get_collections_subgroup2_color(group, subgroup, subgroup2),
                    function(c)
                        local ct = file_location.collections_tree
                        local key = group .. "::" .. subgroup .. "::" .. subgroup2
                        ct.subgroup2_meta[key] = ct.subgroup2_meta[key] or {}
                        ct.subgroup2_meta[key].inherit = nil
                        set_collections_subgroup2_color(group, subgroup, subgroup2, c)
                    end,
                    function()
                        local ct = file_location.collections_tree
                        local key = group .. "::" .. subgroup .. "::" .. subgroup2
                        ct.subgroup2_meta[key] = ct.subgroup2_meta[key] or {}
                        ct.subgroup2_meta[key].color = nil
                        ct.subgroup2_meta[key].inherit = nil
                        save_collections_tree()
                    end,
                    {
                        on_inherit = function()
                            local ct = file_location.collections_tree
                            local key = group .. "::" .. subgroup .. "::" .. subgroup2
                            ct.subgroup2_meta[key] = ct.subgroup2_meta[key] or {}
                            ct.subgroup2_meta[key].inherit = not ct.subgroup2_meta[key].inherit
                            ct.subgroup2_meta[key].color = nil
                            save_collections_tree()
                        end,
                        inherit_active = (file_location.collections_tree.subgroup2_meta[group .. "::" .. subgroup .. "::" .. subgroup2] or {}).inherit and true or false,
                        has_extra = (file_location.collections_tree.subgroup2_meta[group .. "::" .. subgroup .. "::" .. subgroup2] or {}).inherit and true or false,
                    }
                )
                r.ImGui_Separator(ctx)
                if r.ImGui_MenuItem(ctx, "Move up") then move_collections_subgroup2(group, subgroup, subgroup2, -1) end
                if r.ImGui_MenuItem(ctx, "Move down") then move_collections_subgroup2(group, subgroup, subgroup2, 1) end
                r.ImGui_Separator(ctx)
                if r.ImGui_BeginMenu(ctx, "Delete sub-subgroup") then
                    if r.ImGui_MenuItem(ctx, "Move items out of sub-subgroup") then
                        delete_collections_subgroup2(group, subgroup, subgroup2, "move")
                        if file_location.collections_selected_group == group
                            and file_location.collections_selected_subgroup == subgroup
                            and file_location.collections_selected_subgroup2 == subgroup2 then
                            file_location.collections_selected_subgroup2 = nil
                            apply_collections_selection(group, subgroup, nil)
                        end
                    end
                    if r.ImGui_MenuItem(ctx, "Delete sub-subgroup AND all items") then
                        delete_collections_subgroup2(group, subgroup, subgroup2, "delete_items")
                        if file_location.collections_selected_group == group
                            and file_location.collections_selected_subgroup == subgroup
                            and file_location.collections_selected_subgroup2 == subgroup2 then
                            file_location.collections_selected_subgroup2 = nil
                            file_location.current_files = {}
                            search_filter.cached_flat_files = {}
                            search_filter.filtered_files = {}
                        end
                    end
                    r.ImGui_EndMenu(ctx)
                end
                r.ImGui_EndPopup(ctx)
            end
        end

        local sel_g = file_location.collections_selected_group
        local sel_s = file_location.collections_selected_subgroup
        local sel_s2 = file_location.collections_selected_subgroup2

        local groups = get_collections_groups()
        for _, group in ipairs(groups) do
            local entries_no_sub = get_collections_items_in(group, nil, nil)
            local subgroups = get_collections_subgroups(group)
            local ct = file_location.collections_tree

            local total_count = #entries_no_sub
            for _, s in ipairs(subgroups) do
                total_count = total_count + #get_collections_items_in(group, s, nil)
                local sub2list = get_collections_subgroups2(group, s)
                for _, s2 in ipairs(sub2list) do
                    total_count = total_count + #get_collections_items_in(group, s, s2)
                end
            end

            if total_count > 0 or #subgroups > 0 or group == "Uncategorized" or ct.group_order then
                r.ImGui_PushID(ctx, "ctgrp_" .. group)
                local is_sel_g = (sel_g == group and (sel_s == nil or sel_s == ""))
                local node_flags = r.ImGui_TreeNodeFlags_DefaultOpen() | r.ImGui_TreeNodeFlags_SpanAvailWidth() | r.ImGui_TreeNodeFlags_Framed() | r.ImGui_TreeNodeFlags_OpenOnArrow() | r.ImGui_TreeNodeFlags_OpenOnDoubleClick()
                if is_sel_g then node_flags = node_flags | r.ImGui_TreeNodeFlags_Selected() end
                local header_label = group .. "  (" .. total_count .. ")"
                local g_color = get_collections_group_color(group)
                local g_pushed = 0
                if g_color then
                    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Header(),         g_color)
                    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_HeaderHovered(),  ct_darken(g_color, 0.85))
                    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_HeaderActive(),   ct_darken(g_color, 0.70))
                    g_pushed = 3
                end
                local open = r.ImGui_TreeNodeEx(ctx, "node_ctgrp_" .. group, header_label, node_flags)
                if r.ImGui_IsItemClicked(ctx) and not r.ImGui_IsItemToggledOpen(ctx) then
                    apply_collections_selection(group, nil, nil)
                end
                if g_pushed > 0 then r.ImGui_PopStyleColor(ctx, g_pushed) end
                ct_group_header_context(group)
                if open then
                    for i_sub, sub in ipairs(subgroups) do
                        r.ImGui_PushID(ctx, "ctsub_" .. sub)
                        local sub_entries = get_collections_items_in(group, sub, nil)
                        local subgroups2 = get_collections_subgroups2(group, sub)
                        local is_sel_s = (sel_g == group and sel_s == sub and (sel_s2 == nil or sel_s2 == ""))
                        local has_sub2 = #subgroups2 > 0
                        local sub_flags = r.ImGui_TreeNodeFlags_SpanAvailWidth() | r.ImGui_TreeNodeFlags_Framed() | r.ImGui_TreeNodeFlags_OpenOnArrow() | r.ImGui_TreeNodeFlags_OpenOnDoubleClick()
                        if not has_sub2 then
                            sub_flags = sub_flags | r.ImGui_TreeNodeFlags_Leaf() | r.ImGui_TreeNodeFlags_NoTreePushOnOpen()
                        else
                            sub_flags = sub_flags | r.ImGui_TreeNodeFlags_DefaultOpen()
                        end
                        if is_sel_s then sub_flags = sub_flags | r.ImGui_TreeNodeFlags_Selected() end
                        local sub_total = #sub_entries
                        for _, s2 in ipairs(subgroups2) do
                            sub_total = sub_total + #get_collections_items_in(group, sub, s2)
                        end
                        local sub_label = sub .. "  (" .. sub_total .. ")"
                        local s_color = get_collections_subgroup_color(group, sub)
                        if not s_color then
                            local smeta = ct.subgroup_meta and ct.subgroup_meta[group .. "::" .. sub] or nil
                            local inherit = smeta and smeta.inherit
                            local gmeta = ct.group_meta and ct.group_meta[group] or nil
                            local gradient = gmeta and gmeta.gradient
                            local p_color = gmeta and gmeta.color
                            if p_color and (gradient or inherit) then
                                if gradient then
                                    local total = math.max(#subgroups, 1)
                                    local f = (i_sub / (total + 1)) * 0.55
                                    s_color = ct_lighten(p_color, f)
                                else
                                    s_color = p_color
                                end
                            end
                        end
                        local s_pushed = 0
                        if s_color then
                            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Header(),         s_color)
                            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_HeaderHovered(),  ct_darken(s_color, 0.85))
                            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_HeaderActive(),   ct_darken(s_color, 0.70))
                            s_pushed = 3
                        end
                        local sub_open = r.ImGui_TreeNodeEx(ctx, "node_ctsub_" .. sub, sub_label, sub_flags)
                        if r.ImGui_IsItemClicked(ctx) and not r.ImGui_IsItemToggledOpen(ctx) then
                            apply_collections_selection(group, sub, nil)
                        end
                        if s_pushed > 0 then r.ImGui_PopStyleColor(ctx, s_pushed) end
                        ct_subgroup_header_context(group, sub)
                        if has_sub2 and sub_open then
                            local sub_gmeta = ct.subgroup_meta and ct.subgroup_meta[group .. "::" .. sub] or nil
                            local sub_gradient = sub_gmeta and sub_gmeta.gradient
                            for i_sub2, sub2 in ipairs(subgroups2) do
                                r.ImGui_PushID(ctx, "ctsub2_" .. sub2)
                                local sub2_entries = get_collections_items_in(group, sub, sub2)
                                local is_sel_s2 = (sel_g == group and sel_s == sub and sel_s2 == sub2)
                                local sub2_flags = r.ImGui_TreeNodeFlags_SpanAvailWidth() | r.ImGui_TreeNodeFlags_Framed() | r.ImGui_TreeNodeFlags_Leaf() | r.ImGui_TreeNodeFlags_NoTreePushOnOpen()
                                if is_sel_s2 then sub2_flags = sub2_flags | r.ImGui_TreeNodeFlags_Selected() end
                                local sub2_label = sub2 .. "  (" .. #sub2_entries .. ")"
                                local s2_color = get_collections_subgroup2_color(group, sub, sub2)
                                if not s2_color then
                                    local s2meta = ct.subgroup2_meta and ct.subgroup2_meta[group .. "::" .. sub .. "::" .. sub2] or nil
                                    local s2_inherit = s2meta and s2meta.inherit
                                    if s_color and (sub_gradient or s2_inherit) then
                                        if sub_gradient then
                                            local total2 = math.max(#subgroups2, 1)
                                            local f2 = (i_sub2 / (total2 + 1)) * 0.55
                                            s2_color = ct_lighten(s_color, f2)
                                        else
                                            s2_color = s_color
                                        end
                                    end
                                end
                                local s2_pushed = 0
                                if s2_color then
                                    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Header(),         s2_color)
                                    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_HeaderHovered(),  ct_darken(s2_color, 0.85))
                                    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_HeaderActive(),   ct_darken(s2_color, 0.70))
                                    s2_pushed = 3
                                end
                                r.ImGui_TreeNodeEx(ctx, "node_ctsub2_" .. sub2, sub2_label, sub2_flags)
                                if r.ImGui_IsItemClicked(ctx) then
                                    apply_collections_selection(group, sub, sub2)
                                end
                                if s2_pushed > 0 then r.ImGui_PopStyleColor(ctx, s2_pushed) end
                                ct_subgroup2_header_context(group, sub, sub2)
                                r.ImGui_PopID(ctx)
                            end
                            r.ImGui_TreePop(ctx)
                        end
                        r.ImGui_PopID(ctx)
                    end
                    r.ImGui_TreePop(ctx)
                end
                r.ImGui_PopID(ctx)
            end
        end

        r.ImGui_PopStyleColor(ctx, 3)
        r.ImGui_PopStyleVar(ctx, 1)
    end

    if ui.current_view_mode == "auto" then
        local total_width = reaper.ImGui_GetContentRegionAvail(ctx)
        r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FrameRounding(), 3)

        local unselected_button_color = tkmb_tk.grey(ui_settings.button_brightness, 1.0)
        local button_text_color = tkmb_tk.grey(ui_settings.button_text_brightness, 1.0)
        local accent_color, accent_hover_color, accent_active_color, accent_text_color = tkmb_tags.selected_colors()

        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), accent_hover_color)
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonActive(), accent_active_color)
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), button_text_color)

        local all_selected = (ui.auto_selected_category == "All")
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), all_selected and accent_color or unselected_button_color)
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), all_selected and accent_text_color or button_text_color)
        if r.ImGui_Button(ctx, "All", total_width, 0) then
            ui.auto_selected_category = "All"
            clear_sort_cache()
            cached_cat_filter = {}
            cached_cat_filter_key = ""
        end
        r.ImGui_PopStyleColor(ctx, 2)

        r.ImGui_Spacing(ctx)

        local src_name = ui.auto_source_location:match("([^/\\]+)[/\\]?$") or "No source"
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_FrameBg(), unselected_button_color)
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_FrameBgHovered(), accent_hover_color)
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_PopupBg(), tkmb_tk.grey(ui_settings.window_bg_brightness, ui_settings.window_opacity))
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Header(), hsv_to_color(ui_settings.accent_hue, 1.0, 1.0, 0.4))
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_HeaderHovered(), accent_hover_color)
        local avail = r.ImGui_GetContentRegionAvail(ctx)
        r.ImGui_PushItemWidth(ctx, avail)
        if r.ImGui_BeginCombo(ctx, "##auto_source", src_name) then
            for i, location in ipairs(file_location.locations) do
                local loc_name = file_location.custom_folder_names[location] or (location:match("([^/\\]+)[/\\]?$") or location)
                local is_sel = (ui.auto_source_location == location)
                if r.ImGui_Selectable(ctx, loc_name, is_sel) then
                    ui.auto_source_location = location
                    ui.auto_source_index = i
                    file_location.current_location = location
                    file_location.selected_location_index = i
                    category_cache = tkmb_catfix.fresh()
                    cached_cat_counts = {}
                    cached_cat_counts_loc = ""
                    cached_cat_filter = {}
                    cached_cat_filter_key = ""
                    clear_sort_cache()
                    local flat = get_flat_file_list(location)
                    search_filter.filtered_files = flat
                    search_filter.cached_flat_files = flat
                    search_filter.cached_location = location
                    build_category_counts(flat)
                    save_options()
                end
            end
            r.ImGui_EndCombo(ctx)
        end
        r.ImGui_PopItemWidth(ctx)
        r.ImGui_PopStyleColor(ctx, 5)

        r.ImGui_Spacing(ctx)
        r.ImGui_SeparatorText(ctx, "Categories")

        local cat_order = categorizer.get_category_order()
        local cat_colors = categorizer.get_all_colors()

        if cached_cat_counts_loc ~= search_filter.cached_location then
            build_category_counts(search_filter.cached_flat_files or {})
        end
        local cat_counts = cached_cat_counts

        for _, cat in ipairs(cat_order) do
            local count = cat_counts[cat] or 0
            if count > 0 then
                local is_selected = (ui.auto_selected_category == cat)
                local cat_col = cat_colors[cat] or 0x78909CFF
                local btn_color = is_selected and accent_color or unselected_button_color

                r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), btn_color)
                r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), is_selected and accent_text_color or button_text_color)

                local dl = r.ImGui_GetWindowDrawList(ctx)
                local cx, cy = r.ImGui_GetCursorScreenPos(ctx)

                local label = cat:sub(1,1):upper() .. cat:sub(2) .. "  (" .. count .. ")"
                if r.ImGui_Button(ctx, label, total_width, 0) then
                    ui.auto_selected_category = cat
                    clear_sort_cache()
                    cached_cat_filter = {}
                    cached_cat_filter_key = ""
                end

                r.ImGui_DrawList_AddCircleFilled(dl, cx + 8, cy + 10, 4, cat_col)

                r.ImGui_PopStyleColor(ctx, 2)
            end
        end

        local other_count = cat_counts["other"] or 0
        if other_count > 0 then
            r.ImGui_Spacing(ctx)
            r.ImGui_Separator(ctx)
            local is_selected = (ui.auto_selected_category == "other")
            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), is_selected and accent_color or unselected_button_color)
            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), is_selected and accent_text_color or button_text_color)
            local label = "Other  (" .. other_count .. ")"
            if r.ImGui_Button(ctx, label, total_width, 0) then
                ui.auto_selected_category = "other"
                clear_sort_cache()
                cached_cat_filter = {}
                cached_cat_filter_key = ""
            end
            r.ImGui_PopStyleColor(ctx, 2)
        end

        r.ImGui_PopStyleColor(ctx, 3)
        r.ImGui_PopStyleVar(ctx, 1)
    end

    if ui.current_view_mode == "searches" then
        local total_width = reaper.ImGui_GetContentRegionAvail(ctx)
        r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FrameRounding(), 3)

        local unselected_button_color = tkmb_tk.grey(ui_settings.button_brightness, 1.0)
        local button_text_color = tkmb_tk.grey(ui_settings.button_text_brightness, 1.0)
        local accent_color, accent_hover_color, accent_active_color, accent_text_color = tkmb_tags.selected_colors()

        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), accent_hover_color)
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonActive(), accent_active_color)
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), button_text_color)

        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), unselected_button_color)
        local plus_btn_size = ui_settings.button_height
        local save_btn_w = total_width - plus_btn_size - 6
        if r.ImGui_Button(ctx, "+ Save current search", save_btn_w, ui_settings.button_height) then
            local retval, csv = r.GetUserInputs("Save Search", 4,
                "Name:,Group (optional):,Subgroup (optional):,Sub-subgroup (optional):,extrawidth=200", ",,,")
            if retval then
                local fields = {}
                for f in (csv .. ","):gmatch("(.-),") do fields[#fields+1] = f end
                local nm   = (fields[1] or ""):gsub("^%s+", ""):gsub("%s+$", "")
                local gr   = (fields[2] or ""):gsub("^%s+", ""):gsub("%s+$", "")
                local sgr  = (fields[3] or ""):gsub("^%s+", ""):gsub("%s+$", "")
                local sgr2 = (fields[4] or ""):gsub("^%s+", ""):gsub("%s+$", "")
                if nm == "" then
                    r.ShowMessageBox("Please enter a name", "Save Search", 0)
                else
                    if gr == "" then gr = "Uncategorized" end
                    if sgr == "" then sgr = nil end
                    if sgr2 == "" then sgr2 = nil end
                    local ok, err = add_saved_search(nm, gr, sgr, sgr2)
                    if not ok then
                        r.ShowMessageBox(err or "Could not save search", "Save Search", 0)
                    end
                end
            end
        end
        r.ImGui_SameLine(ctx)
        local plus_cx, plus_cy = r.ImGui_GetCursorScreenPos(ctx)
        local plus_clicked = r.ImGui_InvisibleButton(ctx, "##new_group_btn", plus_btn_size, ui_settings.button_height)
        if r.ImGui_IsItemHovered(ctx) then
            r.ImGui_SetTooltip(ctx, "New group")
        end
        do
            local dl = r.ImGui_GetWindowDrawList(ctx)
            local accent = hsv_to_color(ui_settings.accent_hue, 0.8, 0.9)
            local hover  = hsv_to_color(ui_settings.accent_hue, 1.0, 1.0)
            local col = r.ImGui_IsItemHovered(ctx) and hover or accent
            local cxp = plus_cx + plus_btn_size * 0.5
            local cyp = plus_cy + ui_settings.button_height * 0.5
            local rad = math.min(plus_btn_size, ui_settings.button_height) * 0.42
            r.ImGui_DrawList_AddCircle(dl, cxp, cyp, rad, col, 24, 1.5)
            local pl = rad * 0.55
            r.ImGui_DrawList_AddLine(dl, cxp - pl, cyp, cxp + pl, cyp, col, 2)
            r.ImGui_DrawList_AddLine(dl, cxp, cyp - pl, cxp, cyp + pl, col, 2)
        end
        if plus_clicked then
            local rv, nn = r.GetUserInputs("New group", 1, "Group name:,extrawidth=200", "")
            if rv then
                local t = (nn or ""):gsub("^%s+", ""):gsub("%s+$", "")
                if t ~= "" and t ~= "Uncategorized" then
                    _ss_ensure_group_order(t)
                    saved_searches.group_meta = saved_searches.group_meta or {}
                    saved_searches.group_meta[t] = saved_searches.group_meta[t] or {}
                    save_saved_searches()
                end
            end
        end
        r.ImGui_PopStyleColor(ctx, 1)

        r.ImGui_Spacing(ctx)
        r.ImGui_Separator(ctx)
        r.ImGui_Spacing(ctx)

        if #saved_searches.items == 0 then
            local muted = tkmb_tk.grey(ui_settings.text_brightness * 0.6, 1.0)
            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), muted)
            r.ImGui_TextWrapped(ctx, "No saved searches yet. Type a query in the search box, then click '+ Save current search'.")
            r.ImGui_PopStyleColor(ctx, 1)
        end

        local mode_icon = { folders = "[F]", collections = "[C]", auto = "[A]", searches = "[S]" }

        local function render_saved_search_item(i, item)
            r.ImGui_PushID(ctx, "saved_search_" .. i)
            local is_renaming = (saved_searches.renaming_index == i)
            if is_renaming then
                if not saved_searches.renaming_initialized then
                    ui_settings.rename_inline_text = item.name
                    saved_searches.renaming_initialized = true
                end
                r.ImGui_PushItemWidth(ctx, total_width - 260)
                local enter_pressed, new_inline = tkmb_name_input("##saved_search_rename", ui_settings.rename_inline_text)
                ui_settings.rename_inline_text = new_inline
                r.ImGui_PopItemWidth(ctx)
                r.ImGui_SameLine(ctx)
                local trimmed = ui_settings.rename_inline_text:gsub("^%s+", ""):gsub("%s+$", "")
                local ok_disabled = (trimmed == "")
                if ok_disabled then r.ImGui_BeginDisabled(ctx, true) end
                local ok_clicked = r.ImGui_Button(ctx, "OK", 120, ui_settings.button_height)
                if ok_disabled then r.ImGui_EndDisabled(ctx) end
                r.ImGui_SameLine(ctx)
                local cancel_clicked = r.ImGui_Button(ctx, "Cancel", 120, ui_settings.button_height)
                if (ok_clicked or enter_pressed) and not ok_disabled then
                    if trimmed ~= item.name then
                        local ok, err = rename_saved_search(i, trimmed)
                        if not ok then
                            r.ShowMessageBox(err or "Rename failed", "Rename", 0)
                        end
                    end
                    saved_searches.renaming_index = nil
                    saved_searches.renaming_initialized = false
                    ui_settings.rename_inline_text = ""
                elseif cancel_clicked then
                    saved_searches.renaming_index = nil
                    saved_searches.renaming_initialized = false
                    ui_settings.rename_inline_text = ""
                end
            else
                local item_btn_color = saved_searches._current_item_color
                if item_btn_color then
                    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(),        item_btn_color)
                    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), ss_lighten(item_btn_color, 0.18))
                    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonActive(),  ss_darken(item_btn_color, 0.80))
                else
                    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), unselected_button_color)
                end
                local prefix = mode_icon[item.view_mode or "folders"] or "[?]"
                local term_preview = (item.search_term ~= nil and item.search_term ~= "") and item.search_term or "(no text)"
                local label = prefix .. " " .. item.name .. "  -  " .. term_preview
                local avail_w = r.ImGui_GetContentRegionAvail(ctx)
                if not avail_w or avail_w < 80 then avail_w = total_width end
                if r.ImGui_Button(ctx, label, avail_w, ui_settings.button_height) then
                    apply_saved_search(i)
                end
                if item_btn_color then
                    r.ImGui_PopStyleColor(ctx, 3)
                else
                    r.ImGui_PopStyleColor(ctx, 1)
                end

                if r.ImGui_BeginPopupContextItem(ctx) then
                    if r.ImGui_MenuItem(ctx, "Apply") then
                        apply_saved_search(i)
                    end
                    if r.ImGui_MenuItem(ctx, "Rename") then
                        saved_searches.renaming_index = i
                        saved_searches.renaming_initialized = false
                    end
                    if r.ImGui_MenuItem(ctx, "Update with current search") then
                        local updated = snapshot_current_search(item.name, item.group, item.subgroup, item.subgroup2)
                        saved_searches.items[i] = updated
                        save_saved_searches()
                    end
                    r.ImGui_Separator(ctx)
                    if r.ImGui_BeginMenu(ctx, "Move to group") then
                        local groups = get_saved_search_groups()
                        for _, g in ipairs(groups) do
                            local sel = (item.group or "Uncategorized") == g
                            if r.ImGui_MenuItem(ctx, g, nil, sel) then
                                move_saved_search(i, g, nil, nil)
                            end
                        end
                        r.ImGui_Separator(ctx)
                        if r.ImGui_MenuItem(ctx, "New group...") then
                            local rv, nn = r.GetUserInputs("New group", 1, "Group name:,extrawidth=200", "")
                            if rv then
                                local t = (nn or ""):gsub("^%s+", ""):gsub("%s+$", "")
                                if t ~= "" then move_saved_search(i, t, nil, nil) end
                            end
                        end
                        r.ImGui_EndMenu(ctx)
                    end
                    if r.ImGui_BeginMenu(ctx, "Move to subgroup") then
                        local cur_group = item.group or "Uncategorized"
                        local subs = get_saved_search_subgroups(cur_group)
                        if r.ImGui_MenuItem(ctx, "(none)", nil, item.subgroup == nil) then
                            move_saved_search(i, cur_group, nil, nil)
                        end
                        for _, s in ipairs(subs) do
                            local sel = item.subgroup == s and item.subgroup2 == nil
                            if r.ImGui_MenuItem(ctx, s, nil, sel) then
                                move_saved_search(i, cur_group, s, nil)
                            end
                        end
                        r.ImGui_Separator(ctx)
                        if r.ImGui_MenuItem(ctx, "New subgroup...") then
                            local rv, nn = r.GetUserInputs("New subgroup", 1, "Subgroup name:,extrawidth=200", "")
                            if rv then
                                local t = (nn or ""):gsub("^%s+", ""):gsub("%s+$", "")
                                if t ~= "" then move_saved_search(i, cur_group, t, nil) end
                            end
                        end
                        r.ImGui_EndMenu(ctx)
                    end
                    if r.ImGui_BeginMenu(ctx, "Move to sub-subgroup") then
                        local cur_group = item.group or "Uncategorized"
                        local cur_sub = item.subgroup
                        if not cur_sub then
                            r.ImGui_MenuItem(ctx, "(select subgroup first)", nil, false, false)
                        else
                            local subs2 = get_saved_search_subgroups2(cur_group, cur_sub)
                            if r.ImGui_MenuItem(ctx, "(none)", nil, item.subgroup2 == nil) then
                                move_saved_search(i, cur_group, cur_sub, nil)
                            end
                            for _, s2 in ipairs(subs2) do
                                local sel = item.subgroup2 == s2
                                if r.ImGui_MenuItem(ctx, s2, nil, sel) then
                                    move_saved_search(i, cur_group, cur_sub, s2)
                                end
                            end
                            r.ImGui_Separator(ctx)
                            if r.ImGui_MenuItem(ctx, "New sub-subgroup...") then
                                local rv, nn = r.GetUserInputs("New sub-subgroup", 1, "Sub-subgroup name:,extrawidth=200", "")
                                if rv then
                                    local t = (nn or ""):gsub("^%s+", ""):gsub("%s+$", "")
                                    if t ~= "" then move_saved_search(i, cur_group, cur_sub, t) end
                                end
                            end
                        end
                        r.ImGui_EndMenu(ctx)
                    end
                    r.ImGui_Separator(ctx)
                    local delete_clicked = false
                    if r.ImGui_MenuItem(ctx, "Delete") then
                        delete_clicked = true
                    end
                    r.ImGui_EndPopup(ctx)
                    if delete_clicked then
                        delete_saved_search(i)
                        r.ImGui_PopID(ctx)
                        return false
                    end
                end
            end
            r.ImGui_PopID(ctx)
            return true
        end

        local function ss_rgb24_to_rgba32(c) return ((c & 0xFFFFFF) << 8) | 0xFF end
        local function ss_rgba32_to_rgb24(c) return (c >> 8) & 0xFFFFFF end
        function ss_darken(c, f)
            local r8 = math.floor(((c >> 24) & 0xFF) * f)
            local g8 = math.floor(((c >> 16) & 0xFF) * f)
            local b8 = math.floor(((c >> 8)  & 0xFF) * f)
            local a8 = c & 0xFF
            return (r8 << 24) | (g8 << 16) | (b8 << 8) | a8
        end
        function ss_lighten(c, f)
            local r8 = (c >> 24) & 0xFF
            local g8 = (c >> 16) & 0xFF
            local b8 = (c >> 8)  & 0xFF
            local a8 = c & 0xFF
            r8 = math.floor(r8 + (255 - r8) * f)
            g8 = math.floor(g8 + (255 - g8) * f)
            b8 = math.floor(b8 + (255 - b8) * f)
            return (r8 << 24) | (g8 << 16) | (b8 << 8) | a8
        end

        local function ss_color_picker_menu(current_rgba32, on_pick, on_reset, opts)
            if r.ImGui_BeginMenu(ctx, "Set color") then
                local cur24 = current_rgba32 and ss_rgba32_to_rgb24(current_rgba32) or 0x4078A0
                local changed, new24 = r.ImGui_ColorPicker3(ctx, "##ss_color", cur24, r.ImGui_ColorEditFlags_DisplayHSV())
                if changed then on_pick(ss_rgb24_to_rgba32(new24)) end
                r.ImGui_EndMenu(ctx)
            end
            if opts and opts.on_inherit then
                if r.ImGui_MenuItem(ctx, "Inherit parent color", nil, opts.inherit_active and true or false) then
                    opts.on_inherit()
                end
            end
            if opts and opts.on_gradient then
                if r.ImGui_MenuItem(ctx, "Use gradient on children", nil, opts.gradient_active and true or false) then
                    opts.on_gradient()
                end
            end
            if current_rgba32 or (opts and opts.has_extra) then
                if r.ImGui_MenuItem(ctx, "Reset color") then on_reset() end
            end
        end

        local function group_header_context(group)
            if r.ImGui_BeginPopupContextItem(ctx, "ctx_group_" .. group) then
                if r.ImGui_MenuItem(ctx, "New subgroup...") then
                    local rv, nn = r.GetUserInputs("New subgroup", 1, "Subgroup name:,extrawidth=200", "")
                    if rv then
                        local t = (nn or ""):gsub("^%s+", ""):gsub("%s+$", "")
                        if t ~= "" then
                            _ss_ensure_subgroup_order(group, t)
                            save_saved_searches()
                        end
                    end
                end
                r.ImGui_Separator(ctx)
                ss_color_picker_menu(
                    get_saved_search_group_color(group),
                    function(c) set_saved_search_group_color(group, c) end,
                    function()
                        saved_searches.group_meta[group] = saved_searches.group_meta[group] or {}
                        saved_searches.group_meta[group].color = nil
                        saved_searches.group_meta[group].gradient = nil
                        save_saved_searches()
                    end,
                    {
                        on_gradient = function()
                            saved_searches.group_meta[group] = saved_searches.group_meta[group] or {}
                            saved_searches.group_meta[group].gradient = not saved_searches.group_meta[group].gradient
                            save_saved_searches()
                        end,
                        gradient_active = (saved_searches.group_meta[group] or {}).gradient and true or false,
                        has_extra = (saved_searches.group_meta[group] or {}).gradient and true or false,
                    }
                )
                r.ImGui_Separator(ctx)
                if r.ImGui_MenuItem(ctx, "Move up") then
                    move_saved_search_group(group, -1)
                end
                if r.ImGui_MenuItem(ctx, "Move down") then
                    move_saved_search_group(group, 1)
                end
                if group ~= "Uncategorized" then
                    r.ImGui_Separator(ctx)
                    if r.ImGui_MenuItem(ctx, "Rename group...") then
                        local rv, nn = r.GetUserInputs("Rename group", 1, "New name:,extrawidth=200", group)
                        if rv then
                            local t = (nn or ""):gsub("^%s+", ""):gsub("%s+$", "")
                            if t ~= "" then rename_saved_search_group(group, t) end
                        end
                    end
                    if r.ImGui_BeginMenu(ctx, "Delete group") then
                        if r.ImGui_MenuItem(ctx, "Move items to Uncategorized") then
                            delete_saved_search_group(group, "move")
                        end
                        if r.ImGui_MenuItem(ctx, "Delete group AND all items") then
                            delete_saved_search_group(group, "delete_items")
                        end
                        r.ImGui_EndMenu(ctx)
                    end
                end
                r.ImGui_EndPopup(ctx)
            end
        end

        local function subgroup_header_context(group, subgroup)
            if r.ImGui_BeginPopupContextItem(ctx, "ctx_sub_" .. group .. "__" .. subgroup) then
                if r.ImGui_MenuItem(ctx, "New sub-subgroup...") then
                    local rv, nn = r.GetUserInputs("New sub-subgroup", 1, "Sub-subgroup name:,extrawidth=200", "")
                    if rv then
                        local t = (nn or ""):gsub("^%s+", ""):gsub("%s+$", "")
                        if t ~= "" then
                            _ss_ensure_subgroup2_order(group, subgroup, t)
                            save_saved_searches()
                        end
                    end
                end
                if r.ImGui_MenuItem(ctx, "Rename subgroup...") then
                    local rv, nn = r.GetUserInputs("Rename subgroup", 1, "New name:,extrawidth=200", subgroup)
                    if rv then
                        local t = (nn or ""):gsub("^%s+", ""):gsub("%s+$", "")
                        if t ~= "" then rename_saved_search_subgroup(group, subgroup, t) end
                    end
                end
                r.ImGui_Separator(ctx)
                ss_color_picker_menu(
                    get_saved_search_subgroup_color(group, subgroup),
                    function(c)
                        local key = group .. "::" .. subgroup
                        saved_searches.subgroup_meta[key] = saved_searches.subgroup_meta[key] or {}
                        saved_searches.subgroup_meta[key].inherit = nil
                        set_saved_search_subgroup_color(group, subgroup, c)
                    end,
                    function()
                        local key = group .. "::" .. subgroup
                        saved_searches.subgroup_meta[key] = saved_searches.subgroup_meta[key] or {}
                        saved_searches.subgroup_meta[key].color = nil
                        saved_searches.subgroup_meta[key].inherit = nil
                        saved_searches.subgroup_meta[key].gradient = nil
                        save_saved_searches()
                    end,
                    {
                        on_inherit = function()
                            local key = group .. "::" .. subgroup
                            saved_searches.subgroup_meta[key] = saved_searches.subgroup_meta[key] or {}
                            saved_searches.subgroup_meta[key].inherit = not saved_searches.subgroup_meta[key].inherit
                            saved_searches.subgroup_meta[key].color = nil
                            save_saved_searches()
                        end,
                        inherit_active = (saved_searches.subgroup_meta[group .. "::" .. subgroup] or {}).inherit and true or false,
                        on_gradient = function()
                            local key = group .. "::" .. subgroup
                            saved_searches.subgroup_meta[key] = saved_searches.subgroup_meta[key] or {}
                            saved_searches.subgroup_meta[key].gradient = not saved_searches.subgroup_meta[key].gradient
                            save_saved_searches()
                        end,
                        gradient_active = (saved_searches.subgroup_meta[group .. "::" .. subgroup] or {}).gradient and true or false,
                        has_extra = ((saved_searches.subgroup_meta[group .. "::" .. subgroup] or {}).inherit
                            or (saved_searches.subgroup_meta[group .. "::" .. subgroup] or {}).gradient) and true or false,
                    }
                )
                r.ImGui_Separator(ctx)
                if r.ImGui_MenuItem(ctx, "Move up") then
                    move_saved_search_subgroup(group, subgroup, -1)
                end
                if r.ImGui_MenuItem(ctx, "Move down") then
                    move_saved_search_subgroup(group, subgroup, 1)
                end
                r.ImGui_Separator(ctx)
                if r.ImGui_BeginMenu(ctx, "Delete subgroup") then
                    if r.ImGui_MenuItem(ctx, "Move items out of subgroup") then
                        delete_saved_search_subgroup(group, subgroup, "move")
                    end
                    if r.ImGui_MenuItem(ctx, "Delete subgroup AND all items") then
                        delete_saved_search_subgroup(group, subgroup, "delete_items")
                    end
                    r.ImGui_EndMenu(ctx)
                end
                r.ImGui_EndPopup(ctx)
            end
        end

        local function subgroup2_header_context(group, subgroup, subgroup2)
            if r.ImGui_BeginPopupContextItem(ctx, "ctx_sub2_" .. group .. "__" .. subgroup .. "__" .. subgroup2) then
                if r.ImGui_MenuItem(ctx, "Rename sub-subgroup...") then
                    local rv, nn = r.GetUserInputs("Rename sub-subgroup", 1, "New name:,extrawidth=200", subgroup2)
                    if rv then
                        local t = (nn or ""):gsub("^%s+", ""):gsub("%s+$", "")
                        if t ~= "" then rename_saved_search_subgroup2(group, subgroup, subgroup2, t) end
                    end
                end
                r.ImGui_Separator(ctx)
                ss_color_picker_menu(
                    get_saved_search_subgroup2_color(group, subgroup, subgroup2),
                    function(c)
                        local key = group .. "::" .. subgroup .. "::" .. subgroup2
                        saved_searches.subgroup2_meta[key] = saved_searches.subgroup2_meta[key] or {}
                        saved_searches.subgroup2_meta[key].inherit = nil
                        set_saved_search_subgroup2_color(group, subgroup, subgroup2, c)
                    end,
                    function()
                        local key = group .. "::" .. subgroup .. "::" .. subgroup2
                        saved_searches.subgroup2_meta[key] = saved_searches.subgroup2_meta[key] or {}
                        saved_searches.subgroup2_meta[key].color = nil
                        saved_searches.subgroup2_meta[key].inherit = nil
                        save_saved_searches()
                    end,
                    {
                        on_inherit = function()
                            local key = group .. "::" .. subgroup .. "::" .. subgroup2
                            saved_searches.subgroup2_meta[key] = saved_searches.subgroup2_meta[key] or {}
                            saved_searches.subgroup2_meta[key].inherit = not saved_searches.subgroup2_meta[key].inherit
                            saved_searches.subgroup2_meta[key].color = nil
                            save_saved_searches()
                        end,
                        inherit_active = (saved_searches.subgroup2_meta[group .. "::" .. subgroup .. "::" .. subgroup2] or {}).inherit and true or false,
                        has_extra = (saved_searches.subgroup2_meta[group .. "::" .. subgroup .. "::" .. subgroup2] or {}).inherit and true or false,
                    }
                )
                r.ImGui_Separator(ctx)
                if r.ImGui_MenuItem(ctx, "Move up") then
                    move_saved_search_subgroup2(group, subgroup, subgroup2, -1)
                end
                if r.ImGui_MenuItem(ctx, "Move down") then
                    move_saved_search_subgroup2(group, subgroup, subgroup2, 1)
                end
                r.ImGui_Separator(ctx)
                if r.ImGui_BeginMenu(ctx, "Delete sub-subgroup") then
                    if r.ImGui_MenuItem(ctx, "Move items out of sub-subgroup") then
                        delete_saved_search_subgroup2(group, subgroup, subgroup2, "move")
                    end
                    if r.ImGui_MenuItem(ctx, "Delete sub-subgroup AND all items") then
                        delete_saved_search_subgroup2(group, subgroup, subgroup2, "delete_items")
                    end
                    r.ImGui_EndMenu(ctx)
                end
                r.ImGui_EndPopup(ctx)
            end
        end

        local groups = get_saved_search_groups()
        for _, group in ipairs(groups) do
            local entries_no_sub = get_saved_searches_in(group, nil, nil)
            local subgroups = get_saved_search_subgroups(group)
            local extra_subs = saved_searches._new_empty_subgroups and saved_searches._new_empty_subgroups[group] or nil
            if extra_subs then
                for s, _ in pairs(extra_subs) do
                    local found = false
                    for _, exist in ipairs(subgroups) do if exist == s then found = true break end end
                    if not found then subgroups[#subgroups+1] = s end
                end
                table.sort(subgroups, function(a, b) return a:lower() < b:lower() end)
            end
            if #entries_no_sub > 0 or #subgroups > 0 or group == "Uncategorized" or saved_searches.group_order then
                r.ImGui_PushID(ctx, "grp_" .. group)
                local node_flags = r.ImGui_TreeNodeFlags_DefaultOpen() | r.ImGui_TreeNodeFlags_SpanAvailWidth() | r.ImGui_TreeNodeFlags_Framed()
                local total_count = #entries_no_sub
                for _, s in ipairs(subgroups) do
                    total_count = total_count + #get_saved_searches_in(group, s, nil)
                    local s2list = get_saved_search_subgroups2(group, s)
                    for _, s2 in ipairs(s2list) do
                        total_count = total_count + #get_saved_searches_in(group, s, s2)
                    end
                end
                local header_label = group .. "  (" .. total_count .. ")"
                local g_color = get_saved_search_group_color(group)
                local g_pushed = 0
                if g_color then
                    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Header(),         g_color)
                    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_HeaderHovered(),  ss_darken(g_color, 0.85))
                    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_HeaderActive(),   ss_darken(g_color, 0.70))
                    g_pushed = 3
                end
                local open = r.ImGui_TreeNodeEx(ctx, "node_" .. group, header_label, node_flags)
                if g_pushed > 0 then r.ImGui_PopStyleColor(ctx, g_pushed) end
                group_header_context(group)
                if open then
                    saved_searches._current_item_color = g_color
                    for _, entry in ipairs(entries_no_sub) do
                        if not render_saved_search_item(entry.index, entry.item) then break end
                    end
                    saved_searches._current_item_color = nil
                    for i_sub, sub in ipairs(subgroups) do
                        r.ImGui_PushID(ctx, "sub_" .. sub)
                        local sub_entries = get_saved_searches_in(group, sub, nil)
                        local subgroups2 = get_saved_search_subgroups2(group, sub)
                        local sub_flags = r.ImGui_TreeNodeFlags_SpanAvailWidth() | r.ImGui_TreeNodeFlags_Framed()
                        if #subgroups2 > 0 then
                            sub_flags = sub_flags | r.ImGui_TreeNodeFlags_DefaultOpen()
                        end
                        local sub_total = #sub_entries
                        for _, s2 in ipairs(subgroups2) do
                            sub_total = sub_total + #get_saved_searches_in(group, sub, s2)
                        end
                        local sub_label = sub .. "  (" .. sub_total .. ")"
                        local s_color = get_saved_search_subgroup_color(group, sub)
                        if not s_color then
                            local smeta = saved_searches.subgroup_meta and saved_searches.subgroup_meta[group .. "::" .. sub] or nil
                            local inherit = smeta and smeta.inherit
                            local gmeta = saved_searches.group_meta and saved_searches.group_meta[group] or nil
                            local gradient = gmeta and gmeta.gradient
                            local p_color = gmeta and gmeta.color
                            if p_color and (gradient or inherit) then
                                if gradient then
                                    local total = math.max(#subgroups, 1)
                                    local f = (i_sub / (total + 1)) * 0.55
                                    s_color = ss_lighten(p_color, f)
                                else
                                    s_color = p_color
                                end
                            end
                        end
                        local s_pushed = 0
                        if s_color then
                            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Header(),         s_color)
                            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_HeaderHovered(),  ss_darken(s_color, 0.85))
                            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_HeaderActive(),   ss_darken(s_color, 0.70))
                            s_pushed = 3
                        end
                        local sub_open = r.ImGui_TreeNodeEx(ctx, "node_sub_" .. sub, sub_label, sub_flags)
                        if s_pushed > 0 then r.ImGui_PopStyleColor(ctx, s_pushed) end
                        subgroup_header_context(group, sub)
                        if sub_open then
                            saved_searches._current_item_color = s_color
                            for _, entry in ipairs(sub_entries) do
                                if not render_saved_search_item(entry.index, entry.item) then break end
                            end
                            saved_searches._current_item_color = nil
                            local sub_gmeta = saved_searches.subgroup_meta and saved_searches.subgroup_meta[group .. "::" .. sub] or nil
                            local sub_gradient = sub_gmeta and sub_gmeta.gradient
                            for i_sub2, sub2 in ipairs(subgroups2) do
                                r.ImGui_PushID(ctx, "sub2_" .. sub2)
                                local sub2_entries = get_saved_searches_in(group, sub, sub2)
                                local sub2_flags = r.ImGui_TreeNodeFlags_SpanAvailWidth() | r.ImGui_TreeNodeFlags_Framed()
                                local sub2_label = sub2 .. "  (" .. #sub2_entries .. ")"
                                local s2_color = get_saved_search_subgroup2_color(group, sub, sub2)
                                if not s2_color then
                                    local s2meta = saved_searches.subgroup2_meta and saved_searches.subgroup2_meta[group .. "::" .. sub .. "::" .. sub2] or nil
                                    local s2_inherit = s2meta and s2meta.inherit
                                    if s_color and (sub_gradient or s2_inherit) then
                                        if sub_gradient then
                                            local total2 = math.max(#subgroups2, 1)
                                            local f2 = (i_sub2 / (total2 + 1)) * 0.55
                                            s2_color = ss_lighten(s_color, f2)
                                        else
                                            s2_color = s_color
                                        end
                                    end
                                end
                                local s2_pushed = 0
                                if s2_color then
                                    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Header(),         s2_color)
                                    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_HeaderHovered(),  ss_darken(s2_color, 0.85))
                                    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_HeaderActive(),   ss_darken(s2_color, 0.70))
                                    s2_pushed = 3
                                end
                                local sub2_open = r.ImGui_TreeNodeEx(ctx, "node_sub2_" .. sub2, sub2_label, sub2_flags)
                                if s2_pushed > 0 then r.ImGui_PopStyleColor(ctx, s2_pushed) end
                                subgroup2_header_context(group, sub, sub2)
                                if sub2_open then
                                    saved_searches._current_item_color = s2_color
                                    for _, entry in ipairs(sub2_entries) do
                                        if not render_saved_search_item(entry.index, entry.item) then break end
                                    end
                                    saved_searches._current_item_color = nil
                                    r.ImGui_TreePop(ctx)
                                end
                                r.ImGui_PopID(ctx)
                            end
                            r.ImGui_TreePop(ctx)
                        end
                        r.ImGui_PopID(ctx)
                    end
                    r.ImGui_TreePop(ctx)
                end
                r.ImGui_PopID(ctx)
            end
        end

        r.ImGui_PopStyleColor(ctx, 3)
        r.ImGui_PopStyleVar(ctx, 1)
    end
end

-- fixed_height: strip layout passes the scope's height in, because stacked regions
-- cannot each take 'whatever is left'. Classic layout passes nothing and keeps
-- filling the space above the transport.
function tkmb_ui.draw_oscilloscope(fixed_height, no_separator)
    local accent_color = hsv_to_color(ui_settings.accent_hue, 1.0, 1.0)
    if ui.show_oscilloscope and not no_separator then
        r.ImGui_Separator(ctx)
    end
    if ui.show_oscilloscope then
        -- Update audio buffer for oscilloscope and pitch detection - ALTERNATIVE METHOD
        if playback.playing_preview and playback.current_playing_file ~= "" then
            local current_time = r.time_precise()
            if current_time - (ui_settings.last_audio_update or 0) >= 0.05 then
                ui_settings.last_audio_update = current_time

                -- Get current playback position  
                local ok_pos, play_pos = r.CF_Preview_GetValue(playback.playing_preview, "D_POSITION")

                if ok_pos and play_pos and playback.playing_source then
                    local ok_srate, sample_rate = r.CF_Preview_GetValue(playback.playing_preview, "D_SRATE")
                    if not ok_srate then
                        sample_rate = r.GetMediaSourceSampleRate(playback.playing_source)
                    end

                    if sample_rate then
                        -- Get peaks for pitch detection
                        local peak_count = ui_settings.buffer_size
                        local peaks_buf = ui_settings.osc_peaks_buf
                        if not peaks_buf or #peaks_buf ~= peak_count * 2 then
                            peaks_buf = r.new_array(peak_count * 2)
                            ui_settings.osc_peaks_buf = peaks_buf
                        end
                        peaks_buf.clear()
                        r.PCM_Source_GetPeaks(playback.playing_source, sample_rate, play_pos, 1, peak_count, 0, peaks_buf)

                        local audio_buffer = ui_settings.audio_buffer
                        for i = 1, peak_count do
                            local idx_min = (i - 1) * 2 + 1
                            local idx_max = (i - 1) * 2 + 2
                            local min_val = peaks_buf[idx_min] or 0
                            local max_val = peaks_buf[idx_max] or 0
                            local sample = (min_val + max_val) / 2  -- Use average of min/max for better approximation
                            audio_buffer[i] = math.max(-1, math.min(1, sample))
                        end
                        for i = #audio_buffer, peak_count + 1, -1 do
                            audio_buffer[i] = nil
                        end

                        -- Optional: Apply simple low-pass filter to reduce noise for better pitch detection
                        -- local filtered_buffer = {}
                        -- for i = 1, #ui_settings.audio_buffer do
                        --     if i == 1 then
                        --         filtered_buffer[i] = ui_settings.audio_buffer[i]
                        --     else
                        --         filtered_buffer[i] = 0.7 * ui_settings.audio_buffer[i] + 0.3 * filtered_buffer[i-1]
                        --     end
                        -- end
                        -- ui_settings.audio_buffer = filtered_buffer

                        local pitch_update_interval = ui_settings.pitch_update_interval_sec or 0.2
                        local pitch_history_max     = math.max(2, math.floor(ui_settings.pitch_history_size or 5))
                        local pitch_consistency_tol = ui_settings.pitch_consistency_tolerance or 0.15
                        local pitch_note_tol        = ui_settings.pitch_note_change_tolerance or 0.05
                        local pitch_stability_time  = ui_settings.pitch_stability_time_sec or 0.6
                        if ui.pitch_detection_enabled and #ui_settings.audio_buffer > 200 and current_time - (waveform.last_pitch_update or 0) > pitch_update_interval then
                            waveform.pitch_debug = "Analyzing..."
                            local success, detected_freq = pcall(detect_pitch_autocorrelation, ui_settings.audio_buffer, sample_rate)

                            if success and detected_freq then
                                table.insert(waveform.pitch_history, detected_freq)

                                while #waveform.pitch_history > pitch_history_max do
                                    table.remove(waveform.pitch_history, 1)
                                end

                                local avg_freq = 0
                                for _, freq in ipairs(waveform.pitch_history) do
                                    avg_freq = avg_freq + freq
                                end
                                avg_freq = avg_freq / #waveform.pitch_history

                                local min_history_for_stable = math.max(2, math.floor(pitch_history_max * 0.6))
                                if #waveform.pitch_history >= min_history_for_stable then
                                    local is_consistent = true
                                    waveform.pitch_max_deviation = 0
                                    for _, freq in ipairs(waveform.pitch_history) do
                                        waveform.pitch_max_deviation = math.max(waveform.pitch_max_deviation, math.abs(freq - avg_freq) / avg_freq)
                                        if math.abs(freq - avg_freq) / avg_freq > pitch_consistency_tol then
                                            is_consistent = false
                                            break
                                        end
                                    end

                                    if is_consistent then
                                        local new_stable_freq = avg_freq
                                        local new_stable_note = freq_to_note(avg_freq)

                                        if waveform.stable_pitch_hz and math.abs(new_stable_freq - waveform.stable_pitch_hz) / waveform.stable_pitch_hz < pitch_note_tol then
                                            waveform.stable_pitch_timer = waveform.stable_pitch_timer + pitch_update_interval
                                        else
                                            waveform.stable_pitch_timer = 0
                                        end
                                        waveform.pitch_confidence = math.max(0, math.min(1, 1 - waveform.pitch_max_deviation / pitch_consistency_tol))

                                        if waveform.stable_pitch_timer >= pitch_stability_time then
                                            waveform.stable_pitch_hz = new_stable_freq
                                            waveform.stable_pitch_note = new_stable_note
                                            waveform.stable_pitch_ready = waveform.pitch_confidence >= AK.min_confidence
                                            waveform.pitch_file = playback.current_playing_file
                                            if waveform.stable_pitch_ready and AK.enabled and AK.detect_audio and r.CF_Preview_SetValue then
                                                r.CF_Preview_SetValue(playback.playing_preview, "D_PITCH", tkmb_applied_pitch())
                                            end
                                        end
                                    else
                                        -- If not consistent, use the most recent detection but reset timer
                                        waveform.stable_pitch_timer = 0
                                        waveform.stable_pitch_hz = detected_freq
                                        waveform.stable_pitch_note = freq_to_note(detected_freq)
                                        waveform.stable_pitch_ready = false
                                        waveform.pitch_confidence = 0
                                    end
                                else
                                    -- Not enough history yet, use current detection
                                    waveform.stable_pitch_timer = 0
                                    waveform.stable_pitch_hz = detected_freq
                                    waveform.stable_pitch_note = freq_to_note(detected_freq)
                                    waveform.stable_pitch_ready = false
                                    waveform.pitch_confidence = 0
                                end

                                waveform.current_pitch_hz = detected_freq
                                waveform.current_pitch_note = freq_to_note(detected_freq)
                                waveform.last_pitch_update = current_time
                            elseif not success then
                                waveform.pitch_debug = "Error: " .. tostring(detected_freq):sub(1, 20)
                                waveform.current_pitch_hz = nil
                                waveform.current_pitch_note = nil
                                waveform.stable_pitch_hz = nil
                                waveform.stable_pitch_note = nil
                                waveform.stable_pitch_ready = false
                                waveform.pitch_confidence = 0
                                waveform.pitch_history = {}  -- Clear history on error
                            else
                                -- detected_freq is nil (silence or low confidence)
                                waveform.current_pitch_hz = nil
                                waveform.current_pitch_note = nil
                                waveform.stable_pitch_hz = nil
                                waveform.stable_pitch_note = nil
                                waveform.stable_pitch_ready = false
                                waveform.pitch_confidence = 0
                                waveform.pitch_history = {}  -- Clear history when no pitch detected
                            end
                            waveform.last_pitch_update = current_time
                        elseif #ui_settings.audio_buffer <= 100 then
                            waveform.pitch_debug = "Buf too small: " .. #ui_settings.audio_buffer
                        end
                    end
                end
            end
        end

        local display_file = playback.current_playing_file ~= "" and playback.current_playing_file or playback.last_displayed_file
        if not display_file or display_file == "" then
            if ui.selected_index > 0 and ui.visible_files[ui.selected_index] then
                display_file = ui.visible_files[ui.selected_index].full_path or ui.visible_files[ui.selected_index].path or ""
            end
        end
        local fname = display_file and display_file:match("([^/\\]+)$") or ""
        local bar_width = r.ImGui_GetContentRegionAvail(ctx)
        r.ImGui_PushFont(ctx, small_font, small_font_size)
        local bar_h = select(2, r.ImGui_CalcTextSize(ctx, "X")) + 4
        local bar_draw = r.ImGui_GetWindowDrawList(ctx)
        local bar_x, bar_y = r.ImGui_GetCursorScreenPos(ctx)
        r.ImGui_DrawList_AddRectFilled(bar_draw,
            bar_x, bar_y,
            bar_x + bar_width, bar_y + bar_h,
            tkmb_tk.on and tkmb_tk.well or r.ImGui_ColorConvertDouble4ToU32(0, 0, 0, 0.3), 0)
        if fname ~= "" then
            local fname_w = r.ImGui_CalcTextSize(ctx, fname)
            local max_tw = bar_width - 6
            if fname_w > max_tw then
                while fname_w > max_tw and #fname > 4 do
                    fname = fname:sub(1, #fname - 1)
                    fname_w = r.ImGui_CalcTextSize(ctx, fname .. "...")
                end
                fname = fname .. "..."
                fname_w = r.ImGui_CalcTextSize(ctx, fname)
            end
            local fname_x = bar_x + (bar_width - fname_w) / 2
            local fname_y = bar_y + 2
            r.ImGui_DrawList_AddText(bar_draw, fname_x, fname_y,
                tkmb_tk.grey(ui_settings.text_brightness, 0.8),
                fname)
        end
        r.ImGui_PopFont(ctx)
        r.ImGui_Dummy(ctx, bar_width, bar_h)

        local draw_list = r.ImGui_GetWindowDrawList(ctx)
        local pos_x, pos_y = r.ImGui_GetCursorScreenPos(ctx)
        local width = r.ImGui_GetContentRegionAvail(ctx)
        local _, item_sp_y = r.ImGui_GetStyleVar(ctx, r.ImGui_StyleVar_ItemSpacing())
        local _, avail_after_bar = r.ImGui_GetContentRegionAvail(ctx)
        local height = math.max(40, fixed_height or (avail_after_bar - item_sp_y - (ui.transport_h or 140)))

        if ui.current_view_mode == "settings" then
            local texture = LoadTexture(settings_image_path)
            if texture then
                local img_width = texture.width
                local img_height = texture.height
                local img_aspect = img_width / img_height
                local osc_aspect = width / height

                local display_width, display_height
                local offset_x, offset_y = 0, 0

                if img_aspect > osc_aspect then
                    display_width = width
                    display_height = width / img_aspect
                    offset_y = (height - display_height) / 2
                else
                    display_height = height
                    display_width = height * img_aspect
                    offset_x = (width - display_width) / 2
                end

                for i, color in ipairs(texture.pixels) do
                    local src_x = (i-1) % img_width
                    local src_y = math.floor((i-1) / img_width)

                    local dst_x = pos_x + offset_x + (src_x / img_width) * display_width
                    local dst_y = pos_y + offset_y + (src_y / img_height) * display_height
                    local pixel_scale_x = display_width / img_width
                    local pixel_scale_y = display_height / img_height

                    local blue = color & 0xFF
                    local green = (color >> 8) & 0xFF
                    local red = (color >> 16) & 0xFF
                    local alpha = (color >> 24) & 0xFF
                    local imgui_color = r.ImGui_ColorConvertDouble4ToU32(red/255, green/255, blue/255, alpha/255)

                    r.ImGui_DrawList_AddRectFilled(draw_list,
                        dst_x,
                        dst_y,
                        dst_x + pixel_scale_x,
                        dst_y + pixel_scale_y,
                        imgui_color)
                end
            else
                local text = "SETTINGS IMAGE NOT FOUND"
                local text_size_w, text_size_h = r.ImGui_CalcTextSize(ctx, text)
                local text_x = pos_x + (width - text_size_w) / 2
                local text_y = pos_y + (height - text_size_h) / 2
                r.ImGui_DrawList_AddText(draw_list, text_x, text_y, 0xFF0000FF, text)
            end
        elseif playback.current_playing_file ~= "" then
            local ext = playback.current_playing_file:match("%.([^%.]+)$"):lower()
            local file_type = file_types[ext]
            if file_type == "REAPER_IMAGEFOLDER" then
                local texture = LoadTexture(playback.current_playing_file)
                if texture then
                    local img_width = texture.width
                    local img_height = texture.height
                    local img_aspect = img_width / img_height
                    local osc_aspect = width / height

                    local display_width, display_height
                    local offset_x, offset_y = 0, 0

                    if img_aspect > osc_aspect then
                        display_width = width
                        display_height = width / img_aspect
                        offset_y = (height - display_height) / 2
                    else
                        display_height = height
                        display_width = height * img_aspect
                        offset_x = (width - display_width) / 2
                    end

                    for i, color in ipairs(texture.pixels) do
                        local src_x = (i-1) % img_width
                        local src_y = math.floor((i-1) / img_width)

                        local dst_x = pos_x + offset_x + (src_x / img_width) * display_width
                        local dst_y = pos_y + offset_y + (src_y / img_height) * display_height
                        local pixel_scale_x = display_width / img_width
                        local pixel_scale_y = display_height / img_height

                        local blue = color & 0xFF
                        local green = (color >> 8) & 0xFF
                        local red = (color >> 16) & 0xFF
                        local alpha = (color >> 24) & 0xFF
                        local imgui_color = r.ImGui_ColorConvertDouble4ToU32(red/255, green/255, blue/255, alpha/255)

                        r.ImGui_DrawList_AddRectFilled(draw_list,
                            dst_x,
                            dst_y,
                            dst_x + pixel_scale_x,
                            dst_y + pixel_scale_y,
                            imgui_color)
                    end

                    local icon_size = 16
                    local icon_pad = 4
                    local icon_x = pos_x + width - icon_size - icon_pad
                    local icon_y = pos_y + icon_pad
                    local mx, my = r.ImGui_GetMousePos(ctx)
                    local icon_hovered = mx >= icon_x and mx <= icon_x + icon_size and my >= icon_y and my <= icon_y + icon_size
                    local icon_col = icon_hovered and 0xFFFFFFFF or 0xAAAAAACC
                    r.ImGui_DrawList_AddCircle(draw_list, icon_x + 6, icon_y + 6, 5, icon_col, 0, 1.5)
                    r.ImGui_DrawList_AddLine(draw_list, icon_x + 10, icon_y + 10, icon_x + 14, icon_y + 14, icon_col, 1.5)
                    if icon_hovered and r.ImGui_IsMouseClicked(ctx, 0) then
                        open_image_viewer(playback.current_playing_file)
                    end
                end
            elseif file_type == "REAPER_VIDEOFOLDER" then
                local center_x = pos_x + width / 2
                local center_y = pos_y + height / 2

                local icon_size = 30
                local triangle_p1_x = center_x - icon_size / 2
                local triangle_p1_y = center_y - icon_size / 2
                local triangle_p2_x = center_x - icon_size / 2
                local triangle_p2_y = center_y + icon_size / 2
                local triangle_p3_x = center_x + icon_size / 2
                local triangle_p3_y = center_y

                r.ImGui_DrawList_AddTriangleFilled(draw_list,
                    triangle_p1_x, triangle_p1_y,
                    triangle_p2_x, triangle_p2_y,
                    triangle_p3_x, triangle_p3_y,
                    0xFFFFFFFF)

                r.ImGui_PushFont(ctx, normal_font, font_size)
                local text = "VIDEO FILE"
                local text_size_x = r.ImGui_CalcTextSize(ctx, text)
                r.ImGui_DrawList_AddText(draw_list,
                    center_x - text_size_x / 2,
                    center_y + icon_size,
                    0xAAAAAAFF,
                    text)
                r.ImGui_PopFont(ctx)

                r.ImGui_PushFont(ctx, small_font, small_font_size)
                local hint = "Click Video button to view"
                local hint_size_x = r.ImGui_CalcTextSize(ctx, hint)
                r.ImGui_DrawList_AddText(draw_list,
                    center_x - hint_size_x / 2,
                    center_y + icon_size + 20,
                    0x888888FF,
                    hint)
                r.ImGui_PopFont(ctx)
            elseif ext == "mid" or ext == "midi" then
                if waveform.midi_info_message then
                    r.ImGui_PushFont(ctx, small_font, small_font_size)
                    local error_color = r.ImGui_ColorConvertDouble4ToU32(1.0, 0.3, 0.3, 1.0) 

                    local lines = {}
                    for line in waveform.midi_info_message:gmatch("[^\n]+") do
                        table.insert(lines, line)
                    end

                    local line_height = 14
                    local total_height = #lines * line_height
                    local start_y = pos_y + (height - total_height) / 2

                    for i, line in ipairs(lines) do
                        local text_size_w = r.ImGui_CalcTextSize(ctx, line)
                        local text_x = pos_x + (width - text_size_w) / 2
                        local text_y = start_y + (i - 1) * line_height
                        r.ImGui_DrawList_AddText(draw_list, text_x, text_y, error_color, line)
                    end
                    r.ImGui_PopFont(ctx)
                elseif waveform.midi_notes_file == playback.current_playing_file and #waveform.midi_notes > 0 then
                    local note_count = #waveform.midi_notes
                    local min_pitch = 127
                    local max_pitch = 0
                    local channels = {}
                    local total_velocity = 0

                    for _, note in ipairs(waveform.midi_notes) do
                        if note.pitch < min_pitch then min_pitch = note.pitch end
                        if note.pitch > max_pitch then max_pitch = note.pitch end
                        channels[note.channel] = true
                        total_velocity = total_velocity + note.velocity
                    end

                    local channel_count = 0
                    for _ in pairs(channels) do channel_count = channel_count + 1 end
                    local avg_velocity = math.floor(total_velocity / note_count)

                    local note_names = {"C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"}
                    local function pitch_to_name(pitch)
                        local octave = math.floor(pitch / 12) - 1
                        local note = note_names[(pitch % 12) + 1]
                        return note .. octave
                    end

                    r.ImGui_PushFont(ctx, small_font, small_font_size)
                    local center_x = pos_x + width / 2
                    local start_y = pos_y + 10
                    local line_height = 14

                    local text_color = tkmb_tk.grey(ui_settings.text_brightness, 1.0)

                    local playback_method = "ReaSynth"
                    if ui_settings.use_selected_track_for_midi then
                        playback_method = "Selected Track"
                    elseif ui_settings.use_numaplayer then
                        playback_method = "Numa Player"
                    end

                    local info_lines = {
                        string.format("MIDI STATISTICS"),
                        string.format("Notes: %d", note_count),
                        string.format("Pitch Range: %s - %s", pitch_to_name(min_pitch), pitch_to_name(max_pitch)),
                        string.format("Channels: %d", channel_count),
                        string.format("Avg Velocity: %d", avg_velocity),
                        string.format("Playback: %s", playback_method)
                    }

                    for i, line in ipairs(info_lines) do
                        local text_size_x = r.ImGui_CalcTextSize(ctx, line)
                        local text_x = center_x - text_size_x / 2
                        local text_y = start_y + (i - 1) * line_height
                        r.ImGui_DrawList_AddText(draw_list, text_x, text_y, text_color, line)
                    end

                    r.ImGui_PopFont(ctx)
                else
                    local text = "MIDI FILE"
                    local text_size_w, text_size_h = r.ImGui_CalcTextSize(ctx, text)
                    local text_x = pos_x + (width - text_size_w) / 2
                    local text_y = pos_y + (height - text_size_h) / 2
                    r.ImGui_DrawList_AddText(draw_list, text_x, text_y, 0x888888FF, text)
                end
            else
                local ext = playback.current_playing_file:match("%.([^%.]+)$")
                local is_video_or_gif = false
                if ext then
                    ext = ext:lower()
                    local video_extensions = {
                        mp4 = true, mov = true, avi = true, mkv = true, wmv = true,
                        flv = true, webm = true, m4v = true, mpg = true, mpeg = true,
                        gif = true
                    }
                    is_video_or_gif = video_extensions[ext] or false
                end

                if playback.playing_preview and not playback.is_paused and not is_video_or_gif then
                    if playback.current_playing_file ~= "" then
                        -- Built from the waveform envelope the browser caches anyway
                        -- (tkmb_peaks), the one the Wave column and Normalize read. It
                        -- used to put a temporary item on the project's first track to
                        -- read the audio, so in a project without tracks the scope stayed
                        -- empty, and every new file meant an item added to and removed
                        -- from somebody's track. Reported on the forum.
                        local osc_path = playback.current_playing_file
                        local osc_needs_rebuild = waveform.oscilloscope_cache_file ~= osc_path or #waveform.oscilloscope_cache == 0
                        if osc_needs_rebuild then
                            waveform.oscilloscope_cache = {}
                            waveform.oscilloscope_cache_file = osc_path
                            waveform.oscilloscope_length = 0
                            local data = tkmb_peaks.data[osc_path]
                            if not data and not tkmb_peaks.job then
                                -- Disk cache or REAPER's peaks straight away; a file
                                -- without peaks starts a build that the pump finishes over
                                -- the next frames, and this picks it up from memory then.
                                local failed_at = tkmb_peaks.failed[osc_path]
                                if not failed_at or (tkmb_peaks.now() - failed_at) >= tkmb_peaks.RETRY_SECONDS then
                                    tkmb_peaks.load(osc_path, true)
                                    data = tkmb_peaks.data[osc_path]
                                end
                            end
                            if data and data.count > 0 then
                                data.used = tkmb_peaks.now()
                                local cache = waveform.oscilloscope_cache
                                for index = 1, data.count do
                                    -- One signed value per column: whichever side of
                                    -- the envelope reaches further from zero.
                                    local low, high = data.mins[index] or 0, data.maxs[index] or 0
                                    cache[index] = (high >= -low) and high or low
                                end
                                waveform.oscilloscope_length = data.length or 0
                            end
                        end
                        local accent_color = hsv_to_color(ui_settings.accent_hue, 1.0, 1.0)

                        if #waveform.oscilloscope_cache > 0 and playback.playing_preview then
                            local retval, pos = r.CF_Preview_GetValue(playback.playing_preview, "D_POSITION")
                            local file_length = waveform.oscilloscope_length or 0
                            local preview_active = (retval and pos ~= nil) and true or false
                            if preview_active and file_length > 0 and not playback.loop_play and pos >= file_length - 0.02 then
                                preview_active = false
                            end
                            if not preview_active then
                                draw_osc_idle(draw_list, pos_x, pos_y, width, height, accent_color)
                            elseif file_length > 0 then
                                local progress = pos / file_length
                                local segment_width = 0.1  
                                local start_idx = math.floor(progress * #waveform.oscilloscope_cache * (1 - segment_width))
                                local end_idx = math.floor(start_idx + segment_width * #waveform.oscilloscope_cache)
                                start_idx = math.max(1, start_idx)
                                end_idx = math.min(#waveform.oscilloscope_cache, end_idx)

                                local seg = {}
                                for i = start_idx, end_idx do
                                    seg[#seg + 1] = waveform.oscilloscope_cache[i] or 0
                                end
                                osc_store_segment(seg)
                                draw_osc_points(draw_list, pos_x, pos_y, width, height, accent_color, seg, 1.0)

                                if ui.pitch_detection_enabled then
                                    r.ImGui_PushFont(ctx, small_font, small_font_size)

                                    local pitch_text = ""
                                    if playback.playing_preview and waveform.stable_pitch_note and waveform.stable_pitch_hz then
                                        pitch_text = waveform.stable_pitch_note .. " (" .. math.floor(waveform.stable_pitch_hz) .. "Hz)"
                                    end

                                    local text_w, text_h = r.ImGui_CalcTextSize(ctx, pitch_text)

                                    local padding = 8
                                    local box_padding = 5
                                    local button_radius = 4
                                    local button_margin = 5

                                    local button_x = pos_x + padding
                                    local button_y = pos_y + padding + box_padding + text_h / 2

                                    local box_x = button_x + button_radius * 2 + button_margin
                                    local box_y = pos_y + padding
                                    local box_w = 70
                                    local box_h = text_h + box_padding * 2
                                    local text_x = box_x + box_padding
                                    local text_y = box_y + box_padding

                                    local button_color = accent_color
                                    r.ImGui_DrawList_AddCircleFilled(draw_list, button_x, button_y, button_radius, button_color)

                                    r.ImGui_DrawList_AddRect(draw_list, 
                                        box_x, box_y, 
                                        box_x + box_w, box_y + box_h, 
                                        accent_color, 3, 0, 1)

                                    r.ImGui_DrawList_AddText(draw_list, text_x, text_y, accent_color, pitch_text)

                                    r.ImGui_PopFont(ctx)
                                end
                            else
                                r.ImGui_DrawList_AddLine(draw_list, pos_x, pos_y + height/2, pos_x + width, pos_y + height/2, accent_color, 1)
                            end
                        else
                            r.ImGui_DrawList_AddLine(draw_list, pos_x, pos_y + height/2, pos_x + width, pos_y + height/2, accent_color, 1)
                        end
                    else
                        r.ImGui_DrawList_AddLine(draw_list, pos_x, pos_y + height/2, pos_x + width, pos_y + height/2, accent_color, 1)
                    end
                else
                    if playback.current_playing_file ~= "" and not is_video_or_gif then
                        local accent_color = hsv_to_color(ui_settings.accent_hue, 1.0, 1.0)

                        if playback.is_paused then
                            waveform.osc_fade_start = nil
                            draw_osc_points(draw_list, pos_x, pos_y, width, height, accent_color, waveform.osc_last_segment, 1.0)
                        else
                            draw_osc_idle(draw_list, pos_x, pos_y, width, height, accent_color)
                        end

                        if ui.pitch_detection_enabled and playback.playing_preview then
                            r.ImGui_PushFont(ctx, normal_font, font_size)

                            local pitch_text = waveform.current_pitch_note or "Detecting..."
                            local freq_text = waveform.current_pitch_hz and string.format("%.1f Hz", waveform.current_pitch_hz) or "No pitch"

                            local pitch_w, pitch_h = r.ImGui_CalcTextSize(ctx, pitch_text)
                            local freq_w, freq_h = r.ImGui_CalcTextSize(ctx, freq_text)

                            -- Position: top-left corner with padding
                            local padding = 10
                            local text_x = pos_x + padding
                            local pitch_y = pos_y + padding
                            local freq_y = pitch_y + pitch_h + 2

                            -- Semi-transparent background
                            local bg_color = r.ImGui_ColorConvertDouble4ToU32(0, 0, 0, 0.7)
                            r.ImGui_DrawList_AddRectFilled(draw_list,
                                text_x - 6, pitch_y - 4,
                                text_x + math.max(pitch_w, freq_w) + 6, freq_y + freq_h + 4,
                                bg_color, 4)

                            -- Draw pitch text (larger, accent color)
                            local pitch_color = hsv_to_color(ui_settings.accent_hue, 1.0, 1.0)
                            r.ImGui_DrawList_AddText(draw_list, text_x, pitch_y, pitch_color, pitch_text)

                            -- Draw frequency text (smaller, gray)
                            local freq_color = r.ImGui_ColorConvertDouble4ToU32(0.8, 0.8, 0.8, 1.0)
                            r.ImGui_DrawList_AddText(draw_list, text_x, freq_y, freq_color, freq_text)

                            r.ImGui_PopFont(ctx)
                        end
                    else
                        local accent_color = hsv_to_color(ui_settings.accent_hue, 1.0, 1.0)
                        r.ImGui_DrawList_AddLine(draw_list, pos_x, pos_y + height/2, pos_x + width, pos_y + height/2, accent_color, 1)
                    end
                end
            end
        else
            local selected_file = (playback.last_displayed_file ~= "" and playback.last_displayed_file) or (ui.selected_index > 0 and ui.visible_files[ui.selected_index] and ui.visible_files[ui.selected_index].path)
            local sel_ext = selected_file and selected_file:match("%.([^%.]+)$")
            local sel_is_image = false
            if sel_ext then
                local img_exts = {jpg = true, jpeg = true, png = true, bmp = true}
                sel_is_image = img_exts[sel_ext:lower()] or false
            end
            if sel_is_image and selected_file then
                local texture = LoadTexture(selected_file)
                if texture then
                    local img_width = texture.width
                    local img_height = texture.height
                    local img_aspect = img_width / img_height
                    local osc_aspect = width / height

                    local display_width, display_height
                    local offset_x, offset_y = 0, 0

                    if img_aspect > osc_aspect then
                        display_width = width
                        display_height = width / img_aspect
                        offset_y = (height - display_height) / 2
                    else
                        display_height = height
                        display_width = height * img_aspect
                        offset_x = (width - display_width) / 2
                    end

                    for i, color in ipairs(texture.pixels) do
                        local src_x = (i-1) % img_width
                        local src_y = math.floor((i-1) / img_width)

                        local dst_x = pos_x + offset_x + (src_x / img_width) * display_width
                        local dst_y = pos_y + offset_y + (src_y / img_height) * display_height
                        local pixel_scale_x = display_width / img_width
                        local pixel_scale_y = display_height / img_height

                        local blue = color & 0xFF
                        local green = (color >> 8) & 0xFF
                        local red = (color >> 16) & 0xFF
                        local alpha = (color >> 24) & 0xFF
                        local imgui_color = r.ImGui_ColorConvertDouble4ToU32(red/255, green/255, blue/255, alpha/255)

                        r.ImGui_DrawList_AddRectFilled(draw_list,
                            dst_x, dst_y,
                            dst_x + pixel_scale_x, dst_y + pixel_scale_y,
                            imgui_color)
                    end

                    local icon_size = 16
                    local icon_pad = 4
                    local icon_x = pos_x + width - icon_size - icon_pad
                    local icon_y = pos_y + icon_pad
                    local mx, my = r.ImGui_GetMousePos(ctx)
                    local icon_hovered = mx >= icon_x and mx <= icon_x + icon_size and my >= icon_y and my <= icon_y + icon_size
                    local icon_col = icon_hovered and 0xFFFFFFFF or 0xAAAAAACC
                    r.ImGui_DrawList_AddCircle(draw_list, icon_x + 6, icon_y + 6, 5, icon_col, 0, 1.5)
                    r.ImGui_DrawList_AddLine(draw_list, icon_x + 10, icon_y + 10, icon_x + 14, icon_y + 14, icon_col, 1.5)
                    if icon_hovered and r.ImGui_IsMouseClicked(ctx, 0) then
                        open_image_viewer(selected_file)
                    end
                else
                    local text = "IMAGE"
                    local text_size_w, text_size_h = r.ImGui_CalcTextSize(ctx, text)
                    local text_x = pos_x + (width - text_size_w) / 2
                    local text_y = pos_y + (height - text_size_h) / 2
                    r.ImGui_DrawList_AddText(draw_list, text_x, text_y, 0x888888FF, text)
                end
            else
                local text = "OSCILLOSCOPE"
                local text_size_w, text_size_h = r.ImGui_CalcTextSize(ctx, text)
                local text_x = pos_x + (width - text_size_w) / 2
                local text_y = pos_y + (height - text_size_h) / 2
                r.ImGui_DrawList_AddText(draw_list, text_x, text_y, 0x888888FF, text)
            end
        end
        draw_cover_art_for_preview(draw_list, pos_x, pos_y, width, height)
        r.ImGui_Dummy(ctx, width, height)
    end
end

function tkmb_ui.draw_transport()
    local _start_y = r.ImGui_GetCursorPosY(ctx)
    r.ImGui_Separator(ctx)
    local total_available_width = r.ImGui_GetContentRegionAvail(ctx)
    local spacing_x, _ = r.ImGui_GetStyleVar(ctx, r.ImGui_StyleVar_ItemSpacing())
    local button_size = 15
    local num_buttons = 4
    local small_button_width = 30
    local small_button_height = 15
    local play_button_width = (total_available_width - (spacing_x * (3 - 1))) / 3
    local drawList = r.ImGui_GetWindowDrawList(ctx)
    local normal_color = tkmb_tk.grey(ui_settings.text_brightness, 1.0)
    local hover_brightness = ui_settings.text_brightness < 0.5 and math.min(1.0, ui_settings.text_brightness + 0.3) or ui_settings.text_brightness * 0.8
    local hover_color = tkmb_tk.grey(hover_brightness, 1.0)
    local active_color = hsv_to_color(ui_settings.accent_hue)
    local pause_active = hsv_to_color(ui_settings.accent_hue)
    local pos_x, pos_y = r.ImGui_GetCursorScreenPos(ctx)
    local play_state = playback.playing_preview and not playback.is_paused
    local file_to_play = playback.current_playing_file ~= "" and playback.current_playing_file or (playback.last_displayed_file ~= "" and playback.last_displayed_file or (ui.selected_index > 0 and ui.visible_files[ui.selected_index] and ui.visible_files[ui.selected_index].path) or "")
    if r.ImGui_InvisibleButton(ctx, "##Play", button_size, button_size) and file_to_play ~= "" then
        start_playback(file_to_play)
        if playback.link_transport then
            local reaper_state = r.GetPlayState()
            if reaper_state & 1 == 0 then 
                r.CSurf_OnPlay()
            end
        end
    end
    local play_color = play_state and active_color or (r.ImGui_IsItemHovered(ctx) and hover_color or normal_color)
    r.ImGui_DrawList_AddTriangleFilled(drawList,
        pos_x + button_size * 0.2, pos_y + button_size * 0.1,
        pos_x + button_size * 0.2, pos_y + button_size * 0.9,
        pos_x + button_size * 0.9, pos_y + button_size * 0.5,
        play_color)
    r.ImGui_SameLine(ctx)
    pos_x, pos_y = r.ImGui_GetCursorScreenPos(ctx)
    local pause_state = playback.is_paused
    if r.ImGui_InvisibleButton(ctx, "##Pause", button_size, button_size) then
        local was_paused = playback.is_paused 
        pause_playback()
        if playback.link_transport and not playback.is_video_playback then
            local reaper_state = r.GetPlayState()
            if playback.is_paused and not was_paused then
                if reaper_state & 1 == 1 then 
                    r.CSurf_OnPause()
                end
            elseif not playback.is_paused and was_paused then
                if reaper_state & 1 == 0 then  
                    r.CSurf_OnPlay()
                end
            end
        end
    end
    local pause_color = pause_state and pause_active or (r.ImGui_IsItemHovered(ctx) and hover_color or normal_color)
    local bar_width = button_size * 0.25
    local center = pos_x + button_size * 0.5
    local gap = button_size * 0.15
    r.ImGui_DrawList_AddRectFilled(drawList,
        center - bar_width - gap/2, pos_y + button_size * 0.1,
        center - gap/2, pos_y + button_size * 0.9,
        pause_color)
    r.ImGui_DrawList_AddRectFilled(drawList,
        center + gap/2, pos_y + button_size * 0.1,
        center + bar_width + gap/2, pos_y + button_size * 0.9,
        pause_color)
    r.ImGui_SameLine(ctx)
    pos_x, pos_y = r.ImGui_GetCursorScreenPos(ctx)
    if r.ImGui_InvisibleButton(ctx, "##PrevFile", button_size, button_size) then
        advance_to_previous_file()
    end
    local prev_color = r.ImGui_IsItemHovered(ctx) and hover_color or normal_color
    local prev_center_y = pos_y + button_size * 0.5
    r.ImGui_DrawList_AddLine(drawList,
        pos_x + button_size * 0.18, pos_y + button_size * 0.18,
        pos_x + button_size * 0.18, pos_y + button_size * 0.82,
        prev_color, 2)
    r.ImGui_DrawList_AddTriangleFilled(drawList,
        pos_x + button_size * 0.78, pos_y + button_size * 0.16,
        pos_x + button_size * 0.78, pos_y + button_size * 0.84,
        pos_x + button_size * 0.28, prev_center_y,
        prev_color)
    if r.ImGui_IsItemHovered(ctx) then
        r.ImGui_SetTooltip(ctx, "Previous file")
    end
    r.ImGui_SameLine(ctx)
    pos_x, pos_y = r.ImGui_GetCursorScreenPos(ctx)
    if r.ImGui_InvisibleButton(ctx, "##Stop", button_size, button_size) then
        stop_playback(false)
        if playback.link_transport then r.CSurf_OnStop() end
    end
    local stop_color = r.ImGui_IsItemHovered(ctx) and hover_color or normal_color
    r.ImGui_DrawList_AddRectFilled(drawList,
        pos_x + button_size * 0.12, pos_y + button_size * 0.12,
        pos_x + button_size * 0.88, pos_y + button_size * 0.88,
        stop_color)
    r.ImGui_SameLine(ctx)
    pos_x, pos_y = r.ImGui_GetCursorScreenPos(ctx)
    if r.ImGui_InvisibleButton(ctx, "##NextFile", button_size, button_size) then
        advance_to_next_file()
    end
    local next_color = r.ImGui_IsItemHovered(ctx) and hover_color or normal_color
    local next_center_y = pos_y + button_size * 0.5
    r.ImGui_DrawList_AddTriangleFilled(drawList,
        pos_x + button_size * 0.22, pos_y + button_size * 0.16,
        pos_x + button_size * 0.22, pos_y + button_size * 0.84,
        pos_x + button_size * 0.72, next_center_y,
        next_color)
    r.ImGui_DrawList_AddLine(drawList,
        pos_x + button_size * 0.82, pos_y + button_size * 0.18,
        pos_x + button_size * 0.82, pos_y + button_size * 0.82,
        next_color, 2)
    if r.ImGui_IsItemHovered(ctx) then
        r.ImGui_SetTooltip(ctx, "Next file")
    end
    r.ImGui_SameLine(ctx)
    pos_x, pos_y = r.ImGui_GetCursorScreenPos(ctx)
    if r.ImGui_InvisibleButton(ctx, "##Loop", button_size, button_size) then
        playback.loop_play = not playback.loop_play
        if playback.loop_play then
            playback.auto_progress = false
        end
        save_options()
    end
    local loop_color = playback.loop_play and active_color or (r.ImGui_IsItemHovered(ctx) and hover_color or normal_color)
    local circle_center_x = pos_x + button_size * 0.5
    local circle_center_y = pos_y + button_size * 0.5
    local circle_radius = button_size * 0.35
    r.ImGui_DrawList_AddCircle(drawList,
        circle_center_x, circle_center_y,
        circle_radius,
        loop_color, 32, 2)
    local small_arrow_size = button_size * 0.24
    local left_arrow_x = circle_center_x - circle_radius
    local left_arrow_y = circle_center_y
    r.ImGui_DrawList_AddTriangleFilled(drawList,
        left_arrow_x, left_arrow_y - small_arrow_size/2,
        left_arrow_x - small_arrow_size/2, left_arrow_y + small_arrow_size/2,
        left_arrow_x + small_arrow_size/2, left_arrow_y + small_arrow_size/2,
        loop_color)
    local right_arrow_x = circle_center_x + circle_radius
    local right_arrow_y = circle_center_y
    r.ImGui_DrawList_AddTriangleFilled(drawList,
        right_arrow_x, right_arrow_y + small_arrow_size/2,
        right_arrow_x - small_arrow_size/2, right_arrow_y - small_arrow_size/2,
        right_arrow_x + small_arrow_size/2, right_arrow_y - small_arrow_size/2,
        loop_color)
    r.ImGui_SameLine(ctx)
    pos_x, pos_y = r.ImGui_GetCursorScreenPos(ctx)
    if r.ImGui_InvisibleButton(ctx, "##RandomPlay", button_size, button_size) then
        playback.random_play = not playback.random_play
        save_options()
    end
    local random_color = playback.random_play and active_color or (r.ImGui_IsItemHovered(ctx) and hover_color or normal_color)
    local rand_lx = pos_x + button_size * 0.18
    local rand_rx = pos_x + button_size * 0.82
    local rand_y1 = pos_y + button_size * 0.32
    local rand_y2 = pos_y + button_size * 0.68
    r.ImGui_DrawList_AddLine(drawList, rand_lx, rand_y1, rand_rx, rand_y2, random_color, 2)
    r.ImGui_DrawList_AddLine(drawList, rand_lx, rand_y2, rand_rx, rand_y1, random_color, 2)
    r.ImGui_DrawList_AddTriangleFilled(drawList, rand_rx, rand_y2, rand_rx - button_size * 0.16, rand_y2 - button_size * 0.02, rand_rx - button_size * 0.08, rand_y2 - button_size * 0.14, random_color)
    r.ImGui_DrawList_AddTriangleFilled(drawList, rand_rx, rand_y1, rand_rx - button_size * 0.16, rand_y1 + button_size * 0.02, rand_rx - button_size * 0.08, rand_y1 + button_size * 0.14, random_color)
    if r.ImGui_IsItemHovered(ctx) then
        r.ImGui_SetTooltip(ctx, "Random play: auto progress chooses a random visible file")
    end
    r.ImGui_SameLine(ctx)
    pos_x, pos_y = r.ImGui_GetCursorScreenPos(ctx)
    -- Same font as auto / sync / tape below. That is wider than the 15px icon
    -- buttons, so this one is as wide as the wider of its two labels and does
    -- not change width when it is clicked.
    local min_label = get_min_display_label()
    r.ImGui_PushFont(ctx, medium_font, medium_font_size)
    -- The parentheses keep just the width: as a last argument CalcTextSize would
    -- hand math.max every value it returns, and ReaImGui returns a nil among them.
    local min_box_w = math.max(button_size, math.max((r.ImGui_CalcTextSize(ctx, "off")), (r.ImGui_CalcTextSize(ctx, "1s"))) + 4)
    local min_label_w, min_label_h = r.ImGui_CalcTextSize(ctx, min_label)
    r.ImGui_PopFont(ctx)
    if r.ImGui_InvisibleButton(ctx, "##MinDisplayTime", min_box_w, button_size) then
        cycle_min_display_time()
    end
    local min_display_active = (playback.min_display_time or 0) > 0
    local min_display_color = min_display_active and active_color or (r.ImGui_IsItemHovered(ctx) and hover_color or normal_color)
    r.ImGui_PushFont(ctx, medium_font, medium_font_size)
    r.ImGui_DrawList_AddText(drawList, pos_x + (min_box_w - min_label_w) * 0.5, pos_y + (button_size - min_label_h) * 0.5, min_display_color, min_label)
    r.ImGui_PopFont(ctx)
    if r.ImGui_IsItemHovered(ctx) then
        local min_ms = math.floor((playback.min_display_time or 0) * 1000 + 0.5)
        local min_text = min_ms > 0 and "1 s" or "Off"
        r.ImGui_SetTooltip(ctx, "Minimum display time: " .. min_text .. "\nClick to cycle: Off, 1 s")
    end
    r.ImGui_SameLine(ctx, 0, 3)  

    local transport_start_x = r.ImGui_GetCursorPosX(ctx)
    local available_width = r.ImGui_GetContentRegionAvail(ctx)
    local toggle_size = 12
    local toggle_spacing = 3
    local transport_end_x = transport_start_x + available_width - toggle_size - toggle_spacing

    local button_line_y = r.ImGui_GetCursorPosY(ctx)

    -- Auto Key sits right beside the switch that hides the oscilloscope, because that is
    -- the scope it used to live in. This row is half empty at any width: eight 15px
    -- buttons on the left, a 12px toggle on the right, and the badge is 22 to 45px wide.
    -- The font of auto / sync / tape and the row's own colours, matching the
    -- "off" label beside it. In a narrow pane the badge runs up against the
    -- buttons on the left; the toggle then follows the badge instead of sitting
    -- on top of it.
    r.ImGui_PushFont(ctx, medium_font, medium_font_size)
    AK.badge_style = { normal = normal_color, hover = hover_color, active = active_color }
    local ak_w, ak_h = AK.badge_size(ctx)
    -- The narrowest this row can be: the buttons, the badge at its widest label
    -- ("key" or a key name such as "F#m") and the toggle. layout_classic keeps
    -- the left pane from being dragged narrower than the transport needs.
    local ak_max_w = math.max(ak_w, r.ImGui_CalcTextSize(ctx, "F#m") + 8, r.ImGui_CalcTextSize(ctx, "Bbm") + 8)
    local win_pad_x = r.ImGui_GetStyleVar(ctx, r.ImGui_StyleVar_WindowPadding())
    local row_min_w = transport_start_x + ak_max_w + 4 + toggle_size + toggle_spacing + win_pad_x
    local ak_x = math.max(transport_start_x, transport_end_x - ak_w - 4)
    r.ImGui_SetCursorPos(ctx, ak_x, button_line_y + math.max(0, (button_size - ak_h) * 0.5))
    AK.draw_badge(ctx, drawList)
    AK.badge_style = nil
    r.ImGui_PopFont(ctx)
    AK.draw_popup(ctx)

    local toggle_pos_x = math.max(transport_end_x, ak_x + ak_w + 2)
    r.ImGui_SetCursorPos(ctx, toggle_pos_x, button_line_y + math.max(0, (button_size - toggle_size) * 0.5))

    local toggle_x, toggle_y = r.ImGui_GetCursorScreenPos(ctx)
    if r.ImGui_InvisibleButton(ctx, "##OscilloscopeToggle", toggle_size, toggle_size) then
        ui.show_oscilloscope = not ui.show_oscilloscope
        save_options()
    end
    local center_x = toggle_x + toggle_size / 2
    local center_y = toggle_y + toggle_size / 2
    local brightness = r.ImGui_IsItemHovered(ctx) and (ui_settings.text_brightness * 0.8) or ui_settings.text_brightness
    local line_color = tkmb_tk.grey(brightness, 1.0)
    r.ImGui_DrawList_AddLine(drawList,
        center_x - toggle_size * 0.3, center_y,
        center_x + toggle_size * 0.3, center_y,
        line_color, 1.5)
    if not ui.show_oscilloscope then
        r.ImGui_DrawList_AddLine(drawList,
            center_x, center_y - toggle_size * 0.3,
            center_x, center_y + toggle_size * 0.3,
            line_color, 1.5)
    end

    local opt_available = r.ImGui_GetContentRegionAvail(ctx)
    local opt_btn_count = 6
    local opt_btn_width = math.floor(opt_available / opt_btn_count)
    local inactive_text = tkmb_tk.grey(ui_settings.text_brightness, 1.0)

    r.ImGui_PushFont(ctx, medium_font, medium_font_size)
    do
        -- Six equal buttons, each at least as wide as the widest label plus a margin.
        local widest = 0
        for _, label in ipairs({ "auto", "sync", "tape", "link", "prog", "norm" }) do
            widest = math.max(widest, (r.ImGui_CalcTextSize(ctx, label)))
        end
        local left_x = r.ImGui_GetCursorPosX(ctx)
        local opt_min_w = left_x + (widest + 8) * opt_btn_count + win_pad_x
        local knobs_min_w = left_x + 25 * 3 + 40 * 2 + win_pad_x
        ui.transport_min_w = math.ceil(math.max(row_min_w, opt_min_w, knobs_min_w))
    end
    r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_ButtonTextAlign(), 0.5, 0.5)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), 0x00000000)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), 0x00000000)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonActive(), 0x00000000)

    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), playback.auto_play and active_color or inactive_text)
    if r.ImGui_Button(ctx, "auto", opt_btn_width, small_button_height) then
        playback.auto_play = not playback.auto_play
        save_options()
    end
    r.ImGui_PopStyleColor(ctx, 1)

    r.ImGui_SameLine(ctx, 0, 0)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), (not playback.use_original_speed) and active_color or inactive_text)
    if r.ImGui_Button(ctx, "sync", opt_btn_width, small_button_height) then
        playback.use_original_speed = not playback.use_original_speed
        if not playback.use_original_speed then
            playback.tape_speed = false
        end
        playback.speed_manually_changed = true
        playback.pending_sync_refresh = true
        playback.last_sync_reference = nil
        local rate_multiplier = playback.current_playrate or 1.0
        local target_effective = rate_multiplier
        local base_rate_override = nil

        if not playback.use_original_speed then
            base_rate_override = get_sync_base_rate()
            if base_rate_override and base_rate_override > 0 then
                target_effective = base_rate_override * rate_multiplier
            end
        end

        update_playrate(target_effective, base_rate_override)
        save_options()
    end
    r.ImGui_PopStyleColor(ctx, 1)

    if r.ImGui_IsItemHovered(ctx) then
        r.ImGui_SetTooltip(ctx, "Sync playback speed\nRight-click for options")
    end

    if r.ImGui_BeginPopupContextItem(ctx, "##SyncOptions") then
        if r.ImGui_Selectable(ctx, "Tempo match /2", not playback.use_original_speed and math.abs((playback.current_playrate or 1.0) - 0.5) < 0.001) then
            set_tempo_match_multiplier(0.5)
        end
        if r.ImGui_Selectable(ctx, "Tempo match 1x", not playback.use_original_speed and math.abs((playback.current_playrate or 1.0) - 1.0) < 0.001) then
            set_tempo_match_multiplier(1.0)
        end
        if r.ImGui_Selectable(ctx, "Tempo match 2x", not playback.use_original_speed and math.abs((playback.current_playrate or 1.0) - 2.0) < 0.001) then
            set_tempo_match_multiplier(2.0)
        end
        r.ImGui_Separator(ctx)
        if r.ImGui_Checkbox(ctx, "Start at next grid", playback.sync_wait_for_next_measure) then
            playback.sync_wait_for_next_measure = not playback.sync_wait_for_next_measure
            save_options()
        end
        if r.ImGui_IsItemHovered(ctx) then
            r.ImGui_SetTooltip(ctx, "When enabled: Audio playback waits for the next grid position (see below) when project is playing and sync is enabled")
        end
        if playback.sync_wait_for_next_measure then
            local div_values = {"bar", "2", "1", "0.5", "0.25"}
            local div_labels = {"Bar", "1/2", "Beat (1/4)", "1/8", "1/16"}
            local cur_div = tostring(playback.sync_start_division or "bar")
            local cur_label = "Bar"
            for i, v in ipairs(div_values) do
                if v == cur_div then cur_label = div_labels[i] break end
            end
            r.ImGui_SetNextItemWidth(ctx, 120)
            if r.ImGui_BeginCombo(ctx, "Grid", cur_label) then
                for i, lbl in ipairs(div_labels) do
                    if r.ImGui_Selectable(ctx, lbl, div_values[i] == cur_div) then
                        playback.sync_start_division = div_values[i]
                        save_options()
                    end
                end
                r.ImGui_EndCombo(ctx)
            end
            if r.ImGui_IsItemHovered(ctx) then
                r.ImGui_SetTooltip(ctx, "Grid the preview snaps to before starting:\nBar = next measure, Beat = next quarter note, etc.")
            end
        end
        if r.ImGui_Checkbox(ctx, "Auto-stretch to project tempo", playback.force_beat_timebase) then
            playback.force_beat_timebase = not playback.force_beat_timebase
            save_options()
        end
        if r.ImGui_IsItemHovered(ctx) then
            r.ImGui_SetTooltip(ctx, "When enabled: inserted audio/MIDI items use a beat-based timebase so they keep following later project tempo changes")
        end
        r.ImGui_EndPopup(ctx)
    end

    r.ImGui_SameLine(ctx, 0, 0)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), playback.tape_speed and active_color or inactive_text)
    if r.ImGui_Button(ctx, "tape", opt_btn_width, small_button_height) then
        playback.tape_speed = not playback.tape_speed
        if playback.tape_speed and not playback.use_original_speed then
            playback.use_original_speed = true
            playback.speed_manually_changed = true
            playback.pending_sync_refresh = true
            playback.last_sync_reference = nil
            update_playrate(playback.current_playrate or 1.0)
        elseif playback.playing_preview and not playback.is_paused then
            r.CF_Preview_SetValue(playback.playing_preview, "D_PITCH", tkmb_applied_pitch())
        end
        save_options()
    end
    r.ImGui_PopStyleColor(ctx, 1)
    if r.ImGui_IsItemHovered(ctx) then
        r.ImGui_SetTooltip(ctx, "Tape speed: playback rate changes also shift pitch\nMutually exclusive with sync")
    end

    r.ImGui_SameLine(ctx, 0, 0)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), playback.link_transport and active_color or inactive_text)
    if r.ImGui_Button(ctx, "link", opt_btn_width, small_button_height) then
        playback.link_transport = not playback.link_transport
        save_options()
    end
    r.ImGui_PopStyleColor(ctx, 1)

    if r.ImGui_IsItemHovered(ctx) then
        r.ImGui_SetTooltip(ctx, "Link transport\nRight-click for options")
    end

    if r.ImGui_BeginPopupContextItem(ctx, "##LinkOptions") then
        local start_from_cursor = playback.link_start_from_editcursor
        if r.ImGui_Checkbox(ctx, "Start arrange from edit cursor", start_from_cursor) then
            playback.link_start_from_editcursor = not playback.link_start_from_editcursor
            save_options()
        end
        if r.ImGui_IsItemHovered(ctx) then
            r.ImGui_SetTooltip(ctx, "When enabled: Arrange starts from current edit cursor position\nWhen disabled: Arrange starts at same position as media preview")
        end
        r.ImGui_EndPopup(ctx)
    end

    r.ImGui_SameLine(ctx, 0, 0)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), playback.auto_progress and active_color or inactive_text)
    if r.ImGui_Button(ctx, "prog", opt_btn_width, small_button_height) then
        playback.auto_progress = not playback.auto_progress
        if playback.auto_progress then
            playback.loop_play = false
            if playback.playing_preview then
                r.CF_Preview_SetValue(playback.playing_preview, "B_LOOP", 0)
            end
        end
        save_options()
    end
    r.ImGui_PopStyleColor(ctx, 1)

    if r.ImGui_IsItemHovered(ctx) then
        r.ImGui_SetTooltip(ctx, "Auto progress: play next file when current ends")
    end

    r.ImGui_SameLine(ctx, 0, 0)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), playback.preview_normalize and active_color or inactive_text)
    if r.ImGui_Button(ctx, "norm", opt_btn_width, small_button_height) then
        playback.preview_normalize = not playback.preview_normalize
        tkmb_norm.refresh()
        save_options()
    end
    r.ImGui_PopStyleColor(ctx, 1)
    if r.ImGui_IsItemHovered(ctx) then
        local mode_text = playback.preview_normalize_mode == "lufs"
            and string.format("LUFS, target %.1f LUFS", playback.lufs_normalize_target or -18.0)
            or string.format("peak, target %.1f dBFS", playback.preview_peak_target or -3.0)
        local now_text = (playback.preview_normalize and tkmb_norm.label ~= "") and ("\nThis file: " .. tkmb_norm.label) or ""
        r.ImGui_SetTooltip(ctx, "Normalize preview playback (" .. mode_text .. ")" .. now_text .. "\nRight-click for options")
    end
    if r.ImGui_BeginPopupContextItem(ctx, "##NormOptions") then
        if r.ImGui_Checkbox(ctx, "Normalize preview", playback.preview_normalize) then
            playback.preview_normalize = not playback.preview_normalize
            tkmb_norm.refresh()
            save_options()
        end
        r.ImGui_Separator(ctx)
        if r.ImGui_RadioButton(ctx, "Peak", playback.preview_normalize_mode ~= "lufs") then
            playback.preview_normalize_mode = "peak"
            tkmb_norm.refresh()
            save_options()
        end
        if r.ImGui_IsItemHovered(ctx) then
            r.ImGui_SetTooltip(ctx, "Brings every file's loudest peak to the target.\nInstant, uses the waveform the browser already reads.")
        end
        if r.ImGui_RadioButton(ctx, "LUFS", playback.preview_normalize_mode == "lufs") then
            playback.preview_normalize_mode = "lufs"
            tkmb_norm.refresh()
            save_options()
        end
        if r.ImGui_IsItemHovered(ctx) then
            r.ImGui_SetTooltip(ctx, "Uses the stored LUFS reading of a file (right-click a file > LUFS to analyse).\nFiles without a reading fall back to peak.")
        end
        r.ImGui_SetNextItemWidth(ctx, 140)
        local peak_changed, peak_value = r.ImGui_SliderDouble(ctx, "Peak target", playback.preview_peak_target or -3.0, -24.0, 0.0, "%.1f dBFS")
        if peak_changed then
            playback.preview_peak_target = peak_value
            tkmb_norm.refresh()
        end
        if r.ImGui_IsItemDeactivatedAfterEdit(ctx) then save_options() end
        r.ImGui_SetNextItemWidth(ctx, 140)
        local lufs_changed, lufs_value = r.ImGui_SliderDouble(ctx, "LUFS target", playback.lufs_normalize_target or -18.0, -36.0, -6.0, "%.1f LUFS")
        if lufs_changed then
            playback.lufs_normalize_target = lufs_value
            tkmb_norm.refresh()
        end
        if r.ImGui_IsItemDeactivatedAfterEdit(ctx) then save_options() end
        if r.ImGui_IsItemHovered(ctx) then
            r.ImGui_SetTooltip(ctx, "Shared with \"Insert normalized\" in the file menu.")
        end
        r.ImGui_EndPopup(ctx)
    end

    r.ImGui_PopStyleColor(ctx, 3)
    r.ImGui_PopStyleVar(ctx, 1)
    r.ImGui_PopFont(ctx)

    r.ImGui_Separator(ctx)

    local available_width = r.ImGui_GetContentRegionAvail(ctx)
    local knob_size = 25
    local num_knobs = 3
    local total_spacing = (num_knobs - 1) * 40  
    local knob_spacing = (available_width - knob_size * num_knobs - total_spacing) / 2  
    local min_rate = playback.use_original_speed and 0.5 or 0.1
    local max_rate = playback.use_original_speed and 2.0 or 5.0
    local draw_list = r.ImGui_GetWindowDrawList(ctx)

    r.ImGui_SetCursorPosX(ctx, knob_spacing)
    local pos_x, pos_y = r.ImGui_GetCursorScreenPos(ctx)
    local vol_knob_center_x = pos_x + knob_size * 0.5
    local vol_knob_center_y = pos_y + knob_size * 0.5
    r.ImGui_InvisibleButton(ctx, "##VolKnob", knob_size, knob_size)
    local vol_angle = (linear_to_db(playback.preview_volume) - (-40)) / (12 - (-40)) * 270 - 135
    r.ImGui_DrawList_AddCircle(draw_list, vol_knob_center_x, vol_knob_center_y, knob_size * 0.43, 0xFFFFFFFF, 32, 1)
    r.ImGui_DrawList_AddCircle(draw_list, vol_knob_center_x, vol_knob_center_y, knob_size * 0.4, active_color, 32, 2)
    r.ImGui_DrawList_AddCircleFilled(draw_list, vol_knob_center_x, vol_knob_center_y, knob_size * 0.35, 0x404040FF, 32)
    local vol_indicator_x = vol_knob_center_x + math.cos(math.rad(vol_angle)) * knob_size * 0.25
    local vol_indicator_y = vol_knob_center_y + math.sin(math.rad(vol_angle)) * knob_size * 0.25
    r.ImGui_DrawList_AddLine(draw_list, vol_knob_center_x, vol_knob_center_y, vol_indicator_x, vol_indicator_y, 0xFFFFFFFF, 2)

    if r.ImGui_IsItemActivated(ctx) then
        ImGui_Knob_drag_y["volume"] = { y0 = select(2, r.ImGui_GetMousePos(ctx)), v0 = linear_to_db(playback.preview_volume) }
    elseif r.ImGui_IsItemActive(ctx) and ImGui_Knob_drag_y["volume"] then
        local cur_y = select(2, r.ImGui_GetMousePos(ctx))
        local delta = ImGui_Knob_drag_y["volume"].y0 - cur_y
        local step = (12 - (-40)) / (r.ImGui_IsKeyDown(ctx, r.ImGui_Key_LeftCtrl()) and 2000 or r.ImGui_IsKeyDown(ctx, r.ImGui_Key_LeftShift()) and 1000 or 100)
        local nv = ImGui_Knob_drag_y["volume"].v0 + delta * step
        local new_db = math.max(-40, math.min(12, nv))
        playback.preview_volume = db_to_linear(new_db)

        if playback.is_video_playback or playback.is_midi_playback then
            if playback.video_preview_track then
                r.SetMediaTrackInfo_Value(playback.video_preview_track, "D_VOL", playback.preview_volume)
            end
        else
            if preview_track then
                r.SetMediaTrackInfo_Value(preview_track, "D_VOL", playback.preview_volume)
            end
            if use_cf_view and CF_Preview then
                r.CF_Preview_SetValue(CF_Preview, "D_VOLUME", playback.preview_volume)
            end
            if playback.playing_preview and not playback.is_paused then
                r.CF_Preview_SetValue(playback.playing_preview, "D_VOLUME", tkmb_norm.volume())
            end
        end
    elseif not r.ImGui_IsItemActive(ctx) then
        ImGui_Knob_drag_y["volume"] = nil
    end

    r.ImGui_SameLine(ctx, 0, 40) 

    pos_x, pos_y = r.ImGui_GetCursorScreenPos(ctx)
    local rate_knob_center_x = pos_x + knob_size * 0.5
    local rate_knob_center_y = pos_y + knob_size * 0.5

    local rate_disabled = not playback.use_original_speed

    r.ImGui_InvisibleButton(ctx, "##RateKnob", knob_size, knob_size)

    local rate_angle = (playback.effective_playrate - min_rate) / (max_rate - min_rate) * 270 - 135

    local knob_alpha = rate_disabled and 0.5 or 1.0
    local outer_ring_color = r.ImGui_ColorConvertDouble4ToU32(1.0, 1.0, 1.0, knob_alpha)
    local inner_ring_color = rate_disabled and r.ImGui_ColorConvertDouble4ToU32(0.5, 0.5, 0.5, knob_alpha) or active_color
    local fill_color = r.ImGui_ColorConvertDouble4ToU32(0.25, 0.25, 0.25, knob_alpha)
    local indicator_color = r.ImGui_ColorConvertDouble4ToU32(1.0, 1.0, 1.0, knob_alpha)

    r.ImGui_DrawList_AddCircle(draw_list, rate_knob_center_x, rate_knob_center_y, knob_size * 0.43, outer_ring_color, 32, 1)
    r.ImGui_DrawList_AddCircle(draw_list, rate_knob_center_x, rate_knob_center_y, knob_size * 0.4, inner_ring_color, 32, 2)
    r.ImGui_DrawList_AddCircleFilled(draw_list, rate_knob_center_x, rate_knob_center_y, knob_size * 0.35, fill_color, 32)
    local rate_indicator_x = rate_knob_center_x + math.cos(math.rad(rate_angle)) * knob_size * 0.25
    local rate_indicator_y = rate_knob_center_y + math.sin(math.rad(rate_angle)) * knob_size * 0.25
    r.ImGui_DrawList_AddLine(draw_list, rate_knob_center_x, rate_knob_center_y, rate_indicator_x, rate_indicator_y, indicator_color, 2)

    if not rate_disabled then
        if r.ImGui_IsItemActivated(ctx) then
            ImGui_Knob_drag_y["rate"] = { y0 = select(2, r.ImGui_GetMousePos(ctx)), v0 = playback.effective_playrate }
        elseif r.ImGui_IsItemActive(ctx) and ImGui_Knob_drag_y["rate"] then
            local cur_y = select(2, r.ImGui_GetMousePos(ctx))
            local delta = ImGui_Knob_drag_y["rate"].y0 - cur_y
            local step = (max_rate - min_rate) / (r.ImGui_IsKeyDown(ctx, r.ImGui_Key_LeftCtrl()) and 2000 or r.ImGui_IsKeyDown(ctx, r.ImGui_Key_LeftShift()) and 1000 or 100)
            local nv = ImGui_Knob_drag_y["rate"].v0 + delta * step
            local new_rate = math.max(min_rate, math.min(max_rate, nv))
            update_playrate(new_rate)
        elseif not r.ImGui_IsItemActive(ctx) then
            ImGui_Knob_drag_y["rate"] = nil
        end
    end

    r.ImGui_SameLine(ctx, 0, 40) 

    pos_x, pos_y = r.ImGui_GetCursorScreenPos(ctx)
    local pitch_knob_center_x = pos_x + knob_size * 0.5
    local pitch_knob_center_y = pos_y + knob_size * 0.5
    r.ImGui_InvisibleButton(ctx, "##PitchKnob", knob_size, knob_size)
    local display_pitch = tkmb_applied_pitch()
    local pitch_angle = (math.max(-12, math.min(12, display_pitch)) - (-12)) / (12 - (-12)) * 270 - 135
    r.ImGui_DrawList_AddCircle(draw_list, pitch_knob_center_x, pitch_knob_center_y, knob_size * 0.43, 0xFFFFFFFF, 32, 1)
    r.ImGui_DrawList_AddCircle(draw_list, pitch_knob_center_x, pitch_knob_center_y, knob_size * 0.4, active_color, 32, 2)
    r.ImGui_DrawList_AddCircleFilled(draw_list, pitch_knob_center_x, pitch_knob_center_y, knob_size * 0.35, 0x404040FF, 32)
    local pitch_indicator_x = pitch_knob_center_x + math.cos(math.rad(pitch_angle)) * knob_size * 0.25
    local pitch_indicator_y = pitch_knob_center_y + math.sin(math.rad(pitch_angle)) * knob_size * 0.25
    r.ImGui_DrawList_AddLine(draw_list, pitch_knob_center_x, pitch_knob_center_y, pitch_indicator_x, pitch_indicator_y, 0xFFFFFFFF, 2)

    if r.ImGui_IsItemActivated(ctx) then
        ImGui_Knob_drag_y["pitch"] = { y0 = select(2, r.ImGui_GetMousePos(ctx)), v0 = playback.current_pitch }
    elseif r.ImGui_IsItemActive(ctx) and ImGui_Knob_drag_y["pitch"] then
        local cur_y = select(2, r.ImGui_GetMousePos(ctx))
        local delta = ImGui_Knob_drag_y["pitch"].y0 - cur_y
        local step = (12 - (-12)) / (r.ImGui_IsKeyDown(ctx, r.ImGui_Key_LeftCtrl()) and 2000 or r.ImGui_IsKeyDown(ctx, r.ImGui_Key_LeftShift()) and 1000 or 100)
        local nv = ImGui_Knob_drag_y["pitch"].v0 + delta * step
        playback.current_pitch = math.floor(math.max(-12, math.min(12, nv)) + 0.5)
        if playback.playing_preview and not playback.is_paused then
            r.CF_Preview_SetValue(playback.playing_preview, "D_PITCH", tkmb_applied_pitch())
        end
    elseif not r.ImGui_IsItemActive(ctx) then
        ImGui_Knob_drag_y["pitch"] = nil
    end

    if r.ImGui_IsMouseClicked(ctx, 1) then
        local mouse_x, mouse_y = r.ImGui_GetMousePos(ctx)
        local vol_dist = math.sqrt((mouse_x - vol_knob_center_x)^2 + (mouse_y - vol_knob_center_y)^2)
        local rate_dist = math.sqrt((mouse_x - rate_knob_center_x)^2 + (mouse_y - rate_knob_center_y)^2)
        local pitch_dist = math.sqrt((mouse_x - pitch_knob_center_x)^2 + (mouse_y - pitch_knob_center_y)^2)

        if vol_dist < 20 then
            playback.preview_volume = 1.0
            if playback.is_video_playback or playback.is_midi_playback then
                if playback.video_preview_track then
                    r.SetMediaTrackInfo_Value(playback.video_preview_track, "D_VOL", playback.preview_volume)
                end
            else
                if preview_track then
                    r.SetMediaTrackInfo_Value(preview_track, "D_VOL", playback.preview_volume)
                end
                if playback.playing_preview and not playback.is_paused then
                    r.CF_Preview_SetValue(playback.playing_preview, "D_VOLUME", tkmb_norm.volume())
                end
            end
            ImGui_Knob_drag_y["volume"] = nil
        elseif rate_dist < 20 and playback.use_original_speed then
            update_playrate(1.0)
            ImGui_Knob_drag_y["rate"] = nil
        elseif pitch_dist < 20 then
            playback.current_pitch = 0
            if playback.playing_preview and not playback.is_paused then
                r.CF_Preview_SetValue(playback.playing_preview, "D_PITCH", tkmb_applied_pitch())
            end
            ImGui_Knob_drag_y["pitch"] = nil
        end
    end

    r.ImGui_PushFont(ctx, small_font, small_font_size)
    local value_y = r.ImGui_GetCursorPosY(ctx)

    local vol_text = "Vol " .. string.format("%.1f dB", linear_to_db(playback.preview_volume))
    local vol_text_w = r.ImGui_CalcTextSize(ctx, vol_text)
    r.ImGui_SetCursorPos(ctx, knob_spacing + knob_size * 0.5 - vol_text_w * 0.5, value_y)
    r.ImGui_Text(ctx, vol_text)

    local rate_text = "Rate " .. string.format("%.2fx", playback.effective_playrate)
    local rate_text_w = r.ImGui_CalcTextSize(ctx, rate_text)
    r.ImGui_SetCursorPos(ctx, knob_spacing + knob_size + 40 + knob_size * 0.5 - rate_text_w * 0.5, value_y)
    if not playback.use_original_speed then
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), tkmb_tk.grey(ui_settings.text_brightness * 0.5, 1.0))
    end
    r.ImGui_Text(ctx, rate_text)
    if not playback.use_original_speed then
        r.ImGui_PopStyleColor(ctx, 1)
    end

    local pitch_text = playback.tape_speed and ("Pitch " .. string.format("%.1f st", tkmb_applied_pitch())) or ("Pitch " .. string.format("%.0f st", tkmb_applied_pitch()))
    local pitch_text_w = r.ImGui_CalcTextSize(ctx, pitch_text)
    r.ImGui_SetCursorPos(ctx, knob_spacing + knob_size * 2 + 80 + knob_size * 0.5 - pitch_text_w * 0.5, value_y)
    r.ImGui_Text(ctx, pitch_text)

    r.ImGui_PopFont(ctx)
    -- The progress bar is the one part of the transport that can be switched off. The
    -- height is measured rather than assumed, so both layouts reclaim the space by
    -- themselves once it is gone.
    if ui_settings.show_progress_bar then
        r.ImGui_Separator(ctx)
        r.ImGui_Dummy(ctx, 0, 2)
        local width = r.ImGui_GetContentRegionAvail(ctx)
        local height = 12
        local draw_list = r.ImGui_GetWindowDrawList(ctx)
        local x, y = r.ImGui_GetCursorScreenPos(ctx)
        local toggle_size = 11
        local toggle_gap = 3
        local toggle_x = x + width - toggle_size
        local toggle_y = y + (height - toggle_size) * 0.5
        local text_width = math.max(0, width - toggle_size - toggle_gap)
        local function format_clock_pair(seconds, pad_minutes)
            seconds = math.max(0, seconds or 0)
            local mins = math.floor(seconds / 60)
            local secs = math.floor(seconds % 60)
            if pad_minutes then
                return string.format("%02d:%02d", mins, secs)
            end
            return string.format("%d:%02d", mins, secs)
        end
        if playback.playing_preview and playback.current_playing_file ~= "" and playback.playing_source then
            local retval, pos = r.CF_Preview_GetValue(playback.playing_preview, "D_POSITION")
            local source_length = r.GetMediaSourceLength(playback.playing_source)
            pos = pos or 0
            source_length = source_length or 1
            local adjusted_length = source_length / (playback.effective_playrate or 1.0)
            local progress = math.min(pos / adjusted_length, 1)
            local red, green
            if progress < 0.6 then
                red = 0.0
                green = 1.0
            elseif progress < 0.9 then
                local fade = (progress - 0.6) / 0.3
                red = fade
                green = 1.0
            else
                local fade = (progress - 0.9) / 0.1
                red = 1.0
                green = 1.0 - fade
            end
            local bar_color = r.ImGui_ColorConvertDouble4ToU32(red, green, 0.0, 1.0)
            r.ImGui_DrawList_AddRectFilled(draw_list, x, y, x + width * progress, y + height, bar_color)
            local adjusted_length = source_length / (playback.effective_playrate or 1.0)
            local time_text
            if ui_settings.time_display_compact then
                time_text = format_clock_pair(pos, true) .. " / " .. format_clock_pair(adjusted_length, false)
            else
                time_text = string.format("%.2f / %.2f s", pos, adjusted_length)
            end
            local text_w, text_h = r.ImGui_CalcTextSize(ctx, time_text)
            local text_x = x + (text_width - text_w) / 2
            local text_y = y + (height - text_h) / 2
            local outline_color = 0x000000FF
            r.ImGui_DrawList_AddText(draw_list, text_x - 1, text_y, outline_color, time_text)
            r.ImGui_DrawList_AddText(draw_list, text_x + 1, text_y, outline_color, time_text)
            r.ImGui_DrawList_AddText(draw_list, text_x, text_y - 1, outline_color, time_text)
            r.ImGui_DrawList_AddText(draw_list, text_x, text_y + 1, outline_color, time_text)
            r.ImGui_DrawList_AddText(draw_list, text_x, text_y, 0xFFFFFFFF, time_text)
        else
            local text = "PROGRESS......"
            local text_size_w, text_size_h = r.ImGui_CalcTextSize(ctx, text)
            local text_x = x + (text_width - text_size_w) / 2
            local text_y = y + (height - text_size_h) / 2
            r.ImGui_DrawList_AddText(draw_list, text_x, text_y, 0x888888FF, text)
        end
        r.ImGui_SetCursorScreenPos(ctx, toggle_x, toggle_y)
        r.ImGui_InvisibleButton(ctx, "##time_display_toggle", toggle_size, toggle_size)
        if r.ImGui_IsItemClicked(ctx, 0) then
            ui_settings.time_display_compact = not ui_settings.time_display_compact
        end
        local toggle_hovered = r.ImGui_IsItemHovered(ctx)
        local toggle_color = ui_settings.time_display_compact and 0x8ED26BFF or 0x6A6A6AFF
        local toggle_border = toggle_hovered and 0xFFFFFFFF or 0xC0C0C0FF
        r.ImGui_DrawList_AddCircleFilled(draw_list, toggle_x + toggle_size * 0.5, toggle_y + toggle_size * 0.5, toggle_size * 0.5 - 1, toggle_color)
        r.ImGui_DrawList_AddCircle(draw_list, toggle_x + toggle_size * 0.5, toggle_y + toggle_size * 0.5, toggle_size * 0.5 - 1, toggle_border, 0, 1)
        -- Reserve the bar's own rectangle and nothing more. The cursor is still parked on the
        -- toggle at the right-hand end of the bar, one row down, so a Dummy from there reserved
        -- a second bar's worth of height underneath - the empty strip that sat under the bar.
        r.ImGui_SetCursorScreenPos(ctx, x, y)
        r.ImGui_Dummy(ctx, width, height)
    end
    -- What the transport actually needs, so both layouts can reserve exactly that instead
    -- of a constant. It does not change while a divider is dragged, so reading it back a
    -- frame later is safe; only the font and the button height move it at all.
    ui.transport_h = r.ImGui_GetCursorPosY(ctx) - _start_y
end

function tkmb_ui.draw_topbar()
        local topbar_start_x = r.ImGui_GetCursorPosX(ctx)
        local spacing = 3
        -- What sits at the right-hand end of the bar: the menu button, the settings dot and
        -- the close dot, plus the offset the row is nudged in by. The search field and the
        -- settings title have to stay clear of it. Kept in step with the sizes further down.
        local icons_width = (14 * 2) + spacing + 5 + 1
        if ui.current_view_mode == "settings" then
            local dropdown_width = 20
            local title_width = r.ImGui_GetContentRegionAvail(ctx) - icons_width - dropdown_width - 3

            local settings_text_color = tkmb_tk.grey(ui_settings.text_brightness, 1.0)
            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_FrameBg(), 0x00000000) 
            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), settings_text_color)
            r.ImGui_SetNextItemWidth(ctx, title_width)
            r.ImGui_InputText(ctx, "##SettingsTitle", "SETTINGS", r.ImGui_InputTextFlags_ReadOnly())
            r.ImGui_PopStyleColor(ctx, 2)
        else
            local dropdown_width = 20
            local available_width = r.ImGui_GetContentRegionAvail(ctx) - icons_width - dropdown_width - 3

            -- Collections and Auto have no folder tree to show - switching to either forces
            -- flat_view - so the tree step is skipped there and the button cycles Flat and
            -- Compact only. Hiding the button altogether meant you could not reach Compact
            -- view from those modes at all.
            local tree_available = ui.current_view_mode ~= "collections" and ui.current_view_mode ~= "auto"
            local button_width = ui_settings.button_height or 20
            local view_buttons_width = button_width + spacing
            -- Collapse all sits next to the view button in Tree and Grouped view.
            local show_collapse = tkmb_tree.can_collapse()
            if show_collapse then view_buttons_width = view_buttons_width + button_width + spacing end
            do
                local accent_color = hsv_to_color(ui_settings.accent_hue, 1.0, 1.0)
                local text_col = tkmb_tk.grey(ui_settings.button_text_brightness, 1.0)

                local current_state
                if tree_available and not file_location.flat_view then
                    current_state = "T"
                elseif ui_settings.compact_view then
                    current_state = "C"
                elseif ui_settings.group_by_folder then
                    current_state = "G"
                else
                    current_state = "F"
                end

                r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FrameRounding(), 3)
                r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), accent_color)
                r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), r.ImGui_ColorConvertDouble4ToU32(0, 0, 0, 1))

                if r.ImGui_Button(ctx, current_state, button_width, 0) then
                    if current_state == "T" then
                        file_location.flat_view = true
                        ui_settings.compact_view = false
                        ui_settings.group_by_folder = false
                        search_filter.cached_location = ""
                    elseif current_state == "F" then
                        ui_settings.group_by_folder = true
                    elseif current_state == "G" then
                        ui_settings.group_by_folder = false
                        ui_settings.compact_view = true
                    elseif tree_available then
                        file_location.flat_view = false
                        ui_settings.compact_view = false
                        ui_settings.group_by_folder = false
                        search_filter.search_term = ""
                        search_filter.filtered_files = {}
                        tree_cache.cache = {}
                        if file_location.current_location ~= "" then
                            file_location.current_files = read_directory_recursive(file_location.current_location, false)
                        end
                        -- The tree comes back folded up, so open the way down to the
                        -- file you were on and scroll to it, as Show in Tree does.
                        local current = playback.current_playing_file or ""
                        local root = file_location.current_location:lower():gsub("\\", "/"):gsub("/+$", "")
                        if current ~= "" and root ~= "" and current:lower():gsub("\\", "/"):sub(1, #root + 1) == root .. "/" then
                            ui.reveal_tree_file = current
                        end
                    else
                        -- Compact back to Flat: no tree to fall back to here.
                        ui_settings.compact_view = false
                        ui_settings.group_by_folder = false
                        file_location.flat_view = true
                    end
                    -- Keep the file you were on in view. Without this a large list
                    -- opened at the top in the new view and you had to scroll back.
                    request_scroll_selected_file()
                    save_options()
                end
                r.ImGui_PopStyleColor(ctx, 2)
                r.ImGui_PopStyleVar(ctx, 1)

                if r.ImGui_IsItemHovered(ctx) then
                    local label
                    if current_state == "T" then
                        label = "Tree view"
                    elseif current_state == "F" then
                        label = "Flat view"
                    elseif current_state == "G" then
                        label = "Flat view, grouped by folder"
                    else
                        label = "Compact view"
                    end
                    local cycle = tree_available and "Tree -> Flat -> Grouped -> Compact" or "Flat -> Grouped -> Compact"
                    r.ImGui_SetTooltip(ctx, "View mode: " .. label .. "\nClick to cycle " .. cycle)
                end

                r.ImGui_SameLine(ctx, 0, spacing)

                if show_collapse then
                    local plain = tkmb_tk.grey(ui_settings.button_brightness, 1.0)
                    r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FrameRounding(), 3)
                    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), plain)
                    if r.ImGui_Button(ctx, "##tkmb_collapse_all", button_width, 0) then
                        tkmb_tree.collapse_all()
                    end
                    r.ImGui_PopStyleColor(ctx, 1)
                    r.ImGui_PopStyleVar(ctx, 1)
                    -- Two chevrons pointing up: everything folds away.
                    local x1, y1 = r.ImGui_GetItemRectMin(ctx)
                    local x2, y2 = r.ImGui_GetItemRectMax(ctx)
                    local dl = r.ImGui_GetWindowDrawList(ctx)
                    local cx, cy = (x1 + x2) * 0.5, (y1 + y2) * 0.5
                    local half = math.max(3, (x2 - x1) * 0.22)
                    local rise = half * 0.6
                    for _, oy in ipairs({ -rise * 0.9, rise * 0.9 }) do
                        local yb = cy + oy + rise * 0.5
                        r.ImGui_DrawList_AddLine(dl, cx - half, yb, cx, yb - rise, text_col, 1.5)
                        r.ImGui_DrawList_AddLine(dl, cx, yb - rise, cx + half, yb, text_col, 1.5)
                    end
                    if r.ImGui_IsItemHovered(ctx) then
                        r.ImGui_SetTooltip(ctx, "Collapse all folders (Shift+Left)")
                    end
                    r.ImGui_SameLine(ctx, 0, spacing)
                end
            end

            local dropdown_button_width = 20
            local all_btn_reserve = ((ui.current_view_mode ~= "collections" and ui.current_view_mode ~= "auto") and (ui_settings.button_height + 8 + spacing) or 0)
                + (ui_settings.button_height + 20 + spacing)
            local search_width = (available_width - view_buttons_width - all_btn_reserve) * 0.85 + dropdown_button_width - 5
            if search_width < 80 then search_width = 80 end

            local search_bg_color = tkmb_tk.grey(ui_settings.button_brightness, 1.0)
            local search_hover_color = tkmb_tk.grey(ui_settings.button_brightness * 1.2, 1.0)
            local text_color = tkmb_tk.grey(ui_settings.text_brightness, 1.0)

            r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FrameRounding(), 3)
            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_FrameBg(), search_bg_color)
            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_FrameBgHovered(), search_hover_color)
            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_FrameBgActive(), search_hover_color)
            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), text_color)
            r.ImGui_SetNextItemWidth(ctx, search_width)
            -- The box shows what is typed at once; the filter follows after a short
            -- pause, straight away on Enter / leaving the box, and at once when the
            -- box is emptied. A term set from elsewhere (clear button, history, a
            -- saved search) is picked up into the box.
            if tkmb_search.text == nil or search_filter.search_term ~= tkmb_search.applied then
                tkmb_search.text = search_filter.search_term
                tkmb_search.applied = search_filter.search_term
                tkmb_search.due = nil
            end
            local typed, typed_text = r.ImGui_InputText(ctx, "##Search", tkmb_search.text)
            local now = r.time_precise()
            if typed then
                tkmb_search.text = typed_text
                tkmb_search.due = now + ((typed_text == "") and 0 or tkmb_search.DELAY)
            end
            if tkmb_search.due and (r.ImGui_IsItemDeactivated(ctx) or r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_Enter())) then
                tkmb_search.due = now
            end
            local changed, new_search = false, search_filter.search_term
            if tkmb_search.due and now >= tkmb_search.due then
                tkmb_search.due = nil
                tkmb_search.applied = tkmb_search.text
                if tkmb_search.text ~= search_filter.search_term then
                    changed, new_search = true, tkmb_search.text
                end
            end
        r.ImGui_PopStyleColor(ctx, 4)
        r.ImGui_PopStyleVar(ctx, 1)
        if changed then
            search_filter.search_term = new_search
            clear_sort_cache()
            -- Folder, Auto and all-locations lists filter themselves where the list
            -- is built (tkmb_search.match), once per term; doing it here as well
            -- was a second full pass for every letter. Collections still filter here.
            if file_location.flat_view and ui.current_view_mode == "collections" then
                search_filter.filtered_files = {}
                if search_filter.search_term ~= "" then
                    local search_lower = string.lower(search_filter.search_term)
                    for _, file in ipairs(search_filter.cached_flat_files) do
                        local name_lower = file.name_lower or string.lower(file.name)
                        if string.find(name_lower, search_lower, 1, true) then
                            table.insert(search_filter.filtered_files, file)
                        end
                    end
                else
                    search_filter.filtered_files = search_filter.cached_flat_files
                end
            end
        end
        if r.ImGui_IsItemDeactivatedAfterEdit(ctx) and search_filter.search_term ~= "" then
            add_to_search_history(search_filter.search_term)
        end

        r.ImGui_SameLine(ctx, 0, 0)

        local transparent_color = r.ImGui_ColorConvertDouble4ToU32(0, 0, 0, 0)
        local accent_color = hsv_to_color(ui_settings.accent_hue, 1.0, 1.0)

        r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FrameRounding(), 3)
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), transparent_color)
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), transparent_color)
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonActive(), transparent_color)
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), accent_color)  
        if r.ImGui_ArrowButton(ctx, "##SearchHistory", r.ImGui_Dir_Down()) then
            r.ImGui_OpenPopup(ctx, "SearchHistoryPopup")
        end
        r.ImGui_PopStyleColor(ctx, 4)
        r.ImGui_PopStyleVar(ctx, 1)

        r.ImGui_SameLine(ctx, 0, 0)
        r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FrameRounding(), 3)
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), transparent_color)
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), transparent_color)
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonActive(), transparent_color)
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), accent_color)
        if r.ImGui_Button(ctx, "X##SearchClear", ui_settings.button_height, ui_settings.button_height) then
            search_filter.search_term = ""
            clear_sort_cache()
            if file_location.flat_view then
                search_filter.filtered_files = search_filter.cached_flat_files
            end
        end
        r.ImGui_PopStyleColor(ctx, 4)
        r.ImGui_PopStyleVar(ctx, 1)

        r.ImGui_SameLine(ctx, 0, 0)
        r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FrameRounding(), 3)
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), transparent_color)
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), transparent_color)
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonActive(), transparent_color)
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), accent_color)
        if r.ImGui_Button(ctx, "S##SearchSave", ui_settings.button_height, ui_settings.button_height) then
            local retval, new_name = r.GetUserInputs("Save Search", 1, "Name:,extrawidth=200", "")
            if retval then
                local trimmed = (new_name or ""):gsub("^%s+", ""):gsub("%s+$", "")
                if trimmed == "" then
                    r.ShowMessageBox("Please enter a name", "Save Search", 0)
                else
                    local ok, err = add_saved_search(trimmed)
                    if not ok then
                        r.ShowMessageBox(err or "Could not save search", "Save Search", 0)
                    end
                end
            end
        end
        r.ImGui_PopStyleColor(ctx, 4)
        r.ImGui_PopStyleVar(ctx, 1)
        if ui.current_view_mode ~= "collections" and ui.current_view_mode ~= "auto" then
            r.ImGui_SameLine(ctx, 0, 0)
            r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FrameRounding(), 3)
            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), transparent_color)
            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), transparent_color)
            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonActive(), transparent_color)
            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), file_location.search_all and hsv_to_color(ui_settings.selection_hue, 1.0, 1.0) or accent_color)
            if r.ImGui_Button(ctx, "All##SearchAllLocations", ui_settings.button_height + 8, ui_settings.button_height) then
                file_location.search_all = not file_location.search_all
                if file_location.search_all then
                    file_location.prev_flat_view = file_location.flat_view
                    file_location.flat_view = true
                else
                    if file_location.prev_flat_view ~= nil then
                        file_location.flat_view = file_location.prev_flat_view
                        file_location.prev_flat_view = nil
                    end
                end
                search_filter.cached_location = ""
                search_filter.cached_flat_files = {}
                clear_sort_cache()
                save_options()
            end
            r.ImGui_PopStyleColor(ctx, 4)
            r.ImGui_PopStyleVar(ctx, 1)
            if r.ImGui_IsItemHovered(ctx) then
                r.ImGui_SetTooltip(ctx, "Search across all saved locations (cached folders only)\nForces flat view while active")
            end
        end

        if r.ImGui_BeginPopup(ctx, "SearchHistoryPopup") then
            if #search_filter.search_history > 0 then
                r.ImGui_Text(ctx, "search history:")
                r.ImGui_Separator(ctx)
                for i, history_term in ipairs(search_filter.search_history) do
                    if r.ImGui_Selectable(ctx, history_term, false) then
                        search_filter.search_term = history_term
                        if file_location.flat_view and ui.current_view_mode ~= "collections" then
                            search_filter.filtered_files = {}
                            if search_filter.search_term ~= "" then
                                local search_lower = string.lower(search_filter.search_term)
                                for _, file in ipairs(search_filter.cached_flat_files) do
                                    local name_lower = file.name_lower or string.lower(file.name)
                                    local parent_lower = string.lower(file.parent_folder or "")
                                    if string.find(name_lower, search_lower, 1, true) or string.find(parent_lower, search_lower, 1, true) then
                                        table.insert(search_filter.filtered_files, file)
                                    end
                                end
                            else
                                search_filter.filtered_files = search_filter.cached_flat_files
                            end
                        elseif file_location.flat_view and ui.current_view_mode == "collections" then
                            search_filter.filtered_files = {}
                            if search_filter.search_term ~= "" then
                                local search_lower = string.lower(search_filter.search_term)
                                for _, file in ipairs(search_filter.cached_flat_files) do
                                    local name_lower = file.name_lower or string.lower(file.name)
                                    if string.find(name_lower, search_lower, 1, true) then
                                        table.insert(search_filter.filtered_files, file)
                                    end
                                end
                            else
                                search_filter.filtered_files = search_filter.cached_flat_files
                            end
                        end
                        r.ImGui_CloseCurrentPopup(ctx)
                    end
                end
            else
                r.ImGui_Text(ctx, "No search history")
            end
            r.ImGui_EndPopup(ctx)
        end
        end  
        r.ImGui_SameLine(ctx)

        local avail_width = r.ImGui_GetContentRegionAvail(ctx)
        local spacing = 3
        local offset_left = 5
        local offset_up = 3
        local buttons_y = r.ImGui_GetCursorPosY(ctx) - offset_up

        local is_folder_view = ui.current_view_mode == "folders"
        local refresh_enabled = is_folder_view and file_location.current_location ~= ""

        -- Two dots, the buttons the rest of the TK scripts use: white opens the menu that
        -- compact view already had, red closes. The row of hand-drawn icons this replaces
        -- cost width the strip layout has none of, and everything it did is in that menu.
        local dot_size = 14
        local used_width = (dot_size * 2) + spacing
        r.ImGui_SetCursorPosX(ctx, r.ImGui_GetCursorPosX(ctx) + avail_width - used_width - offset_left - 1)
        r.ImGui_SetCursorPosY(ctx, buttons_y + 3)

        local drawList = r.ImGui_GetWindowDrawList(ctx)

        local menu_x, menu_y = r.ImGui_GetCursorScreenPos(ctx)
        if r.ImGui_InvisibleButton(ctx, "##topbar_menu", dot_size, dot_size) then
            r.ImGui_OpenPopup(ctx, "tk_topbar_menu")
        end
        local menu_hovered = r.ImGui_IsItemHovered(ctx)
        r.ImGui_DrawList_AddCircleFilled(drawList, menu_x + dot_size / 2, menu_y + dot_size / 2, dot_size * 0.32,
            menu_hovered and 0xFFFFFFFF or 0xCFCFCFFF)
        if menu_hovered then
            r.ImGui_SetTooltip(ctx, "More actions")
        end

        r.ImGui_SameLine(ctx, 0, spacing)
        r.ImGui_SetCursorPosY(ctx, buttons_y + 3)
        local cl_x, cl_y = r.ImGui_GetCursorScreenPos(ctx)
        if r.ImGui_InvisibleButton(ctx, "##topbar_close", dot_size, dot_size) then
            ui.request_close = true
        end
        local cl_hovered = r.ImGui_IsItemHovered(ctx)
        r.ImGui_DrawList_AddCircleFilled(drawList, cl_x + dot_size / 2, cl_y + dot_size / 2, dot_size * 0.32,
            cl_hovered and 0xFF6B6BFF or 0xD03A3AFF)
        if cl_hovered then
            r.ImGui_SetTooltip(ctx, "Close")
        end

        if r.ImGui_BeginPopup(ctx, "tk_topbar_menu") then
            if refresh_enabled then
                if r.ImGui_MenuItem(ctx, "Refresh folder cache") then
                    tree_cache.cache[file_location.current_location] = nil
                    refresh_file_cache(file_location.current_location)
                    search_filter.cached_location = ""
                    search_filter.cached_flat_files = {}
                    get_flat_file_list(file_location.current_location)
                    if not file_location.flat_view then
                        file_location.current_files = read_directory_recursive(file_location.current_location, false)
                    end
                end
                -- Only flagged here: opening a modal from inside an open popup does not take.
                if r.ImGui_MenuItem(ctx, "Refresh all folder caches...") then
                    ui.pending_refresh_all = true
                end
                r.ImGui_Separator(ctx)
            end
            if r.ImGui_MenuItem(ctx, "RS5K Manager") then
                toggle_mpl_rs5k_manager()
            end
            local video_is_open = is_video_window_open()
            if r.ImGui_MenuItem(ctx, video_is_open and "Close Video Window" or "Open Video Window") then
                r.Main_OnCommand(50125, 0)
            end
            r.ImGui_Separator(ctx)
            if r.ImGui_MenuItem(ctx, "Settings", nil, tkmb_setwin.open and tkmb_setwin.tab == "settings") then
                tkmb_setwin.toggle("settings")
            end
            if r.ImGui_MenuItem(ctx, "Keyboard Shortcuts", nil, tkmb_setwin.open and tkmb_setwin.tab == "shortcuts") then
                tkmb_setwin.toggle("shortcuts")
            end
            r.ImGui_Separator(ctx)
            if r.ImGui_MenuItem(ctx, "Close") then
                ui.request_close = true
            end
            r.ImGui_EndPopup(ctx)
        end

        if ui.pending_refresh_all then
            ui.pending_refresh_all = nil
            r.ImGui_OpenPopup(ctx, "RefreshAllConfirm")
        end
        if r.ImGui_BeginPopupModal(ctx, "RefreshAllConfirm", nil, r.ImGui_WindowFlags_AlwaysAutoResize()) then
            local loc_count = #(file_location.locations or {})
            r.ImGui_Text(ctx, "Refresh the cache of all " .. loc_count .. " folder location(s)?")
            r.ImGui_Text(ctx, "This rescans every location for changes and may take a while.")
            r.ImGui_Dummy(ctx, 0, 4)
            if r.ImGui_Button(ctx, "Refresh all", 120, 0) then
                refresh_all_locations()
                search_filter.cached_location = ""
                search_filter.cached_flat_files = {}
                if file_location.current_location ~= "" then
                    get_flat_file_list(file_location.current_location)
                    if not file_location.flat_view then
                        file_location.current_files = read_directory_recursive(file_location.current_location, false)
                    end
                end
                r.ImGui_CloseCurrentPopup(ctx)
            end
            r.ImGui_SameLine(ctx)
            if r.ImGui_Button(ctx, "Cancel", 120, 0) then
                r.ImGui_CloseCurrentPopup(ctx)
            end
            r.ImGui_EndPopup(ctx)
        end

        r.ImGui_Separator(ctx)


    if ui.current_view_mode ~= "settings" and ui.current_view_mode ~= "shortcuts" then
        if (file_location.flat_view and file_location.current_location ~= "") or ui.current_view_mode == "collections" or ui.current_view_mode == "auto" then
            if ui.current_view_mode ~= "collections" then
                r.ImGui_Dummy(ctx, 0, 3)
                r.ImGui_SameLine(ctx, 0, 1)
            else
                r.ImGui_Dummy(ctx, 0, 3)
            end
            -- What is on screen, so the count follows the loops / one-shots
            -- filter instead of reporting the list it was applied to, and it
            -- names the total it came from while the filter is holding some
            -- of it back.
            local shown_count = #(ui.visible_files or search_filter.filtered_files)
            local from_count = tkmb_shape.filtered_from or 0
            if tkmb_shape.mode ~= "all" and from_count > shown_count then
                r.ImGui_Text(ctx, string.format("%d of %d files", shown_count, from_count))
                if r.ImGui_IsItemHovered(ctx) then
                    r.ImGui_SetTooltip(ctx, string.format("%d hidden by the %s filter", from_count - shown_count,
                        tkmb_shape.mode == "loop" and "Loop" or "Shot"))
                end
            else
                r.ImGui_Text(ctx, string.format("%d files", shown_count))
            end

            r.ImGui_SameLine(ctx, 0, 10)

            local transparent = r.ImGui_ColorConvertDouble4ToU32(0, 0, 0, 0)
            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), transparent)
            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), transparent)
            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonActive(), transparent)
            r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FramePadding(), 0, 0)  

            if r.ImGui_Button(ctx, "Start") then
                if #ui.visible_files > 0 then
                    ui.selected_index = 1
                    ui.scroll_to_top = true  
                end
            end

            r.ImGui_PopStyleVar(ctx, 1)
            r.ImGui_PopStyleColor(ctx, 3)

            do
                local icon_size = 16
                local gap = 4
                r.ImGui_SameLine(ctx, 0, 12)

                local dl = r.ImGui_GetWindowDrawList(ctx)
                local accent_color = hsv_to_color(ui_settings.accent_hue, 0.9, 1.0)
                local dim_color = r.ImGui_ColorConvertDouble4ToU32(0.45, 0.45, 0.45, 1.0)
                local hover_color = hsv_to_color(ui_settings.accent_hue, 0.6, 1.0)

                local filters_seq = {
                    {key = "filter_audio", kind = "audio", tip = "Toggle Audio files (wav, mp3, aif, aiff, flac, ogg, wma, m4a, aac)"},
                    {key = "filter_midi",  kind = "midi",  tip = "Toggle MIDI files (mid, midi)"},
                    {key = "filter_video", kind = "video", tip = "Toggle Video files (mp4, mov, avi, wmv, mkv)"},
                    {key = "filter_image", kind = "image", tip = "Toggle Image files (jpg, jpeg, png, gif, bmp)"}
                }

                for i, f in ipairs(filters_seq) do
                    if i > 1 then r.ImGui_SameLine(ctx, 0, gap) end
                    local cx, cy = r.ImGui_GetCursorScreenPos(ctx)
                    if r.ImGui_InvisibleButton(ctx, "##tk_ftype_" .. f.kind, icon_size, icon_size) then
                        ui_settings[f.key] = not ui_settings[f.key]
                        apply_filter_change()
                    end
                    local hovered = r.ImGui_IsItemHovered(ctx)
                    if hovered then
                        r.ImGui_SetTooltip(ctx, f.tip)
                    end
                    local active = ui_settings[f.key]
                    local col = active and (hovered and hover_color or accent_color) or dim_color
                    tk_draw_filter_icon(dl, f.kind, cx, cy, icon_size, col)
                end

                -- The loops / one-shots filter belongs with the four beside it rather than on
                -- the search bar: it filters the same list. One button cycling through three
                -- states, all three drawn in the accent colour - the label already says which
                -- state it is in, so colouring it as well only adds noise. Hover shows as a
                -- faint wash behind the label, the way the icons light up.
                r.ImGui_SameLine(ctx, 0, 12)
                r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FrameRounding(), 3)
                r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FramePadding(), 0, 0)
                r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), transparent)
                r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), hsv_to_color(ui_settings.accent_hue, 0.6, 1.0, 0.22))
                r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonActive(), hsv_to_color(ui_settings.accent_hue, 0.9, 1.0, 0.35))
                r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), accent_color)
                if r.ImGui_Button(ctx, ((tkmb_shape.mode == "loop") and "Loop" or (tkmb_shape.mode == "oneshot") and "Shot" or "L/S") .. "##ShapeFilter", 38, icon_size) then
                    tkmb_shape.mode = (tkmb_shape.mode == "all") and "loop" or (tkmb_shape.mode == "loop") and "oneshot" or "all"
                    tkmb_shape.filter_key = nil
                    tkmb_shape.filter_cache = nil
                    search_filter._search_render_key = nil
                    search_filter._search_render_cache = nil
                    clear_sort_cache()
                    save_options()
                end
                r.ImGui_PopStyleColor(ctx, 4)
                r.ImGui_PopStyleVar(ctx, 2)
                if r.ImGui_IsItemHovered(ctx) then
                    r.ImGui_SetTooltip(ctx, "Loops / one-shots filter - click to cycle\n\nL/S  everything\nLoop  loops only\nShot  one-shots only\n\nRead from the name and folder, refined by bar length and\nwaveform where those are already known. Files it cannot\nplace stay visible under both. Hover a file to see why.")
                end
            end
        end
    end
end

-- Settings and the shortcuts sheet used to replace the file list, which made
-- them hard to use in a narrow dock. They now live in a window of their own
-- (tkmb_setwin, two tabs), so the browser keeps showing its files beside them.
tkmb_setwin = { open = false, tab = "settings", select_tab = nil, focused = false }

-- Open on a tab; asking for the tab that is already showing closes the window.
function tkmb_setwin.toggle(tab)
    if tkmb_setwin.open and tkmb_setwin.tab == tab then
        tkmb_setwin.open = false
    else
        tkmb_setwin.open = true
        tkmb_setwin.tab = tab
        tkmb_setwin.select_tab = tab
    end
end

-- One of the two page buttons at the top: accent colour for the page that is
-- showing, the browser's button colour for the other.
function tkmb_setwin.page_button(label, tab, width)
    local active = tkmb_setwin.tab == tab
    local b = ui_settings.button_brightness or 0.25
    local base = active and hsv_to_color(ui_settings.accent_hue, 0.75, 0.70, 1.0)
        or tkmb_tk.grey(b, 1.0)
    local hover = active and hsv_to_color(ui_settings.accent_hue, 0.75, 0.85, 1.0)
        or tkmb_tk.grey(math.min(1, b * 1.2), 1.0)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), base)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), hover)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonActive(), base)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), tkmb_tags.ink(base))
    if r.ImGui_Button(ctx, label .. "##tkmb_setwin_page_" .. tab, width, 0) then
        tkmb_setwin.tab = tab
    end
    r.ImGui_PopStyleColor(ctx, 4)
end

-- Drawn after the browser window, inside the same style pushes, so it has the
-- browser's colours and font. ImGui remembers its size, position and dock.
function tkmb_setwin.draw()
    tkmb_setwin.focused = false
    if not tkmb_setwin.open then return end
    if tkmb_setwin.select_tab then
        tkmb_setwin.tab = tkmb_setwin.select_tab
        tkmb_setwin.select_tab = nil
    end
    -- The title bar (and its tab when docked) in the window colour rather than
    -- ImGui's default blue.
    local bg = ui_settings.window_bg_brightness or 0.12
    local title_bg = tkmb_tk.grey(bg, 1.0)
    local title_colors = { r.ImGui_Col_TitleBg(), r.ImGui_Col_TitleBgActive(), r.ImGui_Col_TitleBgCollapsed() }
    for _, name in ipairs({ "ImGui_Col_Tab", "ImGui_Col_TabHovered", "ImGui_Col_TabSelected", "ImGui_Col_TabActive",
                            "ImGui_Col_TabDimmed", "ImGui_Col_TabDimmedSelected", "ImGui_Col_TabUnfocused", "ImGui_Col_TabUnfocusedActive" }) do
        if r[name] then title_colors[#title_colors + 1] = r[name]() end
    end
    for _, col in ipairs(title_colors) do r.ImGui_PushStyleColor(ctx, col, title_bg) end
    r.ImGui_SetNextWindowSize(ctx, 560, 680, r.ImGui_Cond_FirstUseEver())
    -- No ImGui title bar: like the browser itself, the window draws its own header
    -- with the red close dot the TK scripts use. It moves by dragging any empty spot.
    local visible, open = r.ImGui_Begin(ctx, "TK Media Browser - Settings###tkmb_settings_window", true,
        r.ImGui_WindowFlags_NoCollapse() | r.ImGui_WindowFlags_NoTitleBar())
    r.ImGui_PopStyleColor(ctx, #title_colors)
    if visible then
        tkmb_setwin.focused = r.ImGui_IsWindowFocused(ctx, r.ImGui_FocusedFlags_RootAndChildWindows())
        if tkmb_setwin.focused and r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_Escape())
            and not r.ImGui_IsPopupOpen(ctx, '', r.ImGui_PopupFlags_AnyPopupId()) then
            open = false
        end
        do
            local dot_size = 14
            local start_x = r.ImGui_GetCursorPosX(ctx)
            local row_w = r.ImGui_GetContentRegionAvail(ctx)
            r.ImGui_AlignTextToFramePadding(ctx)
            r.ImGui_Text(ctx, "TK Media Browser - Settings")
            r.ImGui_SameLine(ctx)
            r.ImGui_SetCursorPosX(ctx, start_x + row_w - dot_size)
            local cl_x, cl_y = r.ImGui_GetCursorScreenPos(ctx)
            local line_h = r.ImGui_GetFrameHeight(ctx)
            r.ImGui_SetCursorPosY(ctx, r.ImGui_GetCursorPosY(ctx) + (line_h - dot_size) * 0.5)
            cl_y = cl_y + (line_h - dot_size) * 0.5
            if r.ImGui_InvisibleButton(ctx, "##tkmb_setwin_close", dot_size, dot_size) then
                open = false
            end
            local cl_hovered = r.ImGui_IsItemHovered(ctx)
            r.ImGui_DrawList_AddCircleFilled(r.ImGui_GetWindowDrawList(ctx), cl_x + dot_size / 2, cl_y + dot_size / 2, dot_size * 0.32,
                cl_hovered and 0xFF6B6BFF or 0xD03A3AFF)
            if cl_hovered then
                r.ImGui_SetTooltip(ctx, "Close")
            end
        end
        r.ImGui_Separator(ctx)
        r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FrameRounding(), 3)
        local avail = r.ImGui_GetContentRegionAvail(ctx)
        local spacing = 4
        local w = math.floor((avail - spacing) / 2)
        tkmb_setwin.page_button("Settings", "settings", w)
        r.ImGui_SameLine(ctx, 0, spacing)
        tkmb_setwin.page_button("Keyboard Shortcuts", "shortcuts", w)
        r.ImGui_PopStyleVar(ctx, 1)
        r.ImGui_Spacing(ctx)
        -- The page scrolls inside a child, so the buttons stay in view. Sliders get
        -- a fixed width: by default they take two thirds of the window, which
        -- pushed their labels off the right edge unless the window was made very wide.
        if r.ImGui_BeginChild(ctx, "##tkmb_setwin_page", 0, 0) then
            r.ImGui_PushItemWidth(ctx, 200)
            if tkmb_setwin.tab == "shortcuts" then
                tkmb_ui.draw_shortcuts_page()
            else
                tkmb_ui.draw_settings_page()
            end
            r.ImGui_PopItemWidth(ctx)
            r.ImGui_EndChild(ctx)
        end
        r.ImGui_End(ctx)
    end
    if not open then tkmb_setwin.open = false end
end

function tkmb_ui.draw_settings_page()
    r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FrameRounding(), 3)
    r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_GrabRounding(), 3)

    local accent_color = hsv_to_color(ui_settings.accent_hue)
    local accent_hover = hsv_to_color(ui_settings.accent_hue, 1.0, 0.8)
    local accent_active = hsv_to_color(ui_settings.accent_hue, 1.0, 0.6)

    local button_color = tkmb_tk.grey(ui_settings.button_brightness, 1.0)
    local button_hover = tkmb_tk.grey(ui_settings.button_brightness * 1.2, 1.0)
    local button_active = tkmb_tk.grey(ui_settings.button_brightness * 1.4, 1.0)

    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_SliderGrab(), accent_color)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_SliderGrabActive(), accent_active)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), button_color)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), button_hover)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonActive(), button_active)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_FrameBg(), button_color)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_FrameBgHovered(), button_hover)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_FrameBgActive(), button_active)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_CheckMark(), accent_color)

    r.ImGui_Spacing(ctx)

    local header_color = tkmb_tk.grey(ui_settings.text_brightness, 1.0)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), header_color)
    r.ImGui_SeparatorText(ctx, "Settings Presets")
    r.ImGui_PopStyleColor(ctx, 1)

    r.ImGui_Spacing(ctx)

    local preset_list = get_preset_list()
    if not ui.selected_preset_index then ui.selected_preset_index = 1 end
    if not ui.new_preset_name then ui.new_preset_name = "" end

    if #preset_list > 0 then
        r.ImGui_Text(ctx, "Available Presets:")
        r.ImGui_SetNextItemWidth(ctx, 300)
        local combo_items = table.concat(preset_list, "\0") .. "\0"
        local changed, new_index = r.ImGui_Combo(ctx, "##presets", ui.selected_preset_index - 1, combo_items)
        if changed then
            ui.selected_preset_index = new_index + 1
        end

        r.ImGui_SameLine(ctx)
        if r.ImGui_Button(ctx, "Load Preset") then
            if preset_list[ui.selected_preset_index] then
                local success, error_msg = load_preset(preset_list[ui.selected_preset_index])
                if not success then
                    r.ShowMessageBox("Failed to load preset: " .. error_msg, "Error", 0)
                end
            end
        end

        r.ImGui_SameLine(ctx)
        if r.ImGui_Button(ctx, "Resave") then
            if preset_list[ui.selected_preset_index] then
                local preset_name = preset_list[ui.selected_preset_index]
                if save_preset(preset_name) then
                else
                    r.ShowMessageBox("Failed to resave preset", "Error", 0)
                end
            end
        end

        r.ImGui_SameLine(ctx)
        if r.ImGui_Button(ctx, "Delete") then
            if preset_list[ui.selected_preset_index] then
                local ret = r.ShowMessageBox("Delete preset '" .. preset_list[ui.selected_preset_index] .. "'?", "Confirm", 4)
                if ret == 6 then 
                    delete_preset(preset_list[ui.selected_preset_index])
                    ui.selected_preset_index = 1
                end
            end
        end
    else
        r.ImGui_Text(ctx, "No presets found")
    end

    r.ImGui_Spacing(ctx)
    r.ImGui_Text(ctx, "Save Current Settings as Preset:")
    r.ImGui_SetNextItemWidth(ctx, 300)
    local ret, new_name = r.ImGui_InputText(ctx, "##preset_name", ui.new_preset_name)
    if ret then
        ui.new_preset_name = new_name
    end

    r.ImGui_SameLine(ctx)
    if r.ImGui_Button(ctx, "Save Preset") then
        if ui.new_preset_name and ui.new_preset_name ~= "" then
            if save_preset(ui.new_preset_name) then
                ui.new_preset_name = ""
            else
                r.ShowMessageBox("Failed to save preset", "Error", 0)
            end
        else
            r.ShowMessageBox("Please enter a preset name", "Error", 0)
        end
    end

    r.ImGui_Spacing(ctx)
    r.ImGui_Spacing(ctx)

    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), header_color)
    r.ImGui_SeparatorText(ctx, "GUI Styling")
    r.ImGui_PopStyleColor(ctx, 1)
    r.ImGui_Spacing(ctx)
    local tk_changed, tk_on = r.ImGui_Checkbox(ctx, "Follow TK Theme", ui_settings.follow_tk_theme == true)
    if tk_changed then
        ui_settings.follow_tk_theme = tk_on
        tkmb_tk.apply(true)
        save_options()
    end
    if r.ImGui_IsItemHovered(ctx) then
        r.ImGui_SetTooltip(ctx, "Window, text, grid, button and accent colours from the TK Theme you have loaded,\n"
            .. "following its look, accent and colour settings live. Your own colours below are kept\n"
            .. "and come back when this is off. Needs TK Theme with its Settings window opened once.")
    end
    if ui_settings.follow_tk_theme and not tkmb_tk.on then
        r.ImGui_SameLine(ctx)
        r.ImGui_TextDisabled(ctx, "(no TK Theme colours found)")
    end
    r.ImGui_Spacing(ctx)


    r.ImGui_Spacing(ctx)

    tkmb_tk.lock = tkmb_tk.on
    if tkmb_tk.lock then r.ImGui_BeginDisabled(ctx) end
    local bg_changed, new_bg = r.ImGui_SliderDouble(ctx, "Window Color (Black to White)", ui_settings.window_bg_brightness, 0.0, 1.0, "%.2f")
    if bg_changed then
        ui_settings.window_bg_brightness = new_bg
        save_options()
    end
    if tkmb_tk.lock then r.ImGui_EndDisabled(ctx) end

    r.ImGui_Spacing(ctx)
    local opacity_changed, new_opacity = r.ImGui_SliderDouble(ctx, "Window Opacity", ui_settings.window_opacity, 0.0, 1.0, "%.2f")
    if opacity_changed then
        ui_settings.window_opacity = new_opacity
        save_options()
    end

    r.ImGui_Spacing(ctx)
    tkmb_tk.lock = tkmb_tk.on
    if tkmb_tk.lock then r.ImGui_BeginDisabled(ctx) end
    local text_changed, new_text = r.ImGui_SliderDouble(ctx, "Text Color (Black to White)", ui_settings.text_brightness, 0.0, 1.0, "%.2f")
    if text_changed then
        ui_settings.text_brightness = new_text
        save_options()
    end
    if tkmb_tk.lock then r.ImGui_EndDisabled(ctx) end

    r.ImGui_Spacing(ctx)
    tkmb_tk.lock = tkmb_tk.on
    if tkmb_tk.lock then r.ImGui_BeginDisabled(ctx) end
    local grid_changed, new_grid = r.ImGui_SliderDouble(ctx, "Grid & Ruler Color (Black to White)", ui_settings.grid_brightness, 0.0, 1.0, "%.2f")
    if grid_changed then
        ui_settings.grid_brightness = new_grid
        save_options()
    end
    if tkmb_tk.lock then r.ImGui_EndDisabled(ctx) end

    r.ImGui_Spacing(ctx)
    tkmb_tk.lock = tkmb_tk.on
    if tkmb_tk.lock then r.ImGui_BeginDisabled(ctx) end
    local button_changed, new_button = r.ImGui_SliderDouble(ctx, "Button Color (Black to White)", ui_settings.button_brightness, 0.0, 1.0, "%.2f")
    if button_changed then
        ui_settings.button_brightness = new_button
        save_options()
    end
    if tkmb_tk.lock then r.ImGui_EndDisabled(ctx) end

    r.ImGui_Spacing(ctx)
    tkmb_tk.lock = tkmb_tk.on
    if tkmb_tk.lock then r.ImGui_BeginDisabled(ctx) end
    local button_text_changed, new_button_text = r.ImGui_SliderDouble(ctx, "Button Text Color (Black to White)", ui_settings.button_text_brightness, 0.0, 1.0, "%.2f")
    if button_text_changed then
        ui_settings.button_text_brightness = new_button_text
        save_options()
    end
    if tkmb_tk.lock then r.ImGui_EndDisabled(ctx) end

    r.ImGui_Spacing(ctx)
    local waveform_hue_changed, new_waveform_hue = r.ImGui_SliderDouble(ctx, "Waveform Color (Hue)", ui_settings.waveform_hue, 0.0, 1.0, "%.2f")
    if waveform_hue_changed then
        ui_settings.waveform_hue = new_waveform_hue
        save_options()
    end

    r.ImGui_Spacing(ctx)
    local waveform_thickness_changed, new_waveform_thickness = r.ImGui_SliderDouble(ctx, "Waveform Line Thickness", ui_settings.waveform_thickness, 1.0, 5.0, "%.1f")
    if waveform_thickness_changed then
        ui_settings.waveform_thickness = new_waveform_thickness
        save_options()
    end

    r.ImGui_Spacing(ctx)
    local resolution_changed, new_resolution = r.ImGui_SliderDouble(ctx, "Waveform Resolution Detail", ui_settings.waveform_resolution_multiplier, 1.0, 8.0, "%.1fx")
    if resolution_changed then
        ui_settings.waveform_resolution_multiplier = new_resolution
        waveform.cache = {}
        waveform.cache_file = ""
        waveform.spectral_cache = {}
        waveform.spectral_cache_file = ""
        save_options()
    end

    r.ImGui_Spacing(ctx)
    tkmb_tk.lock = tkmb_tk.on
    if tkmb_tk.lock then r.ImGui_BeginDisabled(ctx) end
    local accent_hue_changed, new_accent_hue = r.ImGui_SliderDouble(ctx, "Accent Color (Hue)", ui_settings.accent_hue, 0.0, 1.0, "%.2f")
    if accent_hue_changed then
        ui_settings.accent_hue = new_accent_hue
        save_options()
    end
    if tkmb_tk.lock then r.ImGui_EndDisabled(ctx) end

    r.ImGui_Spacing(ctx)
    tkmb_tk.lock = tkmb_tk.on
    if tkmb_tk.lock then r.ImGui_BeginDisabled(ctx) end
    local selection_hue_changed, new_selection_hue = r.ImGui_SliderDouble(ctx, "Selection Color (Hue)", ui_settings.selection_hue, 0.0, 1.0, "%.2f")
    if selection_hue_changed then
        ui_settings.selection_hue = new_selection_hue
        save_options()
    end
    if tkmb_tk.lock then r.ImGui_EndDisabled(ctx) end

    r.ImGui_Spacing(ctx)
    local selection_sat_changed, new_selection_sat = r.ImGui_SliderDouble(ctx, "Selection Saturation (0=Gray, 1=Color)", ui_settings.selection_saturation, 0.0, 1.0, "%.2f")
    if selection_sat_changed then
        ui_settings.selection_saturation = new_selection_sat
        save_options()
    end

    r.ImGui_Spacing(ctx)
    local button_height_changed, new_button_height = r.ImGui_SliderInt(ctx, "Folder/Collection Button Height", ui_settings.button_height, 15, 50)
    if button_height_changed then
        ui_settings.button_height = new_button_height
        save_options()
    end

    r.ImGui_Spacing(ctx)
    r.ImGui_Spacing(ctx)

    r.ImGui_Text(ctx, "Font:")
    r.ImGui_SameLine(ctx)
    r.ImGui_SetNextItemWidth(ctx, 200)
    if r.ImGui_BeginCombo(ctx, "##FontSelect", ui_settings.selected_font) then
        for _, font_name in ipairs(available_fonts) do
            local is_selected = (ui_settings.selected_font == font_name)
            if r.ImGui_Selectable(ctx, font_name, is_selected) then
                ui_settings.selected_font = font_name
                font_objects = {}
                update_fonts()
                save_options()
            end
            if is_selected then
                r.ImGui_SetItemDefaultFocus(ctx)
            end
        end
        r.ImGui_EndCombo(ctx)
    end

    r.ImGui_Spacing(ctx)
    r.ImGui_Spacing(ctx)
    local waveform_bg_changed, new_waveform_bg = r.ImGui_Checkbox(ctx, "Show Waveform Background", ui_settings.show_waveform_bg)
    if waveform_bg_changed then
        ui_settings.show_waveform_bg = new_waveform_bg
        save_options()
    end

    r.ImGui_Spacing(ctx)
    local cover_art_changed, new_cover_art = r.ImGui_Checkbox(ctx, "Show Cover Art", ui_settings.show_cover_art)
    if cover_art_changed then
        ui_settings.show_cover_art = new_cover_art
        if not new_cover_art then
            release_cover_image()
        end
        save_options()
    end
    if r.ImGui_IsItemHovered(ctx) then
        r.ImGui_SetTooltip(ctx, "Show embedded MP3/WAV/FLAC cover art for the selected file, with cover/folder image fallback.")
    end

    r.ImGui_Spacing(ctx)
    local folder_add_buttons_changed, new_folder_add_buttons = r.ImGui_Checkbox(ctx, "Show Folder (+) Buttons", ui_settings.show_folder_add_buttons)
    if folder_add_buttons_changed then
        ui_settings.show_folder_add_buttons = new_folder_add_buttons
        save_options()
    end
    if r.ImGui_IsItemHovered(ctx) then
        r.ImGui_SetTooltip(ctx, "Show or hide the (+) buttons in folder tree view that add folders to the left Folders list.")
    end

    r.ImGui_Spacing(ctx)
    local flatten_search_changed, new_flatten_search = r.ImGui_Checkbox(ctx, "Flatten Search Results", ui_settings.flatten_search_results)
    if flatten_search_changed then
        ui_settings.flatten_search_results = new_flatten_search
        save_options()
    end
    if r.ImGui_IsItemHovered(ctx) then
        r.ImGui_SetTooltip(ctx, "While in folder (tree) view, show search results as a flat list of all matches.\nWhen the search field is empty the tree view returns.")
    end

    r.ImGui_Spacing(ctx)
    local folder_match_changed, new_folder_match = r.ImGui_Checkbox(ctx, "Match Folder Pane Colour to Results", ui_settings.folder_pane_match_results)
    if folder_match_changed then
        ui_settings.folder_pane_match_results = new_folder_match
        save_options()
    end
    if r.ImGui_IsItemHovered(ctx) then
        r.ImGui_SetTooltip(ctx, "When enabled: unselected folder buttons use the same (less bright) grey as the results list.\nWhen disabled: folders use the brighter button colour.")
    end

    r.ImGui_Spacing(ctx)
    local folder_align_changed, new_folder_align = r.ImGui_Checkbox(ctx, "Left-Align Folder Names", ui_settings.folder_pane_left_align)
    if folder_align_changed then
        ui_settings.folder_pane_left_align = new_folder_align
        save_options()
    end
    if r.ImGui_IsItemHovered(ctx) then
        r.ImGui_SetTooltip(ctx, "Align the folder names in the Folders pane to the left, like the Collections tree.\nWhen disabled they stay centred on the button.")
    end

    r.ImGui_Spacing(ctx)
    local scrollbar_changed, new_scrollbar = r.ImGui_Checkbox(ctx, "Hide Scrollbars", ui_settings.hide_scrollbar)
    if scrollbar_changed then
        ui_settings.hide_scrollbar = new_scrollbar
        save_options()
    end

    r.ImGui_Spacing(ctx)
    local passkeys_changed, new_passkeys = r.ImGui_Checkbox(ctx, "Pass Keyboard Shortcuts to REAPER", ui_settings.pass_keys_to_reaper)
    if passkeys_changed then
        ui_settings.pass_keys_to_reaper = new_passkeys
        save_options()
    end
    if r.ImGui_IsItemHovered(ctx) then
        r.ImGui_SetTooltip(ctx, "Send keys that are not used by a text field to REAPER,\nso global shortcuts (e.g. closing this script) keep working while the browser has focus.\nKeys with a REAPER shortcut (Space, arrows, ...) then no longer control the browser.")
    end

    r.ImGui_Spacing(ctx)
    local grid_changed, new_grid = r.ImGui_Checkbox(ctx, "Folder Pane as Image Grid", ui_settings.folder_grid)
    if grid_changed then
        ui_settings.folder_grid = new_grid
        save_options()
    end
    if r.ImGui_IsItemHovered(ctx) then
        r.ImGui_SetTooltip(ctx, "Show the folder locations as picture tiles instead of buttons.\nRight-click a folder to set its image; a file called cover.png or\ncover.jpg inside the folder is picked up automatically.")
    end
    if ui_settings.folder_grid then
        r.ImGui_SetNextItemWidth(ctx, 160)
        local size_changed, new_size = r.ImGui_SliderInt(ctx, "Tile size", ui_settings.folder_tile_size or 96, 48, 200)
        if size_changed then
            ui_settings.folder_tile_size = new_size
            save_options()
        end
    end

    r.ImGui_Spacing(ctx)
    local osc_changed, new_osc = r.ImGui_Checkbox(ctx, "Show Oscilloscope", ui.show_oscilloscope and true or false)
    if osc_changed then
        ui.show_oscilloscope = new_osc
        save_options()
    end
    if r.ImGui_IsItemHovered(ctx) then
        r.ImGui_SetTooltip(ctx, "Show the oscilloscope above the transport.\nThe small toggle at the right of the transport does the same.")
    end

    r.ImGui_Spacing(ctx)
    local wave_panel_changed, new_wave_panel = r.ImGui_Checkbox(ctx, "Show Waveform", ui_settings.show_waveform_panel)
    if wave_panel_changed then
        ui_settings.show_waveform_panel = new_wave_panel
        save_options()
    end
    if r.ImGui_IsItemHovered(ctx) then
        r.ImGui_SetTooltip(ctx, "Show the waveform under the file list.\nSwitched off, the file list takes its space.")
    end

    r.ImGui_Spacing(ctx)
    local tagstrip_changed, new_tagstrip = r.ImGui_Checkbox(ctx, "Show Collections above the File List", ui_settings.show_tag_strip)
    if tagstrip_changed then
        ui_settings.show_tag_strip = new_tagstrip
        if not new_tagstrip then tkmb_tags.clear_filter() end
        save_options()
    end
    if r.ImGui_IsItemHovered(ctx) then
        r.ImGui_SetTooltip(ctx, "Your collections as a row above the file list.\nClick one to show only the files in it, right-click to add or remove the selected files.")
    end

    r.ImGui_Spacing(ctx)
    local dbl_changed, new_dbl = r.ImGui_Checkbox(ctx, "Double-Click Inserts File", ui_settings.double_click_insert)
    if dbl_changed then
        ui_settings.double_click_insert = new_dbl
        save_options()
    end
    if r.ImGui_IsItemHovered(ctx) then
        r.ImGui_SetTooltip(ctx, "Double-click a file to insert it at the edit cursor on the selected track.\nAlt+Click always does the same.")
    end

    r.ImGui_Spacing(ctx)
    local progress_changed, new_progress = r.ImGui_Checkbox(ctx, "Show Progress Bar", ui_settings.show_progress_bar)
    if progress_changed then
        ui_settings.show_progress_bar = new_progress
        save_options()
    end
    if r.ImGui_IsItemHovered(ctx) then
        r.ImGui_SetTooltip(ctx, "Show the playback progress bar and time readout at the bottom of the transport.")
    end

    r.ImGui_Spacing(ctx)
    local strip_changed, new_strip = r.ImGui_Checkbox(ctx, "Single Pane Layout (dockable strip)", ui_settings.strip_layout)
    if strip_changed then
        ui_settings.strip_layout = new_strip
        save_options()
    end
    if r.ImGui_IsItemHovered(ctx) then
        r.ImGui_SetTooltip(ctx, "Stack everything in one column instead of two panes:\nfolders, file list, waveform, oscilloscope, transport.\nMeant for docking the browser as a narrow strip.")
    end

    r.ImGui_Spacing(ctx)
    local compact_changed, new_compact = r.ImGui_Checkbox(ctx, "Compact View (side-dock)", ui_settings.compact_view)
    if compact_changed then
        ui_settings.compact_view = new_compact
        save_options()
    end
    if r.ImGui_IsItemHovered(ctx) then
        r.ImGui_SetTooltip(ctx, "Replace the file table with a compact one-card-per-item layout.\nFilename bold, tags below (mp3 - 232.3kb - 11.23s - 44.1k).\nUses the same visible columns as tag selection.")
    end

    r.ImGui_Spacing(ctx)
    local numaplayer_changed, new_numaplayer = r.ImGui_Checkbox(ctx, "Use Numa Player for MIDI", ui_settings.use_numaplayer)
    if numaplayer_changed then
        ui_settings.use_numaplayer = new_numaplayer
        save_options()
    end
    if r.ImGui_IsItemHovered(ctx) then
        r.ImGui_SetTooltip(ctx, "Use Numa Player instead of ReaSynth for MIDI playback.\nFalls back to ReaSynth if Numa Player is not installed.\nPreset selection opens automatically on first use.")
    end

    r.ImGui_Spacing(ctx)
    local selected_track_changed, new_selected_track = r.ImGui_Checkbox(ctx, "Use Selected Track for MIDI", ui_settings.use_selected_track_for_midi)
    if selected_track_changed then
        ui_settings.use_selected_track_for_midi = new_selected_track
        save_options()
    end
    if r.ImGui_IsItemHovered(ctx) then
        r.ImGui_SetTooltip(ctx, "Play MIDI files through the currently selected track instead of creating a preview track.\nIf no track is selected, a message will be shown in the MIDI info field.")
    end

    r.ImGui_Spacing(ctx)
    local selected_track_audio_changed, new_selected_track_audio = r.ImGui_Checkbox(ctx, "Use Selected Track for Audio", ui_settings.use_selected_track_for_audio)
    if selected_track_audio_changed then
        ui_settings.use_selected_track_for_audio = new_selected_track_audio
        save_options()
    end
    if r.ImGui_IsItemHovered(ctx) then
        r.ImGui_SetTooltip(ctx, "Route audio preview through the currently selected track,\nso track FX, volume, pan and sends are applied to the preview.\nIf no track is selected, the preview falls back to the hardware output.")
    end

    r.ImGui_Spacing(ctx)
    local skip_silence_changed, new_skip_silence = r.ImGui_Checkbox(ctx, "Skip First Silence", playback.skip_first_silence)
    if skip_silence_changed then
        playback.skip_first_silence = new_skip_silence
        save_options()
    end
    if r.ImGui_IsItemHovered(ctx) then
        r.ImGui_SetTooltip(ctx, "Skip leading silence for audio preview and normal timeline inserts when no waveform selection or manual start position is active.")
    end

    if playback.skip_first_silence then
        r.ImGui_Indent(ctx, 16)
        local silence_threshold_changed, new_silence_threshold = r.ImGui_SliderDouble(ctx, "Silence Threshold", playback.skip_first_silence_threshold_db, -80.0, -12.0, "%.0f dB")
        if silence_threshold_changed then
            playback.skip_first_silence_threshold_db = new_silence_threshold
            waveform.leading_silence_cache = {}
            save_options()
        end
        local max_scan_changed, new_max_scan = r.ImGui_SliderDouble(ctx, "Max Silence Scan", playback.skip_first_silence_max_scan_seconds, 1.0, 10.0, "%.1fs")
        if max_scan_changed then
            playback.skip_first_silence_max_scan_seconds = new_max_scan
            waveform.leading_silence_cache = {}
            save_options()
        end
        r.ImGui_Unindent(ctx, 16)
    end

    r.ImGui_Spacing(ctx)
    local auto_trim_changed, new_auto_trim = r.ImGui_Checkbox(ctx, "Auto Remove Silence", playback.auto_trim_silence == true)
    if auto_trim_changed then
        playback.auto_trim_silence = new_auto_trim
        if playback.auto_trim_silence then
            if playback.current_playing_file and playback.current_playing_file ~= "" then tkmb_apply_auto_trim_selection(playback.current_playing_file, true) end
        else
            tkmb_clear_auto_trim_selection()
        end
        save_options()
    end
    if r.ImGui_IsItemHovered(ctx) then
        r.ImGui_SetTooltip(ctx, "Automatically selects the non-silent part of audio files for preview and inserts. Manual waveform selections are preserved.")
    end
    if playback.auto_trim_silence then
        r.ImGui_Indent(ctx, 16)
        local auto_trim_threshold_changed, new_auto_trim_threshold = r.ImGui_SliderDouble(ctx, "Auto Trim Threshold", playback.auto_trim_silence_threshold_db, -96.0, -12.0, "%.0f dB")
        if auto_trim_threshold_changed then
            playback.auto_trim_silence_threshold_db = new_auto_trim_threshold
            waveform.silence_trim_cache = {}
            if playback.current_playing_file and playback.current_playing_file ~= "" then tkmb_apply_auto_trim_selection(playback.current_playing_file, true) end
            save_options()
        end
        local auto_trim_padding_changed, new_auto_trim_padding = r.ImGui_SliderDouble(ctx, "Auto Trim Padding", playback.auto_trim_silence_padding_ms, 0.0, 250.0, "%.0f ms")
        if auto_trim_padding_changed then
            playback.auto_trim_silence_padding_ms = new_auto_trim_padding
            waveform.silence_trim_cache = {}
            if playback.current_playing_file and playback.current_playing_file ~= "" then tkmb_apply_auto_trim_selection(playback.current_playing_file, true) end
            save_options()
        end
        r.ImGui_Unindent(ctx, 16)
    end

    r.ImGui_Spacing(ctx)
    local lufs_target_changed, new_lufs_target = r.ImGui_SliderDouble(ctx, "Normalize Target LUFS", playback.lufs_normalize_target, -30.0, -6.0, "%.1f LUFS")
    if lufs_target_changed then
        playback.lufs_normalize_target = new_lufs_target
        save_options()
    end
    if r.ImGui_IsItemHovered(ctx) then
        r.ImGui_SetTooltip(ctx, "Used by the right-click normalized insert action when a saved LUFS analysis exists for the sample.")
    end

    r.ImGui_Spacing(ctx)
    local stop_on_insert_changed, new_stop_on_insert = r.ImGui_Checkbox(ctx, "Stop Preview On Insert/Load", playback.stop_on_insert)
    if stop_on_insert_changed then
        playback.stop_on_insert = new_stop_on_insert
        save_options()
    end
    if r.ImGui_IsItemHovered(ctx) then
        r.ImGui_SetTooltip(ctx, "Stop the preview automatically after dragging/inserting to arrange or loading into RS5K/Cartridge.")
    end

    r.ImGui_Spacing(ctx)
    local pitch_detection_changed, new_pitch_detection = r.ImGui_Checkbox(ctx, "Show Pitch Detection", ui.pitch_detection_enabled)
    if pitch_detection_changed then
        ui.pitch_detection_enabled = new_pitch_detection
        save_options()
    end
    if r.ImGui_IsItemHovered(ctx) then
        r.ImGui_SetTooltip(ctx, "Show real-time pitch detection during audio playback in the waveform view.\nDisplays the detected musical note and frequency.")
    end

    if ui.pitch_detection_enabled then
        r.ImGui_Indent(ctx, 16)
        r.ImGui_Text(ctx, "Preset:")
        r.ImGui_SameLine(ctx)
        if r.ImGui_SmallButton(ctx, "Fast##pitch_preset_fast") then
            ui_settings.pitch_stability_time_sec = 0.25
            ui_settings.pitch_update_interval_sec = 0.1
            ui_settings.pitch_consistency_tolerance = 0.20
            ui_settings.pitch_history_size = 3
            save_options()
        end
        r.ImGui_SameLine(ctx)
        if r.ImGui_SmallButton(ctx, "Balanced##pitch_preset_bal") then
            ui_settings.pitch_stability_time_sec = 0.6
            ui_settings.pitch_update_interval_sec = 0.2
            ui_settings.pitch_consistency_tolerance = 0.15
            ui_settings.pitch_history_size = 5
            save_options()
        end
        r.ImGui_SameLine(ctx)
        if r.ImGui_SmallButton(ctx, "Smooth##pitch_preset_smooth") then
            ui_settings.pitch_stability_time_sec = 1.0
            ui_settings.pitch_update_interval_sec = 0.25
            ui_settings.pitch_consistency_tolerance = 0.10
            ui_settings.pitch_history_size = 7
            save_options()
        end
        r.ImGui_Spacing(ctx)
        local stab_ms = math.floor((ui_settings.pitch_stability_time_sec or 0.6) * 1000 + 0.5)
        local stab_changed, new_stab = r.ImGui_SliderInt(ctx, "Pitch Stability (ms)##pitch_stab", stab_ms, 100, 1500)
        if stab_changed then
            ui_settings.pitch_stability_time_sec = new_stab / 1000
            save_options()
        end
        if r.ImGui_IsItemHovered(ctx) then
            r.ImGui_SetTooltip(ctx, "How long a pitch must remain consistent before being shown.\nHigher = more stable but slower; lower = more responsive.")
        end

        local upd_ms = math.floor((ui_settings.pitch_update_interval_sec or 0.2) * 1000 + 0.5)
        local upd_changed, new_upd = r.ImGui_SliderInt(ctx, "Pitch Update (ms)##pitch_upd", upd_ms, 50, 500)
        if upd_changed then
            ui_settings.pitch_update_interval_sec = new_upd / 1000
            save_options()
        end
        if r.ImGui_IsItemHovered(ctx) then
            r.ImGui_SetTooltip(ctx, "How often pitch is re-analyzed.\nLower = more CPU; higher = slower reaction.")
        end

        local tol_pct = math.floor((ui_settings.pitch_consistency_tolerance or 0.15) * 100 + 0.5)
        local tol_changed, new_tol = r.ImGui_SliderInt(ctx, "Pitch Sensitivity (%)##pitch_tol", tol_pct, 5, 30)
        if tol_changed then
            ui_settings.pitch_consistency_tolerance = new_tol / 100
            save_options()
        end
        if r.ImGui_IsItemHovered(ctx) then
            r.ImGui_SetTooltip(ctx, "Allowed deviation between consecutive measurements before pitch is considered jumping.\nLower = stricter (more stable on clean tones); higher = tolerates vibrato/noise.")
        end
        r.ImGui_Unindent(ctx, 16)
    end

    r.ImGui_Spacing(ctx)
    local nojump_changed, nojump_new = r.ImGui_Checkbox(ctx, "Saved Searches: don't jump to folder", ui_settings.saved_search_no_jump)
    if nojump_changed then
        ui_settings.saved_search_no_jump = nojump_new
        save_options()
    end
    if r.ImGui_IsItemHovered(ctx) then
        r.ImGui_SetTooltip(ctx, "When enabled, applying a saved search only loads its content\n(files, filters, search term) without switching the active view\nor changing the selected folder/location in the side panel.")
    end

    r.ImGui_Spacing(ctx)
    r.ImGui_Spacing(ctx)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), header_color)
    r.ImGui_SeparatorText(ctx, "File Type Filters")
    r.ImGui_PopStyleColor(ctx, 1)
    r.ImGui_Spacing(ctx)

    local f_audio_changed, f_audio_new = r.ImGui_Checkbox(ctx, "Audio##ftype", ui_settings.filter_audio)
    if f_audio_changed then
        ui_settings.filter_audio = f_audio_new
        apply_filter_change()
    end
    if r.ImGui_IsItemHovered(ctx) then
        r.ImGui_SetTooltip(ctx, "Show audio files: wav, mp3, aif, aiff, flac, ogg, wma, m4a, aac")
    end
    r.ImGui_SameLine(ctx)
    local f_midi_changed, f_midi_new = r.ImGui_Checkbox(ctx, "MIDI##ftype", ui_settings.filter_midi)
    if f_midi_changed then
        ui_settings.filter_midi = f_midi_new
        apply_filter_change()
    end
    if r.ImGui_IsItemHovered(ctx) then
        r.ImGui_SetTooltip(ctx, "Show MIDI files: mid, midi")
    end
    r.ImGui_SameLine(ctx)
    local f_video_changed, f_video_new = r.ImGui_Checkbox(ctx, "Video##ftype", ui_settings.filter_video)
    if f_video_changed then
        ui_settings.filter_video = f_video_new
        apply_filter_change()
    end
    if r.ImGui_IsItemHovered(ctx) then
        r.ImGui_SetTooltip(ctx, "Show video files: mp4, mov, avi, wmv, mkv")
    end
    r.ImGui_SameLine(ctx)
    local f_image_changed, f_image_new = r.ImGui_Checkbox(ctx, "Images##ftype", ui_settings.filter_image)
    if f_image_changed then
        ui_settings.filter_image = f_image_new
        apply_filter_change()
    end
    if r.ImGui_IsItemHovered(ctx) then
        r.ImGui_SetTooltip(ctx, "Show image files: jpg, jpeg, png, gif, bmp")
    end

    r.ImGui_Spacing(ctx)
    r.ImGui_Spacing(ctx)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), header_color)
    r.ImGui_SeparatorText(ctx, "Table Columns Visibility")
    r.ImGui_PopStyleColor(ctx, 1)
    r.ImGui_Spacing(ctx)

    r.ImGui_Text(ctx, "Essential:")

    local ch1, val1 = r.ImGui_Checkbox(ctx, "Name##col", ui_settings.visible_columns.name)
    if ch1 then ui_settings.visible_columns.name = val1; save_options() end
    r.ImGui_SameLine(ctx, 200)

    ch1, val1 = r.ImGui_Checkbox(ctx, "Category##col", ui_settings.visible_columns.category)
    if ch1 then ui_settings.visible_columns.category = val1; category_cache = tkmb_catfix.fresh(); cached_cat_counts = {}; cached_cat_counts_loc = ""; cached_cat_filter = {}; cached_cat_filter_key = ""; save_options() end
    r.ImGui_SameLine(ctx, 320)

    ch1, val1 = r.ImGui_Checkbox(ctx, "Type##col", ui_settings.visible_columns.type)
    if ch1 then ui_settings.visible_columns.type = val1; save_options() end
    r.ImGui_SameLine(ctx, 440)

    ch1, val1 = r.ImGui_Checkbox(ctx, "Size##col", ui_settings.visible_columns.size)
    if ch1 then ui_settings.visible_columns.size = val1; save_options() end

    ch1, val1 = r.ImGui_Checkbox(ctx, "Duration##col", ui_settings.visible_columns.duration)
    if ch1 then ui_settings.visible_columns.duration = val1; save_options() end
    r.ImGui_SameLine(ctx, 200)

    ch1, val1 = r.ImGui_Checkbox(ctx, "Wave##col", ui_settings.visible_columns.wave or false)
    if ch1 then ui_settings.visible_columns.wave = val1; save_options() end
    if r.ImGui_IsItemHovered(ctx) then
        r.ImGui_SetTooltip(ctx, "Waveform per file. Peaks are cached on disk, so only the first look at a file costs anything.")
    end

    ch1, val1 = r.ImGui_Checkbox(ctx, "Sample Rate##col", ui_settings.visible_columns.sample_rate)
    if ch1 then ui_settings.visible_columns.sample_rate = val1; save_options() end
    r.ImGui_SameLine(ctx, 200)

    ch1, val1 = r.ImGui_Checkbox(ctx, "Channels##col", ui_settings.visible_columns.channels)
    if ch1 then ui_settings.visible_columns.channels = val1; save_options() end
    r.ImGui_SameLine(ctx, 320)

    ch1, val1 = r.ImGui_Checkbox(ctx, "BPM##col", ui_settings.visible_columns.bpm)
    if ch1 then ui_settings.visible_columns.bpm = val1; save_options() end
    r.ImGui_SameLine(ctx, 440)

    ch1, val1 = r.ImGui_Checkbox(ctx, "Key##col", ui_settings.visible_columns.key)
    if ch1 then ui_settings.visible_columns.key = val1; save_options() end
    r.ImGui_SameLine(ctx, 560)

    ch1, val1 = r.ImGui_Checkbox(ctx, "LUFS##col", ui_settings.visible_columns.lufs or false)
    if ch1 then ui_settings.visible_columns.lufs = val1; save_options() end

    r.ImGui_Spacing(ctx)
    r.ImGui_Separator(ctx)
    r.ImGui_Spacing(ctx)

    r.ImGui_Text(ctx, "Music Metadata:")

    ch1, val1 = r.ImGui_Checkbox(ctx, "Artist##col", ui_settings.visible_columns.artist)
    if ch1 then ui_settings.visible_columns.artist = val1; save_options() end
    r.ImGui_SameLine(ctx, 200)

    ch1, val1 = r.ImGui_Checkbox(ctx, "Album##col", ui_settings.visible_columns.album)
    if ch1 then ui_settings.visible_columns.album = val1; save_options() end
    r.ImGui_SameLine(ctx, 320)

    ch1, val1 = r.ImGui_Checkbox(ctx, "Title##col", ui_settings.visible_columns.title)
    if ch1 then ui_settings.visible_columns.title = val1; save_options() end
    r.ImGui_SameLine(ctx, 440)

    ch1, val1 = r.ImGui_Checkbox(ctx, "Track##col", ui_settings.visible_columns.track)
    if ch1 then ui_settings.visible_columns.track = val1; save_options() end

    ch1, val1 = r.ImGui_Checkbox(ctx, "Year##col", ui_settings.visible_columns.year)
    if ch1 then ui_settings.visible_columns.year = val1; save_options() end
    r.ImGui_SameLine(ctx, 200)

    ch1, val1 = r.ImGui_Checkbox(ctx, "Genre##col", ui_settings.visible_columns.genre)
    if ch1 then ui_settings.visible_columns.genre = val1; save_options() end
    r.ImGui_SameLine(ctx, 320)

    ch1, val1 = r.ImGui_Checkbox(ctx, "Comment##col", ui_settings.visible_columns.comment)
    if ch1 then ui_settings.visible_columns.comment = val1; save_options() end
    r.ImGui_SameLine(ctx, 440)

    ch1, val1 = r.ImGui_Checkbox(ctx, "Composer##col", ui_settings.visible_columns.composer)
    if ch1 then ui_settings.visible_columns.composer = val1; save_options() end

    ch1, val1 = r.ImGui_Checkbox(ctx, "Publisher##col", ui_settings.visible_columns.publisher)
    if ch1 then ui_settings.visible_columns.publisher = val1; save_options() end
    r.ImGui_SameLine(ctx, 200)

    ch1, val1 = r.ImGui_Checkbox(ctx, "Time Signature##col", ui_settings.visible_columns.timesignature)
    if ch1 then ui_settings.visible_columns.timesignature = val1; save_options() end

    r.ImGui_Spacing(ctx)
    r.ImGui_Separator(ctx)
    r.ImGui_Spacing(ctx)

    r.ImGui_Text(ctx, "Technical Metadata:")

    ch1, val1 = r.ImGui_Checkbox(ctx, "Bitrate##col", ui_settings.visible_columns.bitrate)
    if ch1 then ui_settings.visible_columns.bitrate = val1; save_options() end
    r.ImGui_SameLine(ctx, 200)

    ch1, val1 = r.ImGui_Checkbox(ctx, "Bit Depth##col", ui_settings.visible_columns.bitspersample)
    if ch1 then ui_settings.visible_columns.bitspersample = val1; save_options() end
    r.ImGui_SameLine(ctx, 320)

    ch1, val1 = r.ImGui_Checkbox(ctx, "Encoder##col", ui_settings.visible_columns.encoder)
    if ch1 then ui_settings.visible_columns.encoder = val1; save_options() end
    r.ImGui_SameLine(ctx, 440)

    ch1, val1 = r.ImGui_Checkbox(ctx, "Copyright##col", ui_settings.visible_columns.copyright)
    if ch1 then ui_settings.visible_columns.copyright = val1; save_options() end

    r.ImGui_Spacing(ctx)
    r.ImGui_Separator(ctx)
    r.ImGui_Spacing(ctx)

    r.ImGui_Text(ctx, "BWF Metadata:")

    ch1, val1 = r.ImGui_Checkbox(ctx, "Description##col", ui_settings.visible_columns.desc)
    if ch1 then ui_settings.visible_columns.desc = val1; save_options() end
    r.ImGui_SameLine(ctx, 200)

    ch1, val1 = r.ImGui_Checkbox(ctx, "Originator##col", ui_settings.visible_columns.originator)
    if ch1 then ui_settings.visible_columns.originator = val1; save_options() end
    r.ImGui_SameLine(ctx, 320)

    ch1, val1 = r.ImGui_Checkbox(ctx, "Orig Ref##col", ui_settings.visible_columns.originatorref)
    if ch1 then ui_settings.visible_columns.originatorref = val1; save_options() end
    r.ImGui_SameLine(ctx, 440)

    ch1, val1 = r.ImGui_Checkbox(ctx, "Date##col", ui_settings.visible_columns.date)
    if ch1 then ui_settings.visible_columns.date = val1; save_options() end

    ch1, val1 = r.ImGui_Checkbox(ctx, "Time##col", ui_settings.visible_columns.time)
    if ch1 then ui_settings.visible_columns.time = val1; save_options() end
    r.ImGui_SameLine(ctx, 200)

    ch1, val1 = r.ImGui_Checkbox(ctx, "UMID##col", ui_settings.visible_columns.umid)
    if ch1 then ui_settings.visible_columns.umid = val1; save_options() end

    r.ImGui_Spacing(ctx)
    r.ImGui_Spacing(ctx)
    r.ImGui_Separator(ctx)
    r.ImGui_Spacing(ctx)

    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), 0xFF4444FF)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), 0xFF6666FF)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonActive(), 0xFF8888FF)
    if r.ImGui_Button(ctx, "Reset to Default Settings", -1, 0) then
        ui_settings.window_bg_brightness = 0.12
        ui_settings.window_opacity = 0.94
        ui_settings.text_brightness = 1.0
        ui_settings.grid_brightness = 1.0
        ui_settings.button_brightness = 0.25
        ui_settings.button_text_brightness = 1.0
        ui_settings.waveform_hue = 0.55
        ui_settings.waveform_thickness = 1.0
        ui_settings.waveform_resolution_multiplier = 2.0
        ui_settings.accent_hue = 0.55
        ui_settings.selection_hue = 0.16
        ui_settings.selection_saturation = 1.0
        ui_settings.show_waveform_bg = true
        ui_settings.hide_scrollbar = false
        ui_settings.button_height = 25
        ui_settings.selected_font = "Arial"
        font_objects = {}  
        update_fonts()  
        save_options()
    end
    r.ImGui_PopStyleColor(ctx, 3)

    r.ImGui_PopStyleColor(ctx, 9)
    r.ImGui_PopStyleVar(ctx, 2)
end

function tkmb_ui.draw_shortcuts_page()
    -- Keyboard Shortcuts Panel
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), hsv_to_color(ui_settings.accent_hue))
    r.ImGui_Text(ctx, "KEYBOARD SHORTCUTS")
    r.ImGui_PopStyleColor(ctx, 1)
    r.ImGui_Spacing(ctx)
    r.ImGui_Spacing(ctx)

    -- Playback Controls
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), hsv_to_color(ui_settings.accent_hue, 1.0, 0.8))
    r.ImGui_Text(ctx, "PLAYBACK")
    r.ImGui_PopStyleColor(ctx, 1)
    r.ImGui_Spacing(ctx)
    r.ImGui_BulletText(ctx, "Spacebar           Play / Stop Preview")
    r.ImGui_BulletText(ctx, "Enter/Return       Play / Pause Preview (resumes from pause position)")
    r.ImGui_BulletText(ctx, "Click Waveform     Seek to Position")
    r.ImGui_BulletText(ctx, "Drag Waveform      Create Time Selection")
    r.ImGui_BulletText(ctx, "Drag Selection     Drag the selected section onto a track (only that part is inserted)")
    r.ImGui_BulletText(ctx, "norm Button        Normalize preview (right-click: Peak / LUFS, targets)")
    r.ImGui_BulletText(ctx, "- Button           Hide / show the oscilloscope (end of the transport row)")
    r.ImGui_Spacing(ctx)
    r.ImGui_Spacing(ctx)

    -- Selection & insert
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), hsv_to_color(ui_settings.accent_hue, 1.0, 0.8))
    r.ImGui_Text(ctx, "SELECTION & INSERT")
    r.ImGui_PopStyleColor(ctx, 1)
    r.ImGui_Spacing(ctx)
    r.ImGui_BulletText(ctx, "Click              Select File")
    r.ImGui_BulletText(ctx, "Shift+Click        Select Range")
    r.ImGui_BulletText(ctx, "Ctrl+Click         Add / Remove File from Selection")
    r.ImGui_BulletText(ctx, "Ctrl+Shift+Click   Add Range to Selection")
    r.ImGui_BulletText(ctx, "Ctrl+A             Select All Files in View")
    r.ImGui_BulletText(ctx, "Double-Click       Insert File at Edit Cursor (can be switched off in Settings)")
    r.ImGui_BulletText(ctx, "Alt+Click          Insert File at Edit Cursor; on a selected file: the whole")
    r.ImGui_Text(ctx, "                   selection, end to end")
    r.ImGui_BulletText(ctx, "Right-Click        Insert in sequence / on separate tracks, Set Category,")
    r.ImGui_Text(ctx, "                   LUFS, collections - for the whole selection")
    r.ImGui_Spacing(ctx)
    r.ImGui_Spacing(ctx)

    -- Tags
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), hsv_to_color(ui_settings.accent_hue, 1.0, 0.8))
    r.ImGui_Text(ctx, "COLLECTIONS ROW (ABOVE THE FILE LIST)")
    r.ImGui_PopStyleColor(ctx, 1)
    r.ImGui_Spacing(ctx)
    r.ImGui_BulletText(ctx, "Click              Show only files in this collection (click again: all), also in Tree View")
    r.ImGui_BulletText(ctx, "Ctrl+Click         Combine collections (files must be in all of them)")
    r.ImGui_BulletText(ctx, "Right-Click        Add / remove the selected files")
    r.ImGui_BulletText(ctx, "+ Button           New collection, with the selected files in it")
    r.ImGui_BulletText(ctx, "Arrow              Fold the row away")
    r.ImGui_BulletText(ctx, "Dots in Tree View  The collections a file is in, one per group (hover: names)")
    r.ImGui_Spacing(ctx)
    r.ImGui_Spacing(ctx)

    -- Drag & Drop
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), hsv_to_color(ui_settings.accent_hue, 1.0, 0.8))
    r.ImGui_Text(ctx, "DRAG & DROP TO ARRANGE")
    r.ImGui_PopStyleColor(ctx, 1)
    r.ImGui_Spacing(ctx)
    r.ImGui_BulletText(ctx, "Drag to Track      Insert file at drop position")
    r.ImGui_BulletText(ctx, "Drag Selection     From the waveform: insert just the selected section")
    r.ImGui_BulletText(ctx, "Drag to Lane       Drop onto a fixed lane to insert there")
    r.ImGui_BulletText(ctx, "Shift+Drag         Drop into a new fixed lane (auto-enables fixed lanes)")
    r.ImGui_Spacing(ctx)
    r.ImGui_Spacing(ctx)

    -- Zoom & Navigation
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), hsv_to_color(ui_settings.accent_hue, 1.0, 0.8))
    r.ImGui_Text(ctx, "ZOOM & NAVIGATION")
    r.ImGui_PopStyleColor(ctx, 1)
    r.ImGui_Spacing(ctx)
    r.ImGui_BulletText(ctx, "Ctrl+Wheel         Horizontal Zoom (1x-8x)")
    r.ImGui_BulletText(ctx, "Ctrl+Alt+Wheel     Vertical Zoom (0.5x-10x)")
    r.ImGui_BulletText(ctx, "Wheel              Horizontal Scroll (when zoomed)")
    r.ImGui_BulletText(ctx, "RESET Button       Reset All Zoom (visible when zoomed)")
    r.ImGui_Spacing(ctx)
    r.ImGui_Spacing(ctx)

    -- Navigation
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), hsv_to_color(ui_settings.accent_hue, 1.0, 0.8))
    r.ImGui_Text(ctx, "NAVIGATION")
    r.ImGui_PopStyleColor(ctx, 1)
    r.ImGui_Spacing(ctx)
    r.ImGui_BulletText(ctx, "Up/Down Arrow      Navigate File List")
    r.ImGui_BulletText(ctx, "Page Up/Down       Jump Multiple Files")
    r.ImGui_BulletText(ctx, "Home/End           First/Last File")
    r.ImGui_BulletText(ctx, "Right-Click        Context Menu")
    r.ImGui_BulletText(ctx, "Enter              Open/Close Folder (Tree View)")
    r.ImGui_BulletText(ctx, "Left Arrow         Close Folder / Go To Parent (Tree View)")
    r.ImGui_BulletText(ctx, "Right Arrow        Open Folder / Go Into It (Tree View)")
    r.ImGui_BulletText(ctx, "Shift+Left Arrow   Collapse All Folders (Tree / Grouped View, or the button)")
    r.ImGui_Spacing(ctx)
    r.ImGui_Spacing(ctx)

    -- View Options
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), hsv_to_color(ui_settings.accent_hue, 1.0, 0.8))
    r.ImGui_Text(ctx, "VIEW OPTIONS")
    r.ImGui_PopStyleColor(ctx, 1)
    r.ImGui_Spacing(ctx)
    r.ImGui_BulletText(ctx, "SPECTRAL Button    Toggle FFT Frequency Analysis")
    r.ImGui_BulletText(ctx, "GRID Button        Toggle Time Grid Overlay")
    r.ImGui_BulletText(ctx, "SOLO Button        Solo Selected File (others hidden)")
    r.ImGui_Spacing(ctx)
    r.ImGui_Spacing(ctx)

    -- Waveform Features
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), hsv_to_color(ui_settings.accent_hue, 1.0, 0.8))
    r.ImGui_Text(ctx, "WAVEFORM FEATURES")
    r.ImGui_PopStyleColor(ctx, 1)
    r.ImGui_Spacing(ctx)
    r.ImGui_BulletText(ctx, "Spectral Colors:   Red=Bass, Orange=Low-Mid, Green=Mid,")
    r.ImGui_Text(ctx, "                   Blue=High-Mid, Purple=High")
    r.ImGui_BulletText(ctx, "Zoom Indicators:   H: Xx (horizontal), V: X.Xx (vertical)")
    r.ImGui_BulletText(ctx, "Resolution:        Adjust in Settings (1x-8x detail)")
    r.ImGui_Spacing(ctx)
    r.ImGui_Spacing(ctx)

    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), hsv_to_color(ui_settings.accent_hue, 1.0, 0.8))
    r.ImGui_Text(ctx, "SLICE / INSERT")
    r.ImGui_PopStyleColor(ctx, 1)
    r.ImGui_Spacing(ctx)
    r.ImGui_BulletText(ctx, "SLICE Button       Detect transients (uses Sens slider)")
    r.ImGui_BulletText(ctx, "CLEAR Button       Remove all slice markers")
    r.ImGui_BulletText(ctx, "Sens Slider        Slice detection sensitivity (0.0-1.0)")
    r.ImGui_BulletText(ctx, "REV Button         Visual reverse + reverse inserted slices")
    r.ImGui_BulletText(ctx, "INS Button         Insert sliced sample on track at cursor")
    r.ImGui_BulletText(ctx, "FD Button          Disable auto-fades on inserted slices")
    r.ImGui_BulletText(ctx, "RND Button         Click: generate random slice order (numbers shown). Right-click: clear. INS plays in this order")
    r.ImGui_BulletText(ctx, "Alt+Click marker   Start drag (move slice marker)")
    r.ImGui_BulletText(ctx, "Alt+DoubleClick    On marker: remove / on waveform: add marker")
    r.ImGui_BulletText(ctx, "Alt+RightClick     Select slice segment (INS = only that slice)")
    r.ImGui_Spacing(ctx)
    r.ImGui_Spacing(ctx)

    -- Settings & Presets
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), hsv_to_color(ui_settings.accent_hue, 1.0, 0.8))
    r.ImGui_Text(ctx, "SETTINGS & PRESETS")
    r.ImGui_PopStyleColor(ctx, 1)
    r.ImGui_Spacing(ctx)
    r.ImGui_BulletText(ctx, "Menu > Settings    Opens this window on the Settings tab")
    r.ImGui_BulletText(ctx, "Escape             Closes this window (in the browser: closes the browser)")
    r.ImGui_BulletText(ctx, "Save Preset        Store Current Settings to JSON")
    r.ImGui_BulletText(ctx, "Load Preset        Restore Saved Settings")
    r.ImGui_BulletText(ctx, "Delete Preset      Remove Saved Preset")

end

function tkmb_ui.draw_main_content()
    if ui.current_view_mode == "folders" or ui.current_view_mode == "collections" or ui.current_view_mode == "auto" or ui.current_view_mode == "searches" then
        draw_file_list()
    end
end

-- max_height: the strip passes in what it can spare, so a waveform taller than the
-- window can hold is drawn smaller without overwriting the height the user asked for.
-- Classic passes nothing and keeps the plain 40..300 range.
function tkmb_ui.draw_waveform(divider_h, max_height)
    local wave_cap = math.min(300, max_height or 300)
    local wave_eff = math.max(40, math.min(ui.waveform_preview_height, wave_cap))
    local divider_w = r.ImGui_GetContentRegionAvail(ctx)
    local div_x, div_y = r.ImGui_GetCursorScreenPos(ctx)
    r.ImGui_InvisibleButton(ctx, "##waveform_divider", divider_w, divider_h)
    local div_draw = r.ImGui_GetWindowDrawList(ctx)
    local div_hovered = r.ImGui_IsItemHovered(ctx)
    local div_active = r.ImGui_IsItemActive(ctx)
    if div_hovered or div_active then
        r.ImGui_SetMouseCursor(ctx, r.ImGui_MouseCursor_ResizeNS())
    end
    local div_col = div_active and 0xFFFFFFAA or (div_hovered and 0xFFFFFF66 or 0xFFFFFF22)
    r.ImGui_DrawList_AddLine(div_draw, div_x + 4, div_y + 2, div_x + divider_w - 4, div_y + 2, div_col, 1)
    if div_active then
        ui.is_dragging_waveform_divider = true
        local _, dy = r.ImGui_GetMouseDelta(ctx)
        if dy ~= 0 then
            ui.waveform_preview_height = math.max(40, math.min(wave_cap, wave_eff - dy))
        end
    elseif ui.is_dragging_waveform_divider then
        ui.is_dragging_waveform_divider = false
        save_options()
    end

    local footer_width = r.ImGui_GetContentRegionAvail(ctx)
    local footer_height = math.max(40, math.min(ui.waveform_preview_height, wave_cap))
    local ruler_height = ui_settings.compact_view and 0 or 15
    local waveform_height = footer_height - ruler_height
    local draw_list = r.ImGui_GetWindowDrawList(ctx)
    local footer_x, footer_y = r.ImGui_GetCursorScreenPos(ctx)
    if ui_settings.show_waveform_bg then
        -- following TK Theme: the theme's glass, as its fields; a dark veil turned a light look grey
        r.ImGui_DrawList_AddRectFilled(draw_list, footer_x, footer_y, footer_x + footer_width, footer_y + footer_height, tkmb_tk.on and tkmb_tk.well or 0x00000055)
        r.ImGui_DrawList_AddRect(draw_list, footer_x, footer_y, footer_x + footer_width, footer_y + footer_height, 0xFFFFFF33, 0, 0, 1)
    end
    local ruler_y = footer_y
    local waveform_y = footer_y + ruler_height
    local ruler_bg_color = tkmb_tk.grey(ui_settings.window_bg_brightness * 0.8, 1.0)
    r.ImGui_DrawList_AddRectFilled(draw_list, footer_x, ruler_y, footer_x + footer_width, ruler_y + ruler_height, ruler_bg_color)
    local file_to_show = playback.current_playing_file ~= "" and playback.current_playing_file or (playback.last_displayed_file ~= "" and playback.last_displayed_file or (ui.selected_index > 0 and ui.visible_files[ui.selected_index] and ui.visible_files[ui.selected_index].path))
    if not ui_settings.compact_view and file_to_show and file_to_show ~= "" then
        local length = get_cached_file_length(file_to_show)
        if length > 0 then
                local visible_duration = length / waveform.zoom_level
                local max_scroll_time = math.max(0, length - visible_duration)
                local scroll_time_offset = waveform.scroll_offset * max_scroll_time
                local visible_start_time = scroll_time_offset
                local visible_end_time = scroll_time_offset + visible_duration

                local num_main_ticks = math.max(4, math.floor(footer_width / 80))
                local num_subticks_per_interval = 4

                local main_tick_positions = {}
                for i = 0, num_main_ticks do
                    local progress = i / num_main_ticks
                    local x = footer_x + (progress * footer_width)
                    main_tick_positions[i] = x
                end

                for i = 0, num_main_ticks - 1 do
                    local start_x = main_tick_positions[i]
                    local end_x = main_tick_positions[i+1]
                    local interval = end_x - start_x
                    for j = 1, num_subticks_per_interval do
                        local sub_x = start_x + (j * interval / (num_subticks_per_interval + 1))
                        local sub_tick_color = tkmb_tk.grey(ui_settings.grid_brightness, 0.13)
                        r.ImGui_DrawList_AddLine(draw_list, sub_x, ruler_y + ruler_height - 2, sub_x, ruler_y + ruler_height, sub_tick_color, 1)
                    end
                end

                for i = 0, num_main_ticks do
                    local x = main_tick_positions[i]
                    local progress = i / num_main_ticks
                    local playrate = playback.effective_playrate or 1.0
                    if playrate == 0 or playrate ~= playrate then 
                        playrate = 1.0
                    end
                    local time = (visible_start_time + progress * visible_duration) / playrate
                    if time ~= time or time == math.huge or time == -math.huge then  
                        time = 0
                    end
                    local tick_height = 6
                    local main_tick_color = tkmb_tk.grey(ui_settings.grid_brightness, 0.67)
                    r.ImGui_DrawList_AddLine(draw_list, x, ruler_y + ruler_height - tick_height, x, ruler_y + ruler_height, main_tick_color, 1.5)
                    local time_text
                    local mins = math.floor(time / 60)
                    local secs = math.floor(time % 60)
                    local ms = math.floor((time % 1) * 1000)
                    mins = (mins ~= mins or mins == math.huge or mins == -math.huge) and 0 or mins
                    secs = (secs ~= secs or secs == math.huge or secs == -math.huge) and 0 or secs
                    ms = (ms ~= ms or ms == math.huge or ms == -math.huge) and 0 or ms
                    time_text = string.format("%d:%02d:%03d", mins, secs, ms)
                    r.ImGui_PushFont(ctx, small_font, small_font_size)
                    local text_w, text_h = r.ImGui_CalcTextSize(ctx, time_text)
                    local text_x = x - text_w / 2
                    if i == 0 then
                        text_x = x + 2
                    elseif i == num_main_ticks then
                        text_x = x - text_w - 2
                    end
                    local ruler_text_color = tkmb_tk.grey(ui_settings.text_brightness, 0.8)
                    r.ImGui_DrawList_AddText(draw_list, text_x, ruler_y + 2, ruler_text_color, time_text)
                    r.ImGui_PopFont(ctx)
                end
            end
        end
    local center_y = waveform_y + waveform_height / 2
    r.ImGui_DrawList_AddLine(draw_list, footer_x, center_y, footer_x + footer_width, center_y, 0x444444FF, 1)
    local file_to_show = playback.current_playing_file ~= "" and playback.current_playing_file or (playback.last_displayed_file ~= "" and playback.last_displayed_file or (ui.selected_index > 0 and ui.visible_files[ui.selected_index] and ui.visible_files[ui.selected_index].path))
    if file_to_show and file_to_show ~= "" then
        local is_midi = file_to_show:lower():match("%.mid$") or file_to_show:lower():match("%.midi$")
        local ext = file_to_show:match("%.([^%.]+)$")
        local is_video_or_gif = false
        local is_image = false
        if ext then
            ext = ext:lower()
            local video_extensions = {
                mp4 = true, mov = true, avi = true, mkv = true, wmv = true,
                flv = true, webm = true, m4v = true, mpg = true, mpeg = true,
                gif = true
            }
            local image_extensions = {jpg = true, jpeg = true, png = true, bmp = true}
            is_video_or_gif = video_extensions[ext] or false
            is_image = image_extensions[ext] or false
        end

        local pixels = math.floor(footer_width * ui_settings.waveform_resolution_multiplier)
        local audio_length = nil
        local waveform_refresh_due = false
        if not is_midi and not is_video_or_gif and not is_image then
            audio_length = get_cached_file_length(file_to_show)
            if audio_length and audio_length > 8 then
                pixels = math.min(pixels, math.max(240, math.floor(footer_width)))
            end
            local refresh = waveform.peak_refresh_pending[file_to_show]
            if refresh and refresh.pixels == pixels and r.time_precise() >= refresh.time then
                waveform_refresh_due = true
            end
        end
        if is_midi then
            if waveform.midi_notes_file ~= file_to_show or #waveform.midi_notes == 0 then
                waveform.midi_notes, waveform.midi_length = load_midi_notes(file_to_show)
                waveform.midi_notes_file = file_to_show
            end

            if #waveform.midi_notes > 0 then
                local length = get_cached_file_length(file_to_show)
                if length > 0 then
                    local midi_color = hsv_to_color(ui_settings.accent_hue, 1.0, 1.0, 1.0)
                    for _, note in ipairs(waveform.midi_notes) do
                        local start_x = footer_x + (note.start / length) * footer_width
                        local end_x = footer_x + (note.end_time / length) * footer_width
                        local note_y = center_y - ((note.pitch - 60) / 24) * (waveform_height * 0.4)  
                        local note_height = 3  
                        r.ImGui_DrawList_AddRectFilled(draw_list, start_x, note_y - note_height/2, end_x, note_y + note_height/2, midi_color)
                    end
                end
            end
        elseif not is_video_or_gif and not is_image and (waveform.cache_file ~= file_to_show or #waveform.cache == 0 or waveform_refresh_due or (#waveform.cache ~= pixels and waveform_width_stable(pixels))) then
            waveform.cache = {}
            waveform.cache_file = file_to_show
            local source = r.PCM_Source_CreateFromFile(file_to_show)
            if source then
                local length = r.GetMediaSourceLength(source)
                if length and length > 0 and pixels > 0 then
                    local peakrate = pixels / length
                    local channels = r.GetMediaSourceNumChannels(source) or 1
                    if channels < 1 then channels = 1 end
                    local ok, buffer, has_signal = read_source_peaks(source, peakrate, 0, channels, pixels, false)
                    if ok and has_signal then
                        for i = 1, pixels do
                            local peak = 0
                            for ch = 1, channels do
                                local index = ((i - 1) * channels) + ch
                                local max_val = math.abs(buffer[index] or 0)
                                local min_val = math.abs(buffer[(pixels * channels) + index] or 0)
                                peak = math.max(peak, max_val, min_val)
                            end
                            waveform.cache[i] = peak
                        end
                        local refresh = waveform.peak_refresh_pending[file_to_show]
                        if not refresh then
                            waveform.peak_refresh_pending[file_to_show] = { time = r.time_precise() + 0.75, count = 1, pixels = pixels }
                            local last_build = waveform.peak_build_pending[file_to_show] or 0
                            local now = r.time_precise()
                            if now - last_build > 0.75 then
                                waveform.peak_build_pending[file_to_show] = now
                                r.PCM_Source_BuildPeaks(source, 0)
                            end
                        elseif refresh.count < 4 then
                            refresh.count = refresh.count + 1
                            refresh.time = r.time_precise() + 0.75
                            refresh.pixels = pixels
                            local last_build = waveform.peak_build_pending[file_to_show] or 0
                            local now = r.time_precise()
                            if now - last_build > 0.75 then
                                waveform.peak_build_pending[file_to_show] = now
                                r.PCM_Source_BuildPeaks(source, 0)
                            end
                        else
                            waveform.peak_build_pending[file_to_show] = nil
                            waveform.peak_refresh_pending[file_to_show] = nil
                        end
                    else
                        local now = r.time_precise()
                        local last_build = waveform.peak_build_pending[file_to_show] or 0
                        if now - last_build > 0.75 then
                            waveform.peak_build_pending[file_to_show] = now
                            r.PCM_Source_BuildPeaks(source, 0)
                        end
                    end
                    buffer.clear()
                end
                r.PCM_Source_Destroy(source)
            end
        end
        if not is_midi and not is_image and #waveform.cache > 0 then
            local can_show_spectral = waveform.show_spectral_view
            if can_show_spectral then
                local spec_file_changed = waveform.spectral_cache_file ~= file_to_show
                local spec_cache_empty = #waveform.spectral_cache == 0
                local spectral_pixels = 160
                local spec_width_diff = #waveform.spectral_cache ~= spectral_pixels
                if (spec_file_changed or spec_cache_empty or (spec_width_diff and waveform_width_stable(pixels)))
                    and waveform.spectral_fail_file ~= file_to_show then
                    local job = waveform.spectral_job
                    if not job or job.file ~= file_to_show or job.slices ~= spectral_pixels then
                        if not tkmb_spectral_begin(file_to_show, spectral_pixels) then
                            waveform.spectral_fail_file = file_to_show
                            waveform.spectral_cache = {}
                            waveform.spectral_cache_file = file_to_show
                        end
                    end
                end
                if waveform.spectral_job then
                    tkmb_spectral_step(0.012)
                end

                if #waveform.spectral_cache > 0 then
                    local total_samples = #waveform.cache
                    local active_cache = tk_get_shuffle_cache() or waveform.cache
                    local src_map = waveform.shuffle_src_map
                    local visible_samples = math.floor(total_samples / waveform.zoom_level)
                    local max_scroll = math.max(0, total_samples - visible_samples)
                    local scroll_sample_offset = math.floor(waveform.scroll_offset * max_scroll)

                    for i = 1, visible_samples do
                        local cache_index = scroll_sample_offset + i
                        if waveform.slice_reverse then
                            cache_index = scroll_sample_offset + (visible_samples - i + 1)
                        end
                        if cache_index >= 1 and cache_index <= total_samples then
                            local peak = (active_cache[cache_index] or 0) * waveform.vertical_zoom
                            peak = math.min(peak, 1.0)  
                            local x = footer_x + (i - 1) * (footer_width / visible_samples)
                            local y_top = center_y - (peak * waveform_height * 0.45)
                            local y_bottom = center_y + (peak * waveform_height * 0.45)

                            local spec_src = (src_map and src_map[cache_index]) or cache_index
                            local spectral_index = math.floor((spec_src / #waveform.cache) * #waveform.spectral_cache) + 1
                            spectral_index = math.min(spectral_index, #waveform.spectral_cache)
                            local zcr_value = waveform.spectral_cache[spectral_index] or 0.5

                        local red, green, blue

                        if zcr_value < 0.25 then
                            local t = zcr_value / 0.25
                            red = 255
                            green = 51 + (119 * t)
                            blue = 0
                        elseif zcr_value < 0.50 then
                            local t = (zcr_value - 0.25) / 0.25
                            red = 255 - (204 * t)
                            green = 170 + (34 * t)
                            blue = 0 + (51 * t)
                        elseif zcr_value < 0.75 then
                            local t = (zcr_value - 0.50) / 0.25
                            red = 51
                            green = 204 - (51 * t)
                            blue = 51 + (204 * t)
                        else
                            local t = (zcr_value - 0.75) / 0.25
                            red = 51 + (119 * t)
                            green = 153 - (102 * t)
                            blue = 255
                        end

                            local color = (math.floor(red) << 24) | (math.floor(green) << 16) | (math.floor(blue) << 8) | 0xFF
                            r.ImGui_DrawList_AddLine(draw_list, x, y_top, x, y_bottom, color, ui_settings.waveform_thickness)
                        end
                    end
                end
            else
                if waveform.spectral_job then tkmb_spectral_cancel_job() end
                local h = ui_settings.waveform_hue
                local s = 1.0
                local v = 1.0

                local red, green, blue
                local i = math.floor(h * 6)
                local f = h * 6 - i
                local p = v * (1 - s)
                local q = v * (1 - f * s)
                local t = v * (1 - (1 - f) * s)

                i = i % 6
                if i == 0 then red, green, blue = v, t, p
                elseif i == 1 then red, green, blue = q, v, p
                elseif i == 2 then red, green, blue = p, v, t
                elseif i == 3 then red, green, blue = p, q, v
                elseif i == 4 then red, green, blue = t, p, v
                else red, green, blue = v, p, q
                end

                local waveform_color = r.ImGui_ColorConvertDouble4ToU32(red, green, blue, 1.0)

                local total_samples = #waveform.cache
                local active_cache = tk_get_shuffle_cache() or waveform.cache
                local visible_samples = math.floor(total_samples / waveform.zoom_level)
                local max_scroll = math.max(0, total_samples - visible_samples)
                local scroll_sample_offset = math.floor(waveform.scroll_offset * max_scroll)

                for i = 1, visible_samples do
                    local cache_index = scroll_sample_offset + i
                    if waveform.slice_reverse then
                        cache_index = scroll_sample_offset + (visible_samples - i + 1)
                    end
                    if cache_index >= 1 and cache_index <= total_samples then
                        local peak = (active_cache[cache_index] or 0) * waveform.vertical_zoom
                        peak = math.min(peak, 1.0)  
                        local x = footer_x + (i - 1) * (footer_width / visible_samples)
                        local y_top = center_y - (peak * waveform_height * 0.45)
                        local y_bottom = center_y + (peak * waveform_height * 0.45)
                        r.ImGui_DrawList_AddLine(draw_list, x, y_top, x, y_bottom, waveform_color, ui_settings.waveform_thickness)
                    end
                end
            end
        end
        if file_to_show and file_to_show == playback.current_playing_file then
            local length = get_file_display_length(file_to_show)
            if length > 0 then
                    local play_pos = 0
                    if playback.playing_preview then
                        local retval, pos = r.CF_Preview_GetValue(playback.playing_preview, "D_POSITION")
                        play_pos = pos or 0
                    elseif playback.is_midi_playback then
                        play_pos = r.GetPlayPosition()
                    elseif playback.is_paused and playback.paused_position then
                        play_pos = playback.paused_position
                    end
                    local adjusted_length = length / (playback.effective_playrate or 1.0)
                    local progress = math.min(play_pos / adjusted_length, 1)

                    local visible_duration = 1.0 / waveform.zoom_level
                    local max_scroll = math.max(0, 1.0 - visible_duration)
                    local visible_start = waveform.scroll_offset * max_scroll
                    local visible_end = visible_start + visible_duration

                    if progress >= visible_start and progress <= visible_end then
                        local visible_progress = (progress - visible_start) / visible_duration
                        local cursor_x = footer_x + (visible_progress * footer_width)
                        r.ImGui_DrawList_AddLine(draw_list, cursor_x, footer_y, cursor_x, footer_y + footer_height, 0xFFFF00FF, 2)
                    end
            end
        end
        if file_to_show and waveform.slice_file_path == file_to_show and #waveform.slices > 0 then
            local length = get_file_display_length(file_to_show)
            if length and length > 0 then
                local visible_duration = 1.0 / waveform.zoom_level
                local max_scroll = math.max(0, 1.0 - visible_duration)
                local visible_start = waveform.scroll_offset * max_scroll
                local visible_end = visible_start + visible_duration
                local slice_color = r.ImGui_ColorConvertDouble4ToU32(1.0, 0.5, 0.1, 0.85)
                local slice_color_top = r.ImGui_ColorConvertDouble4ToU32(1.0, 0.5, 0.1, 1.0)
                local shuffle_active = waveform.slice_random_order
                    and #waveform.slice_random_order == #waveform.slices
                    and not waveform.slice_selected_index
                    and waveform.shuffle_play_segs
                if not shuffle_active then
                    for _, slice_t in ipairs(waveform.slices) do
                        local norm = slice_t / length
                        if waveform.slice_reverse then
                            norm = 1.0 - norm
                        end
                        if norm >= visible_start and norm <= visible_end then
                            local vp = (norm - visible_start) / visible_duration
                            local sx = footer_x + (vp * footer_width)
                            r.ImGui_DrawList_AddLine(draw_list, sx, waveform_y, sx, footer_y + footer_height, slice_color, 1)
                            r.ImGui_DrawList_AddTriangleFilled(draw_list, sx - 4, waveform_y, sx + 4, waveform_y, sx, waveform_y + 6, slice_color_top)
                        end
                    end
                end
                tk_draw_slice_play_numbers(draw_list, footer_x, footer_width, waveform_y, footer_y, footer_height, length, visible_start, visible_duration)
            end
        end
        if not is_midi and not is_image then
            local msgs = {}
            if waveform.slice_reverse then
                table.insert(msgs, "REV: visual + INS only (preview plays forward)")
            end
            local has_rnd = waveform.slice_random_order
                and #waveform.slice_random_order == #waveform.slices
                and #waveform.slices > 1
                and not waveform.slice_selected_index
            if has_rnd then
                table.insert(msgs, "RND: visual + INS only (preview plays forward)")
            end
            if #msgs > 0 then
                local sample_w, sample_h = r.ImGui_CalcTextSize(ctx, "M")
                local pad_x, pad_y = 6, 2
                local row_h = sample_h + pad_y * 2 + 2
                local bottom_anchor = footer_y + footer_height - sample_h - 2 - 4
                local bg = r.ImGui_ColorConvertDouble4ToU32(0.0, 0.0, 0.0, 0.55)
                local border = r.ImGui_ColorConvertDouble4ToU32(1.0, 0.5, 0.1, 0.9)
                local txt = r.ImGui_ColorConvertDouble4ToU32(1.0, 0.6, 0.2, 1.0)
                for i = #msgs, 1, -1 do
                    local m = msgs[i]
                    local tw, th = r.ImGui_CalcTextSize(ctx, m)
                    local box_y2 = bottom_anchor - (#msgs - i) * row_h
                    local box_y1 = box_y2 - th - pad_y * 2
                    local box_x1 = footer_x + 6
                    local box_x2 = box_x1 + tw + pad_x * 2
                    r.ImGui_DrawList_AddRectFilled(draw_list, box_x1, box_y1, box_x2, box_y2, bg, 3)
                    r.ImGui_DrawList_AddRect(draw_list, box_x1, box_y1, box_x2, box_y2, border, 3)
                    r.ImGui_DrawList_AddText(draw_list, box_x1 + pad_x, box_y1 + pad_y, txt, m)
                end
            end
        end
        if waveform.selection_active and waveform.selection_start ~= waveform.selection_end then
            local visible_duration = 1.0 / waveform.zoom_level
            local max_scroll = math.max(0, 1.0 - visible_duration)
            local visible_start = waveform.scroll_offset * max_scroll
            local visible_end = visible_start + visible_duration

            local sel_start = math.min(waveform.selection_start, waveform.selection_end)
            local sel_end = math.max(waveform.selection_start, waveform.selection_end)

            if sel_end >= visible_start and sel_start <= visible_end then
                local visible_sel_start = math.max(sel_start, visible_start)
                local visible_sel_end = math.min(sel_end, visible_end)

                local visible_start_progress = (visible_sel_start - visible_start) / visible_duration
                local visible_end_progress = (visible_sel_end - visible_start) / visible_duration

                local sel_start_x = footer_x + (visible_start_progress * footer_width)
                local sel_end_x = footer_x + (visible_end_progress * footer_width)

                local selection_color = hsv_to_color(ui_settings.selection_hue, ui_settings.selection_saturation, 1.0, 0.2)
                r.ImGui_DrawList_AddRectFilled(draw_list, sel_start_x, waveform_y, sel_end_x, footer_y + footer_height, selection_color)
            end
        end

        if playback.selected_file ~= "" or playback.current_playing_file ~= "" then
            local visible_duration = 1.0 / waveform.zoom_level
            local max_scroll = math.max(0, 1.0 - visible_duration)
            local visible_start = waveform.scroll_offset * max_scroll
            local visible_end = visible_start + visible_duration

            if waveform.play_cursor_position >= visible_start and waveform.play_cursor_position <= visible_end then
                local visible_progress = (waveform.play_cursor_position - visible_start) / visible_duration
                local cursor_x = footer_x + (visible_progress * footer_width)
                local play_cursor_color = hsv_to_color(ui_settings.accent_hue, 1.0, 1.0, 1.0)
                r.ImGui_DrawList_AddLine(draw_list, cursor_x, waveform_y, cursor_x, footer_y + footer_height, play_cursor_color, 2)
            end
        end
    else
        waveform.cache = {}
        waveform.cache_file = ""
        waveform.oscilloscope_cache = {}
        waveform.oscilloscope_cache_file = ""
        waveform.spectral_cache = {}
        waveform.spectral_cache_file = ""
        waveform.midi_notes = {}
        waveform.midi_notes_file = ""
        waveform.midi_length = 0
        waveform.selection_active = false
        local text = "WAVEFORM"
        local text_size_w, text_size_h = r.ImGui_CalcTextSize(ctx, text)
        local text_x = footer_x + (footer_width - text_size_w) / 2
        local text_y = footer_y + (footer_height - text_size_h) / 2
        r.ImGui_DrawList_AddText(draw_list, text_x, text_y, 0x888888FF, text)
    end

    if ui.waveform_grid_overlay and footer_x and file_to_show and file_to_show ~= "" then
        local length = get_file_display_length(file_to_show)
        if length > 0 then
                local grid_color = tkmb_tk.grey(ui_settings.grid_brightness, 0.27)
                local sub_color = tkmb_tk.grey(ui_settings.grid_brightness, 0.13)

                local num_main_ticks = math.max(4, math.floor(footer_width / 80))
                local num_subticks_per_interval = 4

                local ruler_positions = {}
                for i = 0, num_main_ticks do
                    local progress = i / num_main_ticks
                    local x = footer_x + (progress * footer_width)
                    ruler_positions[x] = "main"
                end
                for i = 0, num_main_ticks - 1 do
                    local start_x = footer_x + (i * footer_width / num_main_ticks)
                    local end_x = footer_x + ((i + 1) * footer_width / num_main_ticks)
                    local interval = end_x - start_x
                    for j = 1, num_subticks_per_interval do
                        local sub_x = start_x + (j * interval / (num_subticks_per_interval + 1))
                        ruler_positions[sub_x] = "sub"
                    end
                end

                local draw_list = r.ImGui_GetWindowDrawList(ctx)
                local waveform_y = footer_y + 15

                for x, tick_type in pairs(ruler_positions) do
                    local color = (tick_type == "main") and grid_color or sub_color
                    r.ImGui_DrawList_AddLine(draw_list, x, waveform_y, x, footer_y + footer_height, color, 1)
                end

                local center_y = waveform_y + (footer_height - 15) / 2
                r.ImGui_DrawList_AddLine(draw_list, footer_x, center_y, footer_x + footer_width, center_y, grid_color, 1)
        end
    end

    r.ImGui_SetCursorScreenPos(ctx, footer_x, footer_y)
    if r.ImGui_SetNextItemAllowOverlap then
        r.ImGui_SetNextItemAllowOverlap(ctx)
    end
    r.ImGui_InvisibleButton(ctx, "##waveform_interaction", footer_width, footer_height)
    local waveform_item_hovered = r.ImGui_IsItemHovered(ctx)
    if r.ImGui_BeginPopupContextItem(ctx, "##WaveformContext") then
        if file_to_show and file_to_show ~= "" and r.ImGui_MenuItem(ctx, "Reveal in Tree") then
            tkmb_ui.reveal_in_tree(file_to_show)
        end
        r.ImGui_EndPopup(ctx)
    end

    local accent_color = hsv_to_color(ui_settings.accent_hue)
    local text_color = tkmb_tk.grey(ui_settings.text_brightness, 1.0)

    local current_file = playback.current_playing_file ~= "" and playback.current_playing_file or 
                        (ui.selected_index > 0 and ui.visible_files[ui.selected_index] and ui.visible_files[ui.selected_index].path)
    local is_midi_or_video = false
    if current_file then
        local ext = current_file:match("%.([^%.]+)$")
        if ext then
            ext = ext:lower()
            is_midi_or_video = ext == "mid" or ext == "midi" or ext == "mp4" or ext == "avi" or ext == "mov" or ext == "mkv" or ext == "webm" or ext == "flv" or ext == "wmv"
        end
    end

    local solo_hovered = false
    local spectral_hovered = false

    if is_midi_or_video then
        local solo_text = "SOLO"
        local solo_color = playback.use_exclusive_solo and accent_color or text_color
        local solo_w, solo_h = r.ImGui_CalcTextSize(ctx, solo_text)
        local solo_x = footer_x + footer_width - solo_w - 50  
        local solo_y = footer_y + footer_height - solo_h - 2  

        r.ImGui_DrawList_AddText(draw_list, solo_x, solo_y, solo_color, solo_text)

        local mouse_x, mouse_y = r.ImGui_GetMousePos(ctx)
        solo_hovered = mouse_x >= solo_x - 4 and mouse_x <= solo_x + solo_w + 4 and 
                             mouse_y >= solo_y - 4 and mouse_y <= solo_y + solo_h + 4
        if solo_hovered and r.ImGui_IsMouseClicked(ctx, 0) then
            playback.use_exclusive_solo = not playback.use_exclusive_solo
            save_options()

            local track_count = r.CountTracks(0)

            if playback.use_exclusive_solo then
                playback.saved_solo_states = {}
                for i = 0, track_count - 1 do
                    local track = r.GetTrack(0, i)
                    local is_preview_track = (playback.video_preview_track and track == playback.video_preview_track)
                    if not is_preview_track then
                        local solo_state = r.GetMediaTrackInfo_Value(track, "I_SOLO")
                        playback.saved_solo_states[i] = solo_state
                        r.SetMediaTrackInfo_Value(track, "I_SOLO", 0)
                    end
                end
                if playback.video_preview_track then
                    r.SetMediaTrackInfo_Value(playback.video_preview_track, "I_SOLO", 1)
                end
            else
                for track_idx, solo_state in pairs(playback.saved_solo_states) do
                    local track = r.GetTrack(0, track_idx)
                    if track then
                        r.SetMediaTrackInfo_Value(track, "I_SOLO", solo_state)
                    end
                end
                playback.saved_solo_states = {}
                if playback.video_preview_track then
                    r.SetMediaTrackInfo_Value(playback.video_preview_track, "I_SOLO", 0)
                end
            end
        end
    end

    local is_audio_file = current_file and not is_video_or_image_file(current_file) and not is_midi_or_video
    if is_audio_file then
        local spectral_text = "SPECTRAL"
        local spectral_color = waveform.show_spectral_view and accent_color or text_color
        local spectral_w, spectral_h = r.ImGui_CalcTextSize(ctx, spectral_text)
        local spectral_x = footer_x + footer_width - spectral_w - 55  
        local spectral_y = footer_y + footer_height - spectral_h - 2 

        r.ImGui_DrawList_AddText(draw_list, spectral_x, spectral_y, spectral_color, spectral_text)

        local mouse_x, mouse_y = r.ImGui_GetMousePos(ctx)
        spectral_hovered = mouse_x >= spectral_x - 4 and mouse_x <= spectral_x + spectral_w + 4 and 
                           mouse_y >= spectral_y - 4 and mouse_y <= spectral_y + spectral_h + 4
        if spectral_hovered and r.ImGui_IsMouseClicked(ctx, 0) then
            waveform.show_spectral_view = not waveform.show_spectral_view
            save_options()
            waveform.spectral_cache = {}
            waveform.spectral_cache_file = ""
        end
    end

    local grid_text = "GRID"
    local grid_color = ui.waveform_grid_overlay and accent_color or text_color
    local grid_w, grid_h = r.ImGui_CalcTextSize(ctx, grid_text)
    local grid_x = footer_x + footer_width - grid_w - 5
    local grid_y = footer_y + footer_height - grid_h - 2  

    r.ImGui_DrawList_AddText(draw_list, grid_x, grid_y, grid_color, grid_text)

    local mouse_x, mouse_y = r.ImGui_GetMousePos(ctx)
    local grid_hovered = mouse_x >= grid_x - 4 and mouse_x <= grid_x + grid_w + 4 and 
                         mouse_y >= grid_y - 4 and mouse_y <= grid_y + grid_h + 4
    if grid_hovered and r.ImGui_IsMouseClicked(ctx, 0) then
        ui.waveform_grid_overlay = not ui.waveform_grid_overlay
        save_options()
    end

    local reset_hovered = false
    if is_audio_file and (waveform.zoom_level > 1.0 or waveform.vertical_zoom ~= 1.0) then
        local reset_text = "RESET"
        local reset_color = text_color
        local reset_w, reset_h = r.ImGui_CalcTextSize(ctx, reset_text)
        local reset_x = footer_x + 5  
        local reset_y = footer_y + footer_height - reset_h - 2 

        r.ImGui_DrawList_AddText(draw_list, reset_x, reset_y, reset_color, reset_text)

        local mouse_x, mouse_y = r.ImGui_GetMousePos(ctx)
        reset_hovered = mouse_x >= reset_x - 4 and mouse_x <= reset_x + reset_w + 4 and 
                        mouse_y >= reset_y - 4 and mouse_y <= reset_y + reset_h + 4
        if reset_hovered and r.ImGui_IsMouseClicked(ctx, 0) then
            waveform.zoom_level = 1.0
            waveform.scroll_offset = 0.0
            waveform.vertical_zoom = 1.0
        end
    end

    local slice_hovered = false
    if not ui_settings.compact_view and is_audio_file and current_file and current_file ~= "" then
        local has_slices = (#waveform.slices > 0 and waveform.slice_file_path == current_file)
        local slice_text = has_slices and "CLEAR" or "SLICE"
        local slice_color = has_slices and accent_color or text_color
        local slice_w, slice_h = r.ImGui_CalcTextSize(ctx, slice_text)
        local slice_x = footer_x + 5
        if waveform.zoom_level > 1.0 or waveform.vertical_zoom ~= 1.0 then
            local reset_w = r.ImGui_CalcTextSize(ctx, "RESET")
            slice_x = footer_x + 5 + reset_w + 10
        end
        local slice_y = footer_y + footer_height - slice_h - 2
        r.ImGui_DrawList_AddText(draw_list, slice_x, slice_y, slice_color, slice_text)
        local mxs, mys = r.ImGui_GetMousePos(ctx)
        slice_hovered = mxs >= slice_x - 4 and mxs <= slice_x + slice_w + 4 and mys >= slice_y - 4 and mys <= slice_y + slice_h + 4
        if slice_hovered and r.ImGui_IsMouseClicked(ctx, 0) then
            if has_slices then
                waveform.slices = {}
                waveform.slice_file_path = ""
                waveform.slice_selected_index = nil
            else
                waveform.slices = detect_slices(current_file, ui_settings.slice_sensitivity)
                waveform.slice_file_path = current_file
            end
        end

        local slider_x = slice_x + slice_w + 8
        local slider_y = slice_y - 2
        r.ImGui_SetCursorScreenPos(ctx, slider_x, slider_y)
        r.ImGui_SetNextItemWidth(ctx, 90)

        local sens_accent = hsv_to_color(ui_settings.accent_hue)
        local sens_accent_active = hsv_to_color(ui_settings.accent_hue, 1.0, 0.6)
        local sens_bb = ui_settings.button_brightness
        local sens_frame_bg = tkmb_tk.grey(sens_bb, 1.0)
        local sens_frame_hover = tkmb_tk.grey(sens_bb * 1.2, 1.0)
        local sens_frame_active = tkmb_tk.grey(sens_bb * 1.4, 1.0)
        local sens_text_b = ui_settings.button_text_brightness
        local sens_text_color = tkmb_tk.grey(sens_text_b, 1.0)

        r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FrameRounding(), 3)
        r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_GrabRounding(), 3)
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_FrameBg(), sens_frame_bg)
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_FrameBgHovered(), sens_frame_hover)
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_FrameBgActive(), sens_frame_active)
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_SliderGrab(), sens_accent)
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_SliderGrabActive(), sens_accent_active)
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), sens_text_color)

        local sens_changed, new_sens = r.ImGui_SliderDouble(ctx, "##slice_sens", ui_settings.slice_sensitivity, 0.0, 1.0, "Sens %.2f")

        r.ImGui_PopStyleColor(ctx, 6)
        r.ImGui_PopStyleVar(ctx, 2)

        if sens_changed then
            ui_settings.slice_sensitivity = new_sens
        end
        if r.ImGui_IsItemDeactivatedAfterEdit(ctx) then
            save_options()
            if has_slices then
                waveform.slices = detect_slices(current_file, ui_settings.slice_sensitivity)
            end
        end

        if has_slices then
            local rev_text = "REV"
            local rev_color = waveform.slice_reverse and accent_color or text_color
            local rev_w, rev_h = r.ImGui_CalcTextSize(ctx, rev_text)
            local rev_x = slider_x + 90 + 8
            local rev_y = slice_y
            r.ImGui_DrawList_AddText(draw_list, rev_x, rev_y, rev_color, rev_text)
            local rmx, rmy = r.ImGui_GetMousePos(ctx)
            local rev_hovered = rmx >= rev_x - 4 and rmx <= rev_x + rev_w + 4 and rmy >= rev_y - 4 and rmy <= rev_y + rev_h + 4
            if rev_hovered and r.ImGui_IsMouseClicked(ctx, 0) then
                waveform.slice_reverse = not waveform.slice_reverse
            end

            local ins_text = "INS"
            local ins_color = text_color
            local ins_w, ins_h = r.ImGui_CalcTextSize(ctx, ins_text)
            local ins_x = rev_x + rev_w + 10
            local ins_y = slice_y
            r.ImGui_DrawList_AddText(draw_list, ins_x, ins_y, ins_color, ins_text)
            local imx, imy = r.ImGui_GetMousePos(ctx)
            local ins_hovered = imx >= ins_x - 4 and imx <= ins_x + ins_w + 4 and imy >= ins_y - 4 and imy <= ins_y + ins_h + 4

            local fd_text = "FD"
            local fd_color = waveform.slice_no_fades and accent_color or text_color
            local fd_w, fd_h = r.ImGui_CalcTextSize(ctx, fd_text)
            local fd_x = ins_x + ins_w + 10
            local fd_y = slice_y
            r.ImGui_DrawList_AddText(draw_list, fd_x, fd_y, fd_color, fd_text)
            local fmx, fmy = r.ImGui_GetMousePos(ctx)
            local fd_hovered = fmx >= fd_x - 4 and fmx <= fd_x + fd_w + 4 and fmy >= fd_y - 4 and fmy <= fd_y + fd_h + 4
            if fd_hovered then
                if r.ImGui_BeginTooltip(ctx) then
                    r.ImGui_Text(ctx, waveform.slice_no_fades and "FD: no auto-fades on inserted slices" or "FD: auto-fades enabled (REAPER default)")
                    r.ImGui_EndTooltip(ctx)
                end
                if r.ImGui_IsMouseClicked(ctx, 0) then
                    waveform.slice_no_fades = not waveform.slice_no_fades
                end
            end

            tk_handle_rnd_button(draw_list, slice_y, fd_x, fd_w, accent_color, text_color)
            if ins_hovered and r.ImGui_IsMouseClicked(ctx, 0) then
                tk_insert_slices_at_cursor(current_file)
            end
        end
    end

    if is_audio_file then
        local y_offset = footer_y + 20  

        if waveform.zoom_level > 1.0 then
            local zoom_text = string.format("H: %dx", math.floor(waveform.zoom_level))
            local zoom_w, zoom_h = r.ImGui_CalcTextSize(ctx, zoom_text)
            local zoom_x = footer_x + footer_width - zoom_w - 5

            r.ImGui_DrawList_AddText(draw_list, zoom_x, y_offset, text_color, zoom_text)
            y_offset = y_offset + zoom_h + 2  
        end

        if waveform.vertical_zoom ~= 1.0 then
            local vzoom_text = string.format("V: %.1fx", waveform.vertical_zoom)
            local vzoom_w, vzoom_h = r.ImGui_CalcTextSize(ctx, vzoom_text)
            local vzoom_x = footer_x + footer_width - vzoom_w - 5

            r.ImGui_DrawList_AddText(draw_list, vzoom_x, y_offset, text_color, vzoom_text)
        end
    end

    if waveform_item_hovered and (playback.selected_file ~= "" or playback.current_playing_file ~= "") then
        local mouse_x, mouse_y = r.ImGui_GetMousePos(ctx)
        local normalized_x = (mouse_x - footer_x) / footer_width
        normalized_x = math.max(0, math.min(1, normalized_x))
        local file_path = playback.current_playing_file ~= "" and playback.current_playing_file or (ui.selected_index > 0 and ui.visible_files[ui.selected_index] and ui.visible_files[ui.selected_index].path)

        local wheel_delta = r.ImGui_GetMouseWheel(ctx)
        if wheel_delta ~= 0 and is_audio_file then
            local ctrl_down = r.ImGui_IsKeyDown(ctx, r.ImGui_Mod_Ctrl())
            local alt_down = r.ImGui_IsKeyDown(ctx, r.ImGui_Mod_Alt())

            if ctrl_down and alt_down then
                local zoom_factor = 1.1
                if wheel_delta > 0 then
                    waveform.vertical_zoom = waveform.vertical_zoom * zoom_factor
                else
                    waveform.vertical_zoom = waveform.vertical_zoom / zoom_factor
                end
                waveform.vertical_zoom = math.max(0.5, math.min(10.0, waveform.vertical_zoom))
            elseif ctrl_down then
                local old_zoom = waveform.zoom_level
                local old_visible_samples = 1.0 / old_zoom
                local old_max_scroll = math.max(0, 1.0 - old_visible_samples)
                local old_scroll_pos = waveform.scroll_offset * old_max_scroll
                local old_mouse_abs_pos = old_scroll_pos + (normalized_x * old_visible_samples)

                local zoom_factor = 1.1
                if wheel_delta > 0 then
                    waveform.zoom_level = waveform.zoom_level * zoom_factor
                else
                    waveform.zoom_level = waveform.zoom_level / zoom_factor
                end
                waveform.zoom_level = math.max(1.0, math.min(8.0, waveform.zoom_level))

                if waveform.zoom_level <= 1.0 then
                    waveform.scroll_offset = 0.0
                else
                    local new_visible_samples = 1.0 / waveform.zoom_level
                    local new_max_scroll = math.max(0, 1.0 - new_visible_samples)
                    local new_scroll_pos = old_mouse_abs_pos - (normalized_x * new_visible_samples)
                    new_scroll_pos = math.max(0, math.min(new_max_scroll, new_scroll_pos))
                    waveform.scroll_offset = new_max_scroll > 0 and (new_scroll_pos / new_max_scroll) or 0
                end
            else
                if waveform.zoom_level > 1.0 then
                    local scroll_speed = 0.05
                    waveform.scroll_offset = waveform.scroll_offset - (wheel_delta * scroll_speed)
                    waveform.scroll_offset = math.max(0.0, math.min(1.0, waveform.scroll_offset))
                end
            end
        end

        local slice_marker_handled = false
        local alt_down = r.ImGui_IsKeyDown(ctx, r.ImGui_Mod_Alt())
        if alt_down and file_path and file_path == waveform.slice_file_path and #waveform.slices > 0 then
            local length_sm = get_file_display_length(file_path) or 0
            if length_sm > 0 then
                local visible_duration_sm = 1.0 / waveform.zoom_level
                local max_scroll_sm = math.max(0, 1.0 - visible_duration_sm)
                local visible_start_sm = waveform.scroll_offset * max_scroll_sm
                local hit_index = nil
                for i, slice_t in ipairs(waveform.slices) do
                    local norm = slice_t / length_sm
                    if waveform.slice_reverse then
                        norm = 1.0 - norm
                    end
                    local vp = (norm - visible_start_sm) / visible_duration_sm
                    local sx = footer_x + vp * footer_width
                    if math.abs(mouse_x - sx) <= 4 then
                        hit_index = i
                        break
                    end
                end
                if hit_index and r.ImGui_IsMouseDoubleClicked(ctx, 0) then
                    table.remove(waveform.slices, hit_index)
                    waveform.slice_press_index = nil
                    waveform.slice_did_drag = false
                    slice_marker_handled = true
                elseif hit_index and r.ImGui_IsMouseClicked(ctx, 0) then
                    waveform.slice_press_index = hit_index
                    waveform.slice_press_x = mouse_x
                    waveform.slice_press_time = r.time_precise()
                    waveform.slice_did_drag = false
                    slice_marker_handled = true
                elseif (not hit_index) and is_audio_file and r.ImGui_IsMouseDoubleClicked(ctx, 0) then
                    local visible_duration_add = 1.0 / waveform.zoom_level
                    local max_scroll_add = math.max(0, 1.0 - visible_duration_add)
                    local visible_start_add = waveform.scroll_offset * max_scroll_add
                    local abs_norm = visible_start_add + normalized_x * visible_duration_add
                    if waveform.slice_reverse then
                        abs_norm = 1.0 - abs_norm
                    end
                    local new_t = abs_norm * length_sm
                    local exists = false
                    for _, st in ipairs(waveform.slices) do
                        if math.abs(st - new_t) < 0.005 then exists = true break end
                    end
                    if not exists then
                        table.insert(waveform.slices, new_t)
                        table.sort(waveform.slices)
                    end
                    slice_marker_handled = true
                elseif r.ImGui_IsMouseClicked(ctx, 1) then
                    local vd_seg = 1.0 / waveform.zoom_level
                    local ms_seg = math.max(0, 1.0 - vd_seg)
                    local vs_seg = waveform.scroll_offset * ms_seg
                    local an_click = vs_seg + normalized_x * vd_seg
                    if waveform.slice_reverse then an_click = 1.0 - an_click end
                    local cursor_t = an_click * length_sm
                    local sorted_seg = {}
                    for _, t in ipairs(waveform.slices) do table.insert(sorted_seg, t) end
                    table.sort(sorted_seg)
                    local seg_idx, seg_start_t, seg_end_t = nil, nil, nil
                    for i = 1, #sorted_seg do
                        local s = sorted_seg[i]
                        local e = sorted_seg[i + 1] or length_sm
                        if cursor_t >= s and cursor_t < e then
                            seg_idx, seg_start_t, seg_end_t = i, s, e
                            break
                        end
                    end
                    if seg_idx then
                        local s_norm = seg_start_t / length_sm
                        local e_norm = seg_end_t / length_sm
                        if waveform.slice_reverse then
                            s_norm, e_norm = 1.0 - e_norm, 1.0 - s_norm
                        end
                        local s_vp = (s_norm - vs_seg) / vd_seg
                        local e_vp = (e_norm - vs_seg) / vd_seg
                        waveform.selection_start = s_vp
                        waveform.selection_end = e_vp
                        waveform.selection_active = true
                        waveform.selection_auto = false
                        waveform.is_dragging = false
                        waveform.slice_selected_index = seg_idx
                        slice_marker_handled = true
                    end
                end
            end
        elseif alt_down and is_audio_file and r.ImGui_IsMouseDoubleClicked(ctx, 0) and file_path then
            local length_add = get_file_display_length(file_path) or 0
            if length_add > 0 then
                local visible_duration_add = 1.0 / waveform.zoom_level
                local max_scroll_add = math.max(0, 1.0 - visible_duration_add)
                local visible_start_add = waveform.scroll_offset * max_scroll_add
                local abs_norm = visible_start_add + normalized_x * visible_duration_add
                if waveform.slice_reverse then
                    abs_norm = 1.0 - abs_norm
                end
                local new_t = abs_norm * length_add
                if waveform.slice_file_path ~= file_path then
                    waveform.slices = {}
                    waveform.slice_file_path = file_path
                end
                table.insert(waveform.slices, new_t)
                table.sort(waveform.slices)
                slice_marker_handled = true
            end
        end

        if waveform.slice_press_index and r.ImGui_IsMouseDown(ctx, 0) and file_path == waveform.slice_file_path then
            local length_sd = get_file_display_length(file_path) or 0
            if length_sd > 0 then
                if math.abs(mouse_x - waveform.slice_press_x) > 3 then
                    waveform.slice_did_drag = true
                end
                if waveform.slice_did_drag then
                    local visible_duration_sd = 1.0 / waveform.zoom_level
                    local max_scroll_sd = math.max(0, 1.0 - visible_duration_sd)
                    local visible_start_sd = waveform.scroll_offset * max_scroll_sd
                    local abs_norm = visible_start_sd + normalized_x * visible_duration_sd
                    if waveform.slice_reverse then
                        abs_norm = 1.0 - abs_norm
                    end
                    local new_t = abs_norm * length_sd
                    local idx = waveform.slice_press_index
                    local prev_t = waveform.slices[idx - 1] or 0
                    local next_t = waveform.slices[idx + 1] or length_sd
                    if new_t < prev_t + 0.005 then new_t = prev_t + 0.005 end
                    if new_t > next_t - 0.005 then new_t = next_t - 0.005 end
                    waveform.slices[idx] = new_t
                end
            end
            slice_marker_handled = true
        end

        -- Over an existing selection the cursor turns into a hand, and a press
        -- there picks the section up (tkmb_section) instead of starting a new one.
        local over_section = not alt_down and not slice_marker_handled and not waveform.is_dragging
            and not grid_hovered and not solo_hovered and not spectral_hovered
            and tkmb_section.inside(file_path, normalized_x)
        if over_section then
            r.ImGui_SetMouseCursor(ctx, r.ImGui_MouseCursor_Hand())
            if r.ImGui_IsMouseClicked(ctx, 0) then
                tkmb_section.press(file_path, normalized_x, mouse_x)
                slice_marker_handled = true
            end
        end

        if r.ImGui_IsMouseClicked(ctx, 0) and not grid_hovered and not solo_hovered and not spectral_hovered and not slice_marker_handled then
            waveform.play_cursor_position = normalized_x
            waveform.slice_selected_index = nil

            waveform.selection_active = false
            waveform.monitor_sel_start = 0
            waveform.monitor_sel_end = 0
            waveform.normalized_sel_start = 0
            waveform.normalized_sel_end = 0
            waveform.monitor_file_path = ""
            waveform.is_dragging = true
            waveform.selection_start = normalized_x
            waveform.selection_end = normalized_x
            waveform.selection_active = true
            waveform.selection_auto = false

            if file_path and file_path ~= "" then
                local source = r.PCM_Source_CreateFromFile(file_path)
                if source then
                    local file_length = r.GetMediaSourceLength(source)
                    r.PCM_Source_Destroy(source)
                    if file_length and file_length > 0 and playback.playing_preview and not playback.is_paused and r.CF_Preview_SetValue then
                        local playrate = playback.effective_playrate or 1.0
                        if playrate <= 0 then playrate = 1.0 end
                        local visible_duration_seek = 1.0 / waveform.zoom_level
                        local max_scroll_seek = math.max(0, 1.0 - visible_duration_seek)
                        local visible_start_seek = waveform.scroll_offset * max_scroll_seek
                        local seek_norm = visible_start_seek + normalized_x * visible_duration_seek
                        seek_norm = math.max(0, math.min(1, seek_norm))
                        local click_time = seek_norm * (file_length / playrate)
                        r.CF_Preview_SetValue(playback.playing_preview, "D_POSITION", click_time)
                        playback.paused_position = click_time
                        playback.prev_play_cursor = click_time
                    end
                end
            end
        end

        if r.ImGui_IsMouseClicked(ctx, 1) and not grid_hovered and not slice_marker_handled then
            waveform.play_cursor_position = 0
            if file_path and file_path ~= "" and playback.playing_preview and not playback.is_paused and r.CF_Preview_SetValue then
                r.CF_Preview_SetValue(playback.playing_preview, "D_POSITION", 0)
                playback.paused_position = 0
                playback.prev_play_cursor = 0
            end
        end

        if waveform.is_dragging then
            waveform.selection_end = normalized_x
        end
    end
    tkmb_section.update()
    if waveform.slice_press_index and not r.ImGui_IsMouseDown(ctx, 0) then
        local idx = waveform.slice_press_index
        if not waveform.slice_did_drag then
            local sf = waveform.slice_file_path
            if sf and sf ~= "" and waveform.slices[idx] then
                local source = r.PCM_Source_CreateFromFile(sf)
                if source then
                    local sf_len = r.GetMediaSourceLength(source) or 0
                    r.PCM_Source_Destroy(source)
                    local slice_t = waveform.slices[idx]
                    if sf_len > 0 then
                        waveform.play_cursor_position = slice_t / sf_len
                    end
                    if playback.playing_preview and r.CF_Preview_SetValue then
                        local playrate = playback.effective_playrate or 1.0
                        if playrate <= 0 then playrate = 1.0 end
                        r.CF_Preview_SetValue(playback.playing_preview, "D_POSITION", slice_t / playrate)
                    elseif playback.playing_source then
                        r.PCM_Source_SetPosition(playback.playing_source, slice_t)
                        playback.paused_position = slice_t
                    end
                end
            end
        end
        waveform.slice_press_index = nil
        waveform.slice_did_drag = false
    end
    if waveform.is_dragging and not r.ImGui_IsMouseDown(ctx, 0) then
        waveform.is_dragging = false
        local file_path = playback.current_playing_file ~= "" and playback.current_playing_file or (ui.selected_index > 0 and ui.visible_files[ui.selected_index] and ui.visible_files[ui.selected_index].path)
        if waveform.selection_active and file_path and file_path ~= "" then
            local source = r.PCM_Source_CreateFromFile(file_path)
            local file_length = 0
            if source then
                file_length = r.GetMediaSourceLength(source) or 0
                r.PCM_Source_Destroy(source)
            end
            if file_length <= 0 then
                waveform.selection_active = false
            elseif file_length > 0 then
                local start_norm = math.min(waveform.selection_start, waveform.selection_end)
                local end_norm = math.max(waveform.selection_start, waveform.selection_end)
                if math.abs(end_norm - start_norm) < 0.01 then
                    if use_cf_view and playback.playing_preview then
                        local playrate = playback.effective_playrate or 1.0
                        if playrate <= 0 then playrate = 1.0 end
                        local visible_duration_seek = 1.0 / waveform.zoom_level
                        local max_scroll_seek = math.max(0, 1.0 - visible_duration_seek)
                        local visible_start_seek = waveform.scroll_offset * max_scroll_seek
                        local seek_norm = visible_start_seek + start_norm * visible_duration_seek
                        seek_norm = math.max(0, math.min(1, seek_norm))
                        local pos = seek_norm * (file_length / playrate)
                        if pos and pos >= 0 then
                            r.CF_Preview_SetValue(playback.playing_preview, "D_POSITION", pos)
                            local ok_playing, is_playing = r.CF_Preview_GetValue(playback.playing_preview, "B_PLAYING")
                            if not (ok_playing and is_playing) then
                                r.CF_Preview_Play(playback.playing_preview)
                            end
                        end
                    end
                    waveform.selection_active = false
                else
                    local sel_start = start_norm * file_length
                    local sel_end = end_norm * file_length
                    if not sel_start or not sel_end or sel_start < 0 or sel_end < 0 then
                        waveform.selection_active = false
                    else
                        waveform.normalized_sel_start = start_norm
                        waveform.normalized_sel_end = end_norm
                        waveform.monitor_sel_start = start_norm * file_length
                        waveform.monitor_sel_end = end_norm * file_length
                        waveform.monitor_file_path = file_path
                        if playback.effective_playrate and playback.effective_playrate > 0 then
                            update_monitor_positions()
                        end
                        if playback.auto_play then
                            start_playback(file_path)
                        end
                    end
                end
            end
        end
    end
end



function tkmb_ui.truncate(text, max_w)
    if r.ImGui_CalcTextSize(ctx, text) <= max_w then return text end
    local out = text
    while #out > 1 and r.ImGui_CalcTextSize(ctx, out .. "...") > max_w do
        out = out:sub(1, #out - 1)
    end
    return out .. "..."
end

-- One tile in the folder grid. Drawn as an InvisibleButton with the picture painted on top
-- rather than as a child window: that way it stays an ordinary item, so the drag-to-reorder
-- and the right-click menu that the folder buttons already have keep working unchanged.
--
-- The name sits inside the tile along the bottom, on a dark band, with the picture above it.
-- Underneath the tile it read as loose text floating between the rows rather than as part of
-- the button, and over artwork it needs the band to stay legible at all.
function tkmb_ui.draw_folder_tile(i, location, folder_name, is_selected, tw, th, plate_color)
    local x, y = r.ImGui_GetCursorScreenPos(ctx)
    local dl = r.ImGui_GetWindowDrawList(ctx)
    r.ImGui_InvisibleButton(ctx, "##tkfolder_tile_" .. i, tw, th)
    local hovered = r.ImGui_IsItemHovered(ctx)
    if r.ImGui_IsItemClicked(ctx, 0) then
        tkmb_ui.select_location(i, location)
    end

    local line_h = r.ImGui_GetTextLineHeight(ctx)
    local band_h = line_h + 4
    local text_col = tkmb_tk.grey(ui_settings.text_brightness, 1.0)
    r.ImGui_DrawList_AddRectFilled(dl, x, y, x + tw, y + th, plate_color, 4)

    local tex = tkmb_thumb.texture(tkmb_thumb.for_folder(location))
    if tex and r.ImGui_DrawList_AddImage then
        local img_h = math.max(8, th - band_h)
        local iw, ih = 0, 0
        if r.ImGui_Image_GetSize then
            local ok, a, b = pcall(r.ImGui_Image_GetSize, tex)
            if ok then iw, ih = a or 0, b or 0 end
        end
        local dw, dh = tw, img_h
        if iw > 0 and ih > 0 then
            local s = math.min(tw / iw, img_h / ih)
            dw, dh = iw * s, ih * s
        end
        local ix, iy = x + (tw - dw) * 0.5, y + (img_h - dh) * 0.5
        r.ImGui_DrawList_AddImage(dl, tex, ix, iy, ix + dw, iy + dh)
        -- The band is what makes the name readable whatever the artwork does underneath it.
        r.ImGui_DrawList_AddRectFilled(dl, x, y + th - band_h, x + tw, y + th, 0x000000B4, 4)
        local label = tkmb_ui.truncate(folder_name, tw - 6)
        local lw = r.ImGui_CalcTextSize(ctx, label)
        r.ImGui_DrawList_AddText(dl, x + (tw - lw) * 0.5, y + th - band_h + 2, 0xFFFFFFFF, label)
    else
        -- Nothing to show but the colour, so the name takes the middle of the tile and the
        -- band would only be an empty stripe.
        local label = tkmb_ui.truncate(folder_name, tw - 8)
        local lw, lh = r.ImGui_CalcTextSize(ctx, label)
        -- A selected tile is filled with the accent, so its name takes the contrast colour.
        if is_selected then text_col = select(4, tkmb_tags.selected_colors()) end
        r.ImGui_DrawList_AddText(dl, x + (tw - lw) * 0.5, y + (th - lh) * 0.5, text_col, label)
    end

    if is_selected or hovered then
        local accent = hsv_to_color(ui_settings.accent_hue, 1.0, 1.0)
        r.ImGui_DrawList_AddRect(dl, x, y, x + tw, y + th,
            is_selected and accent or 0xFFFFFF88, 4, 0, is_selected and 2 or 1)
    end
end
-- Picking a folder, lifted out of the button that used to be the only way to do it: the
-- image grid needs the very same thing to happen when a tile is clicked.
function tkmb_ui.select_location(i, location)
    file_location.selected_location_index = i
    file_location.current_location = location
    if file_location.search_all then
        file_location.search_all = false
        if file_location.prev_flat_view ~= nil then
            file_location.flat_view = file_location.prev_flat_view
            file_location.prev_flat_view = nil
        end
    end
    clear_file_selection()

    if search_filter.last_sort_column >= 0 then
        search_filter.remembered_sort_column = search_filter.last_sort_column
        search_filter.remembered_sort_direction = search_filter.last_sort_direction
    end

    if file_location.flat_view then
        local flat = get_flat_file_list(location)
        if not flat or #flat == 0 then
            refresh_file_cache(location)
            flat = get_flat_file_list(location)
        end
        presort_flat_files(flat)
        if not file_location.current_files or #file_location.current_files == 0 then
            file_location.current_files = read_directory_recursive(location, false)
        end
    else
        tree_cache.cache = {} 
        file_location.current_files = read_directory_recursive(location, false)
        search_filter.cached_location = ""
        search_filter.cached_flat_files = {}
        cached_metadata = {}
        category_cache = tkmb_catfix.fresh()
        cached_cat_counts = {}
        cached_cat_counts_loc = ""
        cached_cat_filter = {}
        cached_cat_filter_key = ""
    end

    file_location.last_folder_location = location
    file_location.last_folder_index = i

    save_options()
end

function tkmb_ui.reveal_in_tree(file_path)
    if not file_path or file_path == "" then return end
    local target = file_path:lower():gsub("\\", "/")
    local best_index, best_length = nil, 0
    for i, location in ipairs(file_location.locations) do
        local root = location:lower():gsub("\\", "/"):gsub("/+$", "")
        if target:sub(1, #root + 1) == root .. "/" and #root > best_length then
            best_index = i
            best_length = #root
        end
    end
    if not best_index then return end

    ui.current_view_mode = "folders"
    file_location.flat_view = false
    file_location.saved_folder_flat_view = false
    ui_settings.compact_view = false
    ui_settings.group_by_folder = false
    search_filter.search_term = ""
    search_filter.filtered_files = {}
    ui.reveal_tree_file = file_path
    tkmb_ui.select_location(best_index, file_location.locations[best_index])
end

-- The two layout drivers. Every region is drawn by the same tkmb_ui.draw_* function
-- in both; all that differs is the order and what they are nested in.
function tkmb_ui.layout_classic()
    local window_width = r.ImGui_GetContentRegionAvail(ctx)
    -- Never narrower than the transport needs; draw_transport measures that
    -- every frame, since it depends on the fonts and the Auto Key label.
    local min_left_panel = math.max(190, ui.transport_min_w or 0)
    local max_left_panel = math.max(min_left_panel, window_width - 200)
    local left_panel_width = math.max(min_left_panel, math.min(ui.left_panel_width or 200, max_left_panel))
    local right_panel_width = math.max(100, window_width - left_panel_width - 10)
    if r.ImGui_BeginChild(ctx, "LeftControlPanel", left_panel_width, 0, r.ImGui_WindowFlags_None()) then
        local _th = ui.transport_h or 140
        local LEFT_FOOTER_H = ui.show_oscilloscope and (120 + _th) or _th
        tkmb_ui.draw_view_tabs(left_panel_width)
        if ui_settings.hide_scrollbar then
            r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_ScrollbarSize(), 0)
        end
        if r.ImGui_BeginChild(ctx, "LeftPanelContent", 0, -LEFT_FOOTER_H) then
            tkmb_ui.draw_nav_pane()
        end
        r.ImGui_EndChild(ctx)
        if ui_settings.hide_scrollbar then
            r.ImGui_PopStyleVar(ctx, 1)
        end
        tkmb_ui.draw_oscilloscope()
        do
            local _cur_y = r.ImGui_GetCursorPosY(ctx)
            local _, _avail_y = r.ImGui_GetContentRegionAvail(ctx)
            local _target_y = _cur_y + _avail_y - _th
            r.ImGui_SetCursorPosY(ctx, _target_y)
        end
        tkmb_ui.draw_transport()
    end
    r.ImGui_EndChild(ctx)
    r.ImGui_SameLine(ctx)
    local div_w = 6
    local _, div_h = r.ImGui_GetContentRegionAvail(ctx)
    local x, y = r.ImGui_GetCursorScreenPos(ctx)
    r.ImGui_InvisibleButton(ctx, "##left_divider", div_w, div_h)
    local div_hovered = r.ImGui_IsItemHovered(ctx)
    local div_active = r.ImGui_IsItemActive(ctx)
    if div_hovered or div_active then
        r.ImGui_SetMouseCursor(ctx, r.ImGui_MouseCursor_ResizeEW())
    end
    local draw_list = r.ImGui_GetWindowDrawList(ctx)
    local div_col = div_active and 0xFFFFFFAA or (div_hovered and 0xFFFFFF66 or 0x606060FF)
    r.ImGui_DrawList_AddLine(draw_list, x + div_w * 0.5, y, x + div_w * 0.5, y + div_h, div_col, 1)
    if div_active then
        ui.is_dragging_left_divider = true
        local dx = r.ImGui_GetMouseDelta(ctx)
        if dx ~= 0 then
            ui.left_panel_width = math.max(min_left_panel, math.min((ui.left_panel_width or 200) + dx, max_left_panel))
        end
    elseif ui.is_dragging_left_divider then
        ui.is_dragging_left_divider = false
        save_options()
    end
    r.ImGui_SameLine(ctx)
    if r.ImGui_BeginChild(ctx, "RightFileBrowserPanel", right_panel_width - 5, 0) then
        local divider_h = 5
        local _, item_sp_y = r.ImGui_GetStyleVar(ctx, r.ImGui_StyleVar_ItemSpacing())
        local _, frame_pad_y = r.ImGui_GetStyleVar(ctx, r.ImGui_StyleVar_FramePadding())
        local _, win_pad_y = r.ImGui_GetStyleVar(ctx, r.ImGui_StyleVar_WindowPadding())
        local footer_extra_h = math.ceil(item_sp_y + frame_pad_y + (win_pad_y * 0.5) + 2)
        local FOOTER_H = ui.waveform_preview_height + divider_h + footer_extra_h
        if not ui_settings.show_waveform_panel then FOOTER_H = 0 end
        tkmb_ui.draw_topbar()
        if ui.current_view_mode ~= "settings" and ui.current_view_mode ~= "shortcuts" then
            r.ImGui_Separator(ctx)
        end
        local rp_flags = 0
        if ui_settings.hide_scrollbar then
            rp_flags = r.ImGui_WindowFlags_NoScrollbar()
        end
        if r.ImGui_BeginChild(ctx, "RightPanelContent", 0, -FOOTER_H, 0, rp_flags) then
            tkmb_ui.draw_main_content()
            r.ImGui_EndChild(ctx)
        end
        if ui_settings.show_waveform_panel then
            tkmb_ui.draw_waveform(divider_h)
        end
        r.ImGui_EndChild(ctx)
    end
end

-- Both splitters in the strip come through here: draws the handle, and returns this
-- frame's vertical drag (nil while it is not being dragged) for the caller to apply to
-- whichever height it owns. Releasing saves. The waveform keeps its own divider because
-- that one is shared with the classic layout.
function tkmb_ui.strip_splitter(id, thickness)
    local w = r.ImGui_GetContentRegionAvail(ctx)
    local x, y = r.ImGui_GetCursorScreenPos(ctx)
    r.ImGui_InvisibleButton(ctx, id, w, thickness)
    local hovered = r.ImGui_IsItemHovered(ctx)
    local active = r.ImGui_IsItemActive(ctx)
    if hovered or active then
        r.ImGui_SetMouseCursor(ctx, r.ImGui_MouseCursor_ResizeNS())
    end
    local col = active and 0xFFFFFFAA or (hovered and 0xFFFFFF66 or 0xFFFFFF22)
    r.ImGui_DrawList_AddLine(r.ImGui_GetWindowDrawList(ctx), x + 4, y + 2, x + w - 4, y + 2, col, 1)
    if active then
        ui.strip_dragging = id
        local _, dy = r.ImGui_GetMouseDelta(ctx)
        return dy
    elseif ui.strip_dragging == id then
        ui.strip_dragging = nil
        save_options()
    end
    return nil
end

-- The strip: one column, so every region has to be fitted into the height there is. The
-- stored heights are wishes, not commitments - when they do not all fit, the folder pane
-- gives way first (down to nothing), then the scope, then the waveform, so the file list
-- keeps a usable minimum and the transport is always on screen. Nothing overwrites a wish,
-- so shrinking one region hands the others their full height back.
function tkmb_ui.layout_strip()
    local divider_h = 5
    local MIN_LIST_H = 60
    local TRANSPORT_H = ui.transport_h or 140
    local _, item_sp_y = r.ImGui_GetStyleVar(ctx, r.ImGui_StyleVar_ItemSpacing())
    local _, frame_pad_y = r.ImGui_GetStyleVar(ctx, r.ImGui_StyleVar_FramePadding())
    local _, win_pad_y = r.ImGui_GetStyleVar(ctx, r.ImGui_StyleVar_WindowPadding())

    tkmb_ui.draw_topbar()

    -- Settings and the shortcuts sheet replace the file list, and the folder pane has
    -- nothing to draw for either of them. Beside a settings page that is a narrow empty
    -- column you hardly notice; stacked above one it is a large empty band, so the tabs
    -- and the pane step aside entirely. The gear in the topbar toggles back out.
    local show_nav = ui.current_view_mode ~= "settings" and ui.current_view_mode ~= "shortcuts"
    if show_nav then
        tkmb_ui.draw_view_tabs(r.ImGui_GetContentRegionAvail(ctx))
    end

    -- Padding each region carries besides its own height: the waveform its divider, the
    -- scope its separator and filename bar, the folder pane its divider.
    local show_wave = ui_settings.show_waveform_panel
    local wave_extra = show_wave and (divider_h + math.ceil(item_sp_y + frame_pad_y + (win_pad_y * 0.5) + 2)) or 0
    local osc_extra = 0
    if ui.show_oscilloscope then
        osc_extra = select(2, r.ImGui_CalcTextSize(ctx, "X")) + 4 + (item_sp_y * 4) + divider_h
    end
    local nav_extra = show_nav and (divider_h + item_sp_y) or 0

    local _, avail = r.ImGui_GetContentRegionAvail(ctx)
    local budget = avail - TRANSPORT_H - MIN_LIST_H - nav_extra - wave_extra - osc_extra
    local nav_h = show_nav and math.max(0, ui.strip_nav_height or 160) or 0
    local wave_h = show_wave and math.max(40, ui.waveform_preview_height) or 0
    local osc_h = ui.show_oscilloscope and math.max(40, ui.strip_osc_height or 110) or 0
    local need = nav_h + wave_h + osc_h
    if need > budget then
        local over = need - budget
        local give = math.min(over, nav_h)
        nav_h, over = nav_h - give, over - give
        if over > 0 and osc_h > 0 then
            give = math.min(over, osc_h - 40)
            osc_h, over = osc_h - give, over - give
        end
        if over > 0 and wave_h > 0 then
            give = math.min(over, wave_h - 40)
            wave_h, over = wave_h - give, over - give
        end
    end
    -- Whatever nobody needed is where the waveform divider may still grow into.
    local wave_cap = wave_h + math.max(0, budget - need)

    if show_nav then
        if nav_h > 0 then
            if ui_settings.hide_scrollbar then
                r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_ScrollbarSize(), 0)
            end
            if r.ImGui_BeginChild(ctx, "StripNavPane", 0, nav_h) then
                tkmb_ui.draw_nav_pane()
            end
            r.ImGui_EndChild(ctx)
            if ui_settings.hide_scrollbar then
                r.ImGui_PopStyleVar(ctx, 1)
            end
        end

        -- Doubles as the separator between the pane and the list. Dragging works from the
        -- height on screen rather than the stored one, so when the budget has already
        -- squeezed the pane it simply stops growing instead of banking invisible height.
        -- Dragged all the way up the pane collapses; the handle stays, so it can be
        -- pulled back open.
        local nav_dy = tkmb_ui.strip_splitter("##strip_nav_divider", divider_h)
        if nav_dy and nav_dy ~= 0 then
            ui.strip_nav_height = math.max(0, math.min(600, nav_h + nav_dy))
        end
    end

    local rp_flags = 0
    if ui_settings.hide_scrollbar then
        rp_flags = r.ImGui_WindowFlags_NoScrollbar()
    end
    local below_list = TRANSPORT_H + wave_h + wave_extra + osc_h + osc_extra
    local _, avail_now = r.ImGui_GetContentRegionAvail(ctx)
    -- MIN_LIST_H is what the budget above protects: this floor only bites in a window
    -- too short even for the minimums, where giving the list away is better than
    -- pushing the transport off the bottom. Never 0 - BeginChild reads that as 'fill'.
    local list_h = math.max(1, avail_now - below_list)
    if r.ImGui_BeginChild(ctx, "RightPanelContent", 0, list_h, 0, rp_flags) then
        tkmb_ui.draw_main_content()
        r.ImGui_EndChild(ctx)
    end

    if show_wave then
        tkmb_ui.draw_waveform(divider_h, wave_cap)
    end
    if ui.show_oscilloscope then
        -- Above the scope, so dragging up makes it taller - the same direction as the
        -- waveform divider. It stands in for the separator the scope draws for itself in
        -- the classic layout, which is why that one is suppressed here.
        local osc_dy = tkmb_ui.strip_splitter("##strip_osc_divider", divider_h)
        if osc_dy and osc_dy ~= 0 then
            ui.strip_osc_height = math.max(40, math.min(400, osc_h - osc_dy))
        end
    end
    tkmb_ui.draw_oscilloscope(osc_h, true)
    -- Never pins upwards: in a window too short even for the minimums the rows below run
    -- off the edge, as they do in the classic layout, rather than overlapping each other.
    do
        local _cur_y = r.ImGui_GetCursorPosY(ctx)
        local _, _avail_y = r.ImGui_GetContentRegionAvail(ctx)
        local _target_y = _cur_y + _avail_y - TRANSPORT_H
        if _target_y > _cur_y then
            r.ImGui_SetCursorPosY(ctx, _target_y)
        end
    end
    tkmb_ui.draw_transport()
end

function loop()
    if ui.pending_view_mode then
        ui.current_view_mode = ui.pending_view_mode
        ui.pending_view_mode = nil
        save_options()
    end
    -- Rescaling a cover decodes the whole image, so the grid builds a couple per frame
    -- and lets the rest fill in over the next few rather than stalling on the frame
    -- that first shows them.
    tkmb_thumb.budget = 2
    process_lufs_analysis_queue()
    tkmb_peaks.process()
    tkmb_norm.tick()
    tkmb_sel.frame()
    if not r.ImGui_ValidatePtr(ctx, 'ImGui_Context*') then
        ctx = r.ImGui_CreateContext('TK Media Browser')
        tkmb_no_keyboard_nav(ctx)
        normal_font = r.ImGui_CreateFont('sans-serif', font_size)
        r.ImGui_Attach(ctx, normal_font)
    end
    local video_open = is_video_window_open()
    if not playback.speed_manually_changed and playback.use_original_speed ~= video_open then
        playback.use_original_speed = video_open
        save_options()
    end
    
    sync_transport_with_preview()
    
    r.ImGui_PushFont(ctx, normal_font, font_size)
    reaper.ImGui_SetNextWindowBgAlpha(ctx, 0.9)
    local window_height = calculate_window_height()
    local has_files = (file_location.current_files and #file_location.current_files > 0) or (file_location.flat_view and search_filter.cached_flat_files and #search_filter.cached_flat_files > 0)
    if has_files then
        if file_location.flat_view then
            -- Same list the table will draw, worked out the same way. This runs
            -- at the top of the frame and the file count is read further down,
            -- while the table is drawn afterwards, so without it the count
            -- reported the list before the filters touched it. The table asks
            -- for the same thing a moment later and lands on these cached
            -- results.
            local files_to_use = tkmb_display.list(search_filter.sorted_files, search_filter.filtered_files)
            if #files_to_use == 0 then files_to_use = search_filter.cached_flat_files end
            files_to_use = tkmb_shape.filter(files_to_use)
            -- The Collections filter too, as the table does. Without it the arrow
            -- keys walked the whole location while the table showed one collection,
            -- so past its last file they carried on through the source folder.
            files_to_use = tkmb_tags.filter(files_to_use)
            -- The copy is only made again when the list itself changed. Making it
            -- every frame cost about 19 ms on a 15,000 file location, which on its
            -- own kept the browser under 60 frames a second.
            local vis_key = tostring(files_to_use) .. "\0" .. #files_to_use
            if tkmb_search.vis_key ~= vis_key or not tkmb_search.vis_list then
                local vis = {}
                for i = 1, #files_to_use do
                    local file = files_to_use[i]
                    if file and not file.is_dir then
                        vis[#vis + 1] = {
                            name = file.name,
                            path = file.full_path,
                            full_path = file.full_path,
                            parent_folder = file.parent_folder
                        }
                    end
                end
                tkmb_search.vis_key, tkmb_search.vis_list = vis_key, vis
            end
            ui.visible_files = tkmb_search.vis_list
        elseif not (ui_settings.flatten_search_results and search_filter.search_term ~= ""
                and ui.current_view_mode ~= "collections" and ui.current_view_mode ~= "auto")
            and tkmb_sel.last_tree and #tkmb_sel.last_tree > 0 then
            -- Tree view: the files the tree drew last frame, in the order it drew
            -- them. Built from the folder data instead, the list also held the files
            -- of folders that had been opened once and closed again, so the arrow
            -- keys walked into folders you could not see.
            local rows = tkmb_sel.last_tree
            local tree_key = #rows .. "\0" .. rows[1] .. "\0" .. rows[#rows] .. "\0" .. rows[math.ceil(#rows / 2)]
            if ui.tree_vis_key ~= tree_key or not ui.tree_vis_list then
                local vis = {}
                for i = 1, #rows do
                    local file_path = rows[i]
                    vis[i] = {
                        name = file_path:match("([^/\\]+)$") or file_path,
                        path = file_path,
                        full_path = file_path,
                        parent_folder = file_path:match("([^/\\]+)[/\\]+[^/\\]+$") or ""
                    }
                end
                ui.tree_vis_key, ui.tree_vis_list = tree_key, vis
            end
            ui.visible_files = ui.tree_vis_list
        else
            ui.visible_files = build_visible_files_list(file_location.current_files, file_location.current_location)
            if search_filter.sorted_files and #search_filter.sorted_files > 0 then
                local order = {}
                for i = 1, #search_filter.sorted_files do
                    local sf = search_filter.sorted_files[i]
                    if sf and sf.full_path then order[sf.full_path] = i end
                end
                table.sort(ui.visible_files, function(a, b)
                    local pa = a.full_path or a.path
                    local pb = b.full_path or b.path
                    local oa = order[pa]
                    local ob = order[pb]
                    if oa and ob then return oa < ob end
                    if oa then return true end
                    if ob then return false end
                    return false
                end)
            end
        end
        local found = false
        local current_path = playback.current_playing_file
        for i, file in ipairs(ui.visible_files) do
            local file_path = file.full_path or file.path
            if current_path ~= "" and file_path == current_path then
                ui.selected_index = i
                playback.selected_file = file.name
                found = true
                break
            elseif current_path == "" and file.name == playback.selected_file then
                ui.selected_index = i
                found = true
                break
            end
        end
        if not found and #ui.visible_files > 0 then
            ui.selected_index = 1
            playback.selected_file = ui.visible_files[1].name
        end
    end
    local sync_reference_path = get_reference_file_path()
    if playback.pending_sync_refresh then
        if not refresh_effective_playrate(sync_reference_path) then
            playback.pending_sync_refresh = true
        end
    elseif not playback.use_original_speed then
        if sync_reference_path and sync_reference_path ~= playback.last_sync_reference then
            refresh_effective_playrate(sync_reference_path)
        end
    elseif playback.use_original_speed and playback.last_sync_reference then
        playback.last_sync_reference = nil
    end
    if ui.remember_window_position and not ui.position_applied then
        r.ImGui_SetNextWindowPos(ctx, ui.window_x, ui.window_y, r.ImGui_Cond_FirstUseEver())
        ui.position_applied = true
    end
    if not ui.was_docked then
        if ui_settings.strip_layout then
            r.ImGui_SetNextWindowSizeConstraints(ctx, 320, 300, 9999, 9999)
        else
            r.ImGui_SetNextWindowSizeConstraints(ctx, 650, 400, 9999, 9999)
        end
    end
    r.ImGui_SetNextWindowSize(ctx, 650, 400, r.ImGui_Cond_FirstUseEver())
    
    tkmb_tk.apply()
    r.ImGui_SetNextWindowBgAlpha(ctx, ui_settings.window_opacity)
    
    local window_bg_color = tkmb_tk.grey(ui_settings.window_bg_brightness, ui_settings.window_opacity)
    
    local child_bg_color = tkmb_tk.grey(ui_settings.window_bg_brightness, 0.0)
    
    local main_window_padding_x, main_window_padding_y = r.ImGui_GetStyleVar(ctx, r.ImGui_StyleVar_WindowPadding())
    if ui.was_docked then
        main_window_padding_x = 0
    end
    r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowRounding(), 8)
    r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowPadding(), main_window_padding_x, main_window_padding_y)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_WindowBg(), window_bg_color)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ChildBg(), child_bg_color)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_PopupBg(), window_bg_color)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), tkmb_tk.grey(ui_settings.text_brightness, 1.0))
    
    local visible, open = r.ImGui_Begin(ctx, 'TK Media Browser', true,
    r.ImGui_WindowFlags_NoTitleBar() | r.ImGui_WindowFlags_NoScrollbar() | r.ImGui_WindowFlags_NoScrollWithMouse())
    
    if visible then
        ui.was_docked = r.ImGui_IsWindowDocked(ctx)
        
        local _wrx, _wry = r.ImGui_GetWindowPos(ctx)
        local _wrw, _wrh = r.ImGui_GetWindowSize(ctx)
        insert_state.win_rect = { x = _wrx, y = _wry, w = _wrw, h = _wrh }
        
        -- Keys typed while the settings window has focus belong to it: Escape
        -- closes that window, not the browser, and the arrows do not walk the list.
        if r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_Escape()) and not tkmb_setwin.focused then
            open = false
        end
        if not tkmb_setwin.focused and not r.ImGui_IsPopupOpen(ctx, '', r.ImGui_PopupFlags_AnyPopupId()) then
            handle_keyboard_navigation()
        end
        if ui.remember_window_position and not r.ImGui_IsWindowDocked(ctx) then
            local new_x, new_y = r.ImGui_GetWindowPos(ctx)
            if math.abs(new_x - ui.window_x) > 1 or math.abs(new_y - ui.window_y) > 1 then
                ui.window_x = new_x
                ui.window_y = new_y
                local current_time = r.time_precise()
                if current_time - ui.last_move_time > 0.5 then
                    save_options()
                    ui.last_move_time = current_time
                end
            end
        end
        if ui_settings.strip_layout then
            tkmb_ui.layout_strip()
        else
            tkmb_ui.layout_classic()
        end
        if ui.request_close then ui.request_close = nil; open = false end
        
        r.ImGui_End(ctx)
    end
    tkmb_setwin.draw()
    
    if cache_mgmt.scan_message ~= "" then
        local viewport = r.ImGui_GetMainViewport(ctx)
        local viewport_center_x, viewport_center_y = r.ImGui_Viewport_GetCenter(viewport)
        r.ImGui_SetNextWindowPos(ctx, viewport_center_x, viewport_center_y, r.ImGui_Cond_Always(), 0.5, 0.5)
        
        r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowRounding(), 8)
        r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowPadding(), 20, 15)
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_WindowBg(), 0x000000E6)
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Border(), 0x404040FF)
        
        local flags = r.ImGui_WindowFlags_NoTitleBar() | r.ImGui_WindowFlags_NoResize() | 
                     r.ImGui_WindowFlags_NoMove() | r.ImGui_WindowFlags_NoScrollbar() |
                     r.ImGui_WindowFlags_NoScrollWithMouse() | r.ImGui_WindowFlags_AlwaysAutoResize()
        
        local notif_visible = r.ImGui_Begin(ctx, "##CacheNotification", true, flags)
        if notif_visible then
            local message_color = cache_mgmt.scan_message:match("up%-to%-date") and 0x00FF00FF or 
                                 (cache_mgmt.scan_message:match("new") or cache_mgmt.scan_message:match("modified") or cache_mgmt.scan_message:match("removed")) and 0x00AAFFFF or 
                                 0xFFFFFFFF
            
            r.ImGui_PushFont(ctx, normal_font, 11)
            r.ImGui_TextColored(ctx, message_color, cache_mgmt.scan_message)
            r.ImGui_PopFont(ctx)
            r.ImGui_End(ctx)
        end
        
        r.ImGui_PopStyleColor(ctx, 2)
        r.ImGui_PopStyleVar(ctx, 2)
        
        if cache_mgmt.message_timer and os.time() - cache_mgmt.message_timer > 3 then
            cache_mgmt.scan_message = ""
            cache_mgmt.message_timer = nil
        end
    end
    
    draw_progress_window()
    monitor_transport_state()
    
    r.ImGui_PopStyleColor(ctx, 4)
    r.ImGui_PopStyleVar(ctx, 2)
    
    if playback.playing_preview and not playback.is_paused and waveform.monitor_sel_start and waveform.monitor_sel_end and math.abs(waveform.monitor_sel_end - waveform.monitor_sel_start) > 0.01 and not playback.loop_play then
        local ok, pos = r.CF_Preview_GetValue(playback.playing_preview, "D_POSITION")
        if ok and pos >= waveform.monitor_sel_end then
            if playback.auto_progress then
                try_auto_advance()
            else
                stop_playback(false)
            end
        end
    elseif playback.playing_preview and not playback.is_paused and waveform.monitor_sel_start and waveform.monitor_sel_end and math.abs(waveform.monitor_sel_end - waveform.monitor_sel_start) > 0.01 and playback.loop_play then
        local ok, pos = r.CF_Preview_GetValue(playback.playing_preview, "D_POSITION")
        if ok and pos >= waveform.monitor_sel_end then
            r.CF_Preview_SetValue(playback.playing_preview, "D_POSITION", waveform.monitor_sel_start)
            playback.prev_play_cursor = waveform.monitor_sel_start
        end
    elseif playback.playing_preview and not playback.is_paused and not playback.loop_play and playback.auto_progress then
        local ok_pos, pos = r.CF_Preview_GetValue(playback.playing_preview, "D_POSITION")
        local ok_len, len = r.CF_Preview_GetValue(playback.playing_preview, "D_LENGTH")
        if ok_pos and ok_len and len > 0 and pos >= len - 0.05 then
            try_auto_advance()
        end
    end
    if (playback.is_video_playback or playback.is_midi_playback) and not playback.is_paused and playback.auto_progress and not playback.loop_play then
        local reaper_state = r.GetPlayState()
        if reaper_state == 0 and playback.video_preview_item then
            try_auto_advance()
        end
    end
    process_pending_auto_advance()
    draw_rename_folder_popup()

    if ui.image_viewer_open and ui.image_viewer_path ~= "" then
        if not ui.image_viewer_img or ui.image_viewer_img_path ~= ui.image_viewer_path then
            if ui.image_viewer_img then
                ui.image_viewer_img = nil
            end
            -- ImGui_CreateImage raises on a format it cannot decode - a hard error that
            -- takes the whole script down, not a nil return. Anything the file list is
            -- willing to show can end up here, so the failure has to be caught and turned
            -- into a message in the viewer instead.
            local ok_img, img = false, nil
            if tkmb_thumb.can_display(ui.image_viewer_path) then
                ok_img, img = pcall(r.ImGui_CreateImage, ui.image_viewer_path)
            end
            if ok_img and img then
                ui.image_viewer_img = img
                pcall(r.ImGui_Attach, ctx, img)
                ui.image_viewer_img_path = ui.image_viewer_path
                ui.image_viewer_error = nil
            else
                ui.image_viewer_img = nil
                ui.image_viewer_img_path = ui.image_viewer_path
                ui.image_viewer_error = "This image format cannot be displayed."
            end
        end

        local viewer_flags = r.ImGui_WindowFlags_NoCollapse() | r.ImGui_WindowFlags_NoDocking()
        local fname = ui.image_viewer_path:match("([^/\\]+)$") or "Image"
        r.ImGui_SetNextWindowSize(ctx, 800, 600, r.ImGui_Cond_FirstUseEver())
        local v_visible, v_open = r.ImGui_Begin(ctx, fname .. "###image_viewer", true, viewer_flags)
        if v_visible then
            if ui.image_viewer_img then
                local avail_w, avail_h = r.ImGui_GetContentRegionAvail(ctx)
                local ok_size, img_w, img_h = pcall(r.ImGui_Image_GetSize, ui.image_viewer_img)
                if not ok_size then img_w, img_h = 0, 0 end
                if img_w > 0 and img_h > 0 then
                    local img_aspect = img_w / img_h
                    local view_aspect = avail_w / avail_h
                    local dw, dh
                    if img_aspect > view_aspect then
                        dw = avail_w
                        dh = avail_w / img_aspect
                    else
                        dh = avail_h
                        dw = avail_h * img_aspect
                    end
                    local ox = (avail_w - dw) / 2
                    if ox > 0 then r.ImGui_SetCursorPosX(ctx, r.ImGui_GetCursorPosX(ctx) + ox) end
                    local oy = (avail_h - dh) / 2
                    if oy > 0 then r.ImGui_SetCursorPosY(ctx, r.ImGui_GetCursorPosY(ctx) + oy) end
                    if not pcall(r.ImGui_Image, ctx, ui.image_viewer_img, dw, dh) then
                        ui.image_viewer_img = nil
                        ui.image_viewer_error = "This image could not be drawn."
                    end
                else
                    r.ImGui_Text(ctx, "Afbeelding wordt geladen...")
                end
            else
                r.ImGui_Text(ctx, ui.image_viewer_error or "Kan afbeelding niet laden.")
                r.ImGui_TextDisabled(ctx, ui.image_viewer_path)
            end
            r.ImGui_End(ctx)
        end
        if not v_open then
            ui.image_viewer_open = false
            ui.image_viewer_path = ""
            ui.image_viewer_img = nil
            ui.image_viewer_img_path = nil
            ui.image_viewer_error = nil
        end
    end

    if ui.missing_ext_open then
        r.ImGui_SetNextWindowSize(ctx, 440, 0, r.ImGui_Cond_Appearing())
        local me_visible, me_open = r.ImGui_Begin(ctx, "Missing extension###tk_mb_missing_ext", true, r.ImGui_WindowFlags_NoCollapse() | r.ImGui_WindowFlags_NoDocking() | r.ImGui_WindowFlags_AlwaysAutoResize())
        if me_visible then
            r.ImGui_TextColored(ctx, 0xFFB454FF, "TK Native Helper is not installed")
            r.ImGui_Separator(ctx)
            r.ImGui_TextWrapped(ctx, "Drag-and-drop of samples straight onto external plugin windows is disabled.")
            r.ImGui_Dummy(ctx, 1, 6)
            r.ImGui_TextWrapped(ctx, "Install 'reaper_tk_native_helper' via ReaPack (Extensions category) and restart REAPER to enable it.")
            r.ImGui_Dummy(ctx, 1, 6)
            r.ImGui_Separator(ctx)
            local me_changed, me_dont = r.ImGui_Checkbox(ctx, "Don't show this again", ui.missing_ext_dismiss == true)
            if me_changed then ui.missing_ext_dismiss = me_dont end
            if r.ImGui_Button(ctx, "Close", 120, 0) then
                if ui.missing_ext_dismiss then
                    r.SetExtState("TK_MEDIA_BROWSER", "missing_ext_dismissed", "1", true)
                end
                ui.missing_ext_open = false
            end
            r.ImGui_End(ctx)
        end
        if not me_open then ui.missing_ext_open = false end
    end

    tkmb_sel.share()
    r.ImGui_PopFont(ctx)
    handle_reaper_drop()
    if not ui_settings.pass_keys_to_reaper then
        r.ImGui_SetNextFrameWantCaptureKeyboard(ctx, true)
    end
    if open then
        r.defer(loop)
    else
        on_exit()
    end
end
function exit_script()
    save_options()
    save_browser_position()
    tkmb_spectral_store_save()
    on_exit()
end
r.atexit(exit_script)
load_locations()

if not r.TK_StartFileDrag and r.GetExtState("TK_MEDIA_BROWSER", "missing_ext_dismissed") ~= "1" then
    ui.missing_ext_open = true
end

local startup_deferred_load = false

if ui.current_view_mode ~= "collections" and file_location.remember_last_location and file_location.selected_location_index > 0 then
    if ui.current_view_mode == "auto" and ui.auto_source_location ~= "" then
        file_location.current_location = ui.auto_source_location
        file_location.selected_location_index = ui.auto_source_index
    end
    if file_location.selected_location_index >= 1 and file_location.selected_location_index <= #file_location.locations then
        file_location.current_location = file_location.locations[file_location.selected_location_index]
    else
        file_location.selected_location_index = 1
        file_location.current_location = file_location.locations[1] or ""
    end
    startup_deferred_load = true
end

if startup_deferred_load and file_location.current_location ~= "" then
    if file_location.flat_view or ui.current_view_mode == "auto" then
        if ui.current_view_mode == "auto" then
            file_location.flat_view = true
        end
        local flat = get_flat_file_list(file_location.current_location)
        presort_flat_files(flat)
        search_filter.cached_flat_files = flat
        search_filter.cached_location = file_location.current_location
    else
        local success, files = pcall(read_directory_recursive, file_location.current_location)
        if success and files then
            file_location.current_files = files
        else
            file_location.selected_location_index = 1
            file_location.current_location = file_location.locations[1] or ""
            if file_location.current_location ~= "" then
                file_location.current_files = read_directory_recursive(file_location.current_location, false)
            end
        end
    end
end

check_numa_player_installed()
load_browser_position()

r.defer(loop)





































