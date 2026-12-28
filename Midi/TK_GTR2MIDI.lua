-- @description TK GTR2MIDI
-- @author TouristKiller
-- @version 1.6.1
-- @changelog
--[[
1.6.1
+   Fixed: docking or undocking the main window, Settings, Articulations or the Custom Tuning Editor could stop the script with "ImGui_End: Calling End() too many times!".
1.6.0
+   New: picking patterns. The RHYTHM list has two tabs now, Strum and Picking: ten ready-made patterns (broken chords, fingerstyle, Travis, waltz and 6/8) that follow your chord, in Chord mode (STRUM = Pattern) and in Progression mode, for the whole progression or for one slot. (Requested on the forum)
+   New: the picking editor in the RHYTHM panel. One row per finger and one for each bass string, with the string it plays in the chosen chord. Click a cell for a pluck, an accent or nothing; right-click clears it. A pluck rings until its string is plucked again or the chord changes. Save keeps your own patterns next to your strum patterns.
+   New: Progression mode fits a Full HD screen with everything open. When the progression, the rhythm and the chord editor are too high for your screen together, the chord editor moves beside the progression. The button on its line puts it below or beside yourself, and Settings has Auto, Below and Beside.
+   New: see on the neck what you hear. While a chord, a pattern or a progression plays, every string that sounds lights up and fades, open strings too. In Progression mode the neck follows the chord that plays and shifts along when it is higher up; after Stop it shows your own slot again.

1.5.0
+   New: the neck goes up to fret 24. You still see 12 frets at a time, so the dots keep their size, and you shift the part in view: drag the frame on the small neck below it, click there, or use the mouse wheel over the neck. Open strings always stay in view. A chord, voicing or step that is higher up shifts the neck along by itself, and notes out of view get an arrow at that end of the neck. The place you choose is remembered. (Requested on the forum)
+   Fixed: notes above fret 12, after transposing up for instance, were not drawn in Sequence mode and landed beside the neck in Chord mode.

1.4.1
+   Fixed: typing a name and clicking Save did nothing, or saved under the old name; only Enter worked. Both work now, for progressions, sequences, strum patterns and articulation presets.

1.4.0
+   New: add a chord to the progression from Chord mode. The + Progression button on the chord card puts the chord on the neck in a new slot at the end, with its fingers and the length new slots get, and you stay in Chord mode.
+   New: Chord names in Chord mode. Insert chord, with or without a strum pattern, writes the chord's name as a Cue text event, as Insert progression already did. It is the same checkbox in both modes, and it is on by default: untick Chord names at the bottom if you do not want the cues.
+   New: remove a slot without the menu. Alt+click removes the slot under the mouse, Delete removes the selected one (on a Mac Backspace does too). Undo brings it back.
+   New: a compact view of the progression: only the chords, to play and insert, in a small window as wide as the progression. The button with the two arrows at the top of Progression mode opens it. Nothing can be changed there: click a chord to hear it, double-click to insert only that chord. The chord diagrams can be hidden for an even smaller window, and the list loads your saved progressions. The arrows outwards bring the full window back; each view remembers its own place on the screen.
+   Changed: Insert chord gives the item a shorter name, the chord first and then its frets: C (X 3 2 0 1 0). The fingering is no longer in it.
+   Fixed: in Chord mode the strum time sat partly under the Repeat button.

1.3.0
+   New: guitar VST articulations. Strum patterns have two new strokes next to the chuck (X): palm mute (M) and natural harmonic (H). Click a cell to go through let ring, down, up, chuck, palm mute and harmonic.
+   New: the Articulations window (the plectrum button in the top bar) sets how X, M and H reach your guitar VST, each in its own way:
    - Plain: no articulation. X is a short, softer chord, M a short chord, H a normal chord. Works with any instrument.
    - Keyswitch: a key outside the guitar's range, held while the stroke sounds, or Latch: pressed once, with a Back key to the normal sound before the next other stroke.
    - CC: a controller value for the articulation, and one for the normal sound.
    - Velocity: the stroke at a fixed velocity, for VSTs that switch by velocity.
    - Learn takes the key or controller from your MIDI keyboard, also while the track listens to the virtual keyboard, so there is no guessing whether your VST calls a note C0 or C1.
    - Channel (the notes' own or a fixed one) and Send early (ms) count for all three.
    - Presets: save the settings for each guitar VST you use. They are kept in GTR2MIDI_Articulations.txt next to the script; ReaPack never touches that file.
    - Play and Insert both use it. Stop, and the end of a progression, always switch the VST back to its normal sound.

1.2.0
+   New: strum patterns. EVERY is now RHYTHM, a list of strum patterns. Its first five are the old EVERY choices (Once, Every bar, 1/2, 1/4, 1/8): they sound as before, and your EVERY choice carries over. Then Folk, Pop 8ths, Push, Boom-chick, Rock 8ths, Power downs, Offbeat chops, Ska ups, Funk 16ths, Waltz boom-chick (3/4), Ballad 6/8 and Shuffle.
+   New: the RHYTHM panel in Progression mode: click the RHYTHM line under the progression to fold it open. A pattern is one or two bars of cells on a 1/8 or 1/16 grid. Click a cell to go from let ring to down, up and chuck (a short muted hit that also stops the ringing); right-click sets it back to let ring. Under each cell: an accent dot (louder) and the strings it plays: all, the low half or the high half, for boom-chick. Swing goes from straight to a triplet feel. The play button plays the pattern on the selected chord. The meter comes from the project.
+   New: Humanize, in the RHYTHM panel: timing (+/- ms), velocity (+/- %) and strum speed (+/- %) vary a little per stroke, in Insert and Play. Off (0) by default.
+   New: My patterns. Save keeps a pattern under a name in GTR2MIDI_Rhythms.txt next to the script; ReaPack never touches that file. Delete removes it again.
+   New: a pattern per slot. Right-click a slot and choose Rhythm, or tick "Slot N only" in the RHYTHM panel. Each slot shows its pattern in a strip under the chord, in the accent colour when it has its own. Saved progressions keep their patterns.
+   New: Pattern in Chord mode. STRUM has a fourth choice: Insert chord then strums the chosen pattern for its bars, and Play repeats it. The RHYTHM list takes the place of LENGTH, and the RHYTHM panel opens above the output bar.

1.1.0
+   Changed: one chord system. The chord engine is now the only source of voicings: the Engine/Library switch is gone, and everything the voicing library did is now done by My grips, on top of the engine.
+   New: My grips, your own changes on top of the engine, kept per tuning in GTR2MIDI_MyGrips.txt next to the script. ReaPack never touches that file, so updates keep your grips. You never have to edit it by hand:
    - Make default (the star in the VOICING row): the chord starts on that grip everywhere, in the chord builder, the key's chord buttons and the presets. Best still jumps to the engine's pick, and Smooth voicings still chooses the closest grip.
    - Save as my grip: a grip you made on the neck becomes one of that chord's voicings, listed first. Also in the progression slot menu.
    - Name this chord...: a grip the engine cannot name gets a name of your own, with an optional root for key hints and roman numerals. On the chord card, in the VOICING row and in the progression slot menu. The name shows on the card, in the slots, in take names and in chord-name text events.
    - Edit fingers: your own fingering for any grip (the pen in the VOICING row).
+   New: a My chords tab next to Find & build lists your grips in this tuning, with All / Defaults / Own / Named filters and a search field. Click one to load it; right-click to make it the default, rename it, edit its fingers or remove it.
+   New: note names as a setting, C D E or Do Re Mi. It replaces the Do Re Mi voicing library and works everywhere: root buttons, chord card, slots, neck and take names. Find accepts both (Solm7 finds Gm7).
+   New: voicing files you made yourself are imported once. At the first start of 1.1.0 every ChordVoicings_*.txt that did not come with the script is read into My grips; the files are left as they were. Settings > My grips has Import voicing file... for later files and Show the file.
+   New: a light look. Settings > Appearance has Dark, Light and TK Theme (follows TK Theme, light or dark). The neck stays wood in both.
+   Changed: a grip typed or clicked on the neck that has a name now moves the root and type buttons to that chord and lists its voicings, so the arrows in the VOICING row browse on from there. The grip itself stays as you made it.
+   Changed: take names and chord-name text events use the short name from the chord card (Cmaj7 instead of C Maj 7). A long name of your own is shortened on the card; hover it to read it in full.
+   Changed: a grip typed or clicked on the neck gets the engine's fingers when it is one of the engine's voicings for that chord.
+   Removed: ChordVoicings.txt and ChordVoicings_DoReMi.txt are no longer part of the package, and custom tunings no longer create empty voicing files. ReaPack removes the two old files on update; if you edited ChordVoicings.txt itself, copy it under another name first and import it afterwards.

1.0.2
+   New: the chord editor (chord card, chord builder and neck) can be folded away in Progression mode, for a compact window. Click the CHORD EDITOR line under the progression; the choice is remembered.
+   New: insert a single chord from the progression: double-click a slot, or right-click it and choose Insert this chord.
+   Changed: in Progression mode the Insert button now sits in the progression panel, labelled Insert progression.
+   New: 3/4 as a slot length.

1.0.1
+   Fixed: chord names are now written as Cue text events instead of plain Text events. ReaTab Hero (X-Raym) shows cues above the tab, as chord names; a plain Text event was glued to the name of the note under it. The MIDI editor shows them in the text events lane as before.

1.0.0
+   New look: the whole window is redrawn in a modern "Studio" style, with one title bar for the Chord, Sequence and Progression modes, cards for the chord and the sequence, and a newly drawn fretboard. The script ships its own fonts (Barlow Semi Condensed and JetBrains Mono, both under the SIL Open Font Licence) in the GTR2MIDI_Fonts folder, so it looks the same on every system.
+   New: Progression mode. Build a chord progression as slots, each drawn as a chord-box diagram; the chord card and the neck edit the selected slot. Every slot has its own length (1/4 to 4 bars). Drag a slot to move it; right-click it to duplicate, insert an empty slot, clear or remove. Play and Repeat show which slot sounds, and Insert writes the whole progression as one MIDI item, with the chord names as the take name.
+   New: Key and modes. Choose a key in major, minor, Dorian, Phrygian, Lydian, Mixolydian, Locrian, harmonic minor or melodic minor. The key's chords appear as buttons with roman numerals (click adds one, Shift+click replaces the selected slot, 7ths turns them into 7th chords), and every slot shows its numeral. Changing the key can move the chords along to the new key.
+   New: Key hints. Chords and notes outside the key turn orange, the root and type buttons show what fits the key, and the key's notes show as small dots on the neck. In Chord and Sequence mode the key is optional (No key by default), so nothing changes unless you want it.
+   New: 15 ready-made progressions (Pop, Fifties, Canon, 12-bar blues, Andalusian, Dorian vamp and more). A preset keeps your tonic and only sets the scale, so Pop in C minor becomes Pop in C major.
+   New: Note names follow the key: flats in flat keys (Eb - Bb - Cm - Ab), sharps in sharp keys. Without a key the names stay as before.
+   New: Smooth voicings picks for every chord the voicing closest to the one before, so the hand moves as little as possible.
+   New: Strum rhythm "Every": one strum per slot, or a strum every bar, 1/2, 1/4 or 1/8 (1/8 alternates down and up strokes, the up strokes a little softer).
+   New: Chord names can be written as text events in the MIDI item, so they show in the MIDI editor.
+   New: Saved progressions and saved sequences (riffs). They are kept in GTR2MIDI_Progressions.txt and GTR2MIDI_Sequences.txt next to the script; these files are your own and an update never touches them.
+   New: Undo and Redo buttons in the title bar, with a separate history for each mode.
+   New: Live preview. Notes sound while you edit, through the selected track, with their own velocity and an optional strum (down or up, strum time in ms). Play, Repeat and Stop buttons for chords, sequences and progressions.
+   New: Rests in sequences (the token R, or the Rest button), and the playing step lights up during playback.
+   New: The current sequence and its note length are kept after closing the script, until you clear them.
+   Chord engine: the voicings are now tuned against the grips chord charts teach (the open form where one exists, otherwise a small form or an E- or A-shape barre). Power chords have their own scoring, with the root on the bass strings.
+   Chord library: fixed wrong voicings (Bm, D, E, F, Caug, GMaj7, F9 and several EMaj7 variants), removed a duplicate E7 line that renamed the standard E7, and removed stray test text.
+   Chords clicked on the neck now get a real name from their notes instead of "(?)".
+   Changed: with per-string MIDI channels, Chord mode now counts from the highest string (high E = channel 1), the same as Sequence mode and most guitar-MIDI setups. This reverses the channel order for existing Chord mode users.
+   Changed: the sequence neck shows the high string on top; the grey colour and rounding sliders are replaced by an accent colour with opacity; the chord-card transpose follows the Semi/Whole setting; changing the string count regenerates the voicings; Insert says so when no track is selected.

0.4.1
+   Bugfix: Adding strings no longer repeats the same note (E). New strings now descend in fourths (5 semitones).
+   Bugfix: Tuning presets are no longer overwritten when changing string count.
+   Bugfix: Custom Tuning Editor now also uses correct interval logic for extra strings.
+   UI: Settings window labels translated from Dutch to English.
+   UI: Settings gear button now has a transparent background.
+   UI: Chord info display is now always visible with a new inset LCD-style panel.
+   Visual: Realistic fretboard with wood grain texture and dark rosewood background.
+   Visual: Bone/ivory nut with 3D highlight and shadow.
+   Visual: Silver fret wires (1.5px) instead of white.
+   Visual: String colors now vary by thickness (thin=silver, thick=bronze).
+   Visual: Pearl-colored fret markers with subtle glow effect.
+   Visual: Note dots with shadow, glow ring, and highlight for a pressed-string look.
+   Visual: Open string dots with highlight shine.
+   Visual: Muted string (X) markers with shadow and reddish color.
+   Visual: Softer hover glow on fret positions.

0.4.0
+   NEW: Chord Generator Engine!
    -   Generate voicings dynamically based on formulas and tuning.
    -   Smart Scoring System prioritizing "standard" and "playable" voicings.
    -   "Campfire Chord" logic: Bonus for open strings and open position (frets 0-3).
    -   Smart Finger Logic: Prevents impossible finger crossings and stretches.
    -   Complexity Mode (Settings): Choose between "Simple" (Beginner/Easy) and "Rich" (Advanced/Full) voicings.
+   UI Improvements:
    -   Added +/- buttons for quick chord variation navigation.
    -   Wider dropdowns for better readability.
    -   Best Match highlighting (Green + *) in variation list.
    -   Settings menu updated with Complexity Mode selector.
+   General:
    -   Improved sorting: Best matches first, then by fret position.

0.3.0
+ Lefty view
+ Mirror view
+ Optical string thickness

0.2.9
+   Leftclick on existing fret position will remove it (Chord mode)
+   Rightclick on existing fret position will remove only 1 instance 
    of the position and not all (Sequence mode)

0.2.8
+   Added Lock GUI window button

0.2.6       
+   Persitant settings (Chord, Sequence, Horizontal, XL mode)
+   Removerd Move GUI Window only via logo (this was not practical and gave problems with multi monitor setups)
+   Added highlight for Fret Circels
+   New whay of showing barre chords
+   Bigger click area to select fret positions
+   Small UI Improvements
]]--   
------------------------------------------------------------------------
local r                         = reaper
local ImGui

if r.APIExists('ImGui_GetBuiltinPath') then
    if not r.ImGui_GetBuiltinPath then
        return r.MB('This script requires ReaImGui extension','',0)
    end
    package.path                = r.ImGui_GetBuiltinPath() .. '/?.lua'
    ImGui                       = require 'imgui' '0.9'
else
    return r.MB('This script requires ReaImGui extension 0.9+','',0)
end


-- ImGui initialization
local ctx                       = ImGui.CreateContext('TK_GTR2MIDI')
local font_small                = ImGui.CreateFont('Arial', 12)
local font_large                = ImGui.CreateFont('Arial', 16)
local font                      = font_small 
ImGui.Attach(ctx, font_small)
ImGui.Attach(ctx, font_large)
ImGui.SetConfigVar(ctx, ImGui.ConfigVar_WindowsMoveFromTitleBarOnly, 1)

-- Core variables
local is_pinned                 = false
local is_nomove                 = false
local is_xl_mode                = false
local show_settings_window      = false
local settings_next_pos         = nil
local per_string_channels       = (r.GetExtState("TK_GTR2MIDI","per_string_channels") ~= "false")
local separator                 = package.config:sub(1,1)
local script_path               = debug.getinfo(1,'S').source:match("@(.*)" .. separator)

-- Load Chord Engine
package.path = package.path .. ";" .. script_path .. separator .. "?.lua"
package.loaded["TK_GTR2MIDI_ChordEngine"] = nil -- Force reload to ensure updates are applied
local ChordEngine = require("TK_GTR2MIDI_ChordEngine")

-- Input state
local input_sequence            = ""
local input_chord               = ""
local quick_chord_input         = ""
local selected_duration         = "4"
local selected_string           = 1

-- Musical data
local base_notes                = {64,59,55,50,45,40}
local string_names              = {"E (High)","B","G","D","A","E (Low)"}
local custom_notes              = {64,59,55,50,45,40}
local custom_tuning_name        = ""
local string_thicknesses        = {3.0, 2.5, 2.0, 1.5, 1.0, 0.5}
-- Generator State. Since 1.1.0 the engine is the only source; my grips (GTR2MIDI_MyGrips.txt)
-- sit on top of it, see UI.MyLoad
local use_chord_generator       = true
local gen_root_note             = 0 -- C
local gen_chord_type_idx        = 1 -- Major
local gen_complexity            = "Simple" -- "Simple" or "Rich"
local gen_voicings              = {}
local gen_selected_idx          = 1
local gen_max_results           = tonumber(r.GetExtState("TK_GTR2MIDI", "gen_max_results")) or 50
local note_names_sharp          = {"C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"}

-- UI state
local show_custom_tuning_window = false
local custom_tuning_initialized = false
local chord_fingers             = {}
local chord_board_horizontal    = false
local insert_in_existing        = false
local show_sequence             = false
local show_chord                = true
local status_message            = ""
local status_color              = 0xFFFFFFFF
local status_timer              = 0
local is_left_handed            = false
local is_mirror_mode            = false
local last_window_width_normal  = nil
local last_window_width_xl      = nil
local pending_instant_resize    = false
local UI, Neck                  -- Studio UI tables, filled further down

-- Theme settings (persisted)
local function read_num(key, default)
    local s = r.GetExtState("TK_GTR2MIDI", key)
    local v = tonumber(s)
    return v ~= nil and v or default
end

local ui_window_alpha           = read_num("ui_window_alpha", 1.0)
local ui_window_bg_gray         = read_num("ui_window_bg_gray", 0.00)   -- 0=zwart, 1=wit
local ui_button_gray            = read_num("ui_button_gray",    26/255) -- ~0.10
local ui_dropdown_gray          = read_num("ui_dropdown_gray",  0.20)
local ui_input_gray             = read_num("ui_input_gray",     26/255)
local ui_text_gray              = read_num("ui_text_gray",      0.90)
local ui_window_rounding        = read_num("ui_window_rounding",12.0)
local ui_button_rounding        = read_num("ui_button_rounding", 6.0)

local function clamp01(x)
    if x < 0 then return 0 elseif x > 1 then return 1 else return x end
end

local function shade(gray, delta)
    return clamp01(gray + delta)
end

local function gray_color(gray)
    local g = math.floor(clamp01(gray) * 255 + 0.5)
    return (g << 24) | (g << 16) | (g << 8) | 0xFF
end

local function GetThemeColors()
    return {
        window_bg       = gray_color(ui_window_bg_gray),
        button          = gray_color(ui_button_gray),
        button_hovered  = gray_color(shade(ui_button_gray, 0.12)),
        button_active   = gray_color(shade(ui_button_gray, 0.20)),
        frame_bg        = gray_color(ui_input_gray),
        frame_bg_hovered= gray_color(shade(ui_input_gray, 0.12)),
        frame_bg_active = gray_color(shade(ui_input_gray, 0.20)),
        popup_bg        = gray_color(ui_dropdown_gray),
        text            = gray_color(ui_text_gray),
    }
end

-- Transpose configuration
local transpose_modes           = {
    ["Semi"]                    = 1,
    ["Whole"]                   = 2
}

local selected_transpose_mode   = "Semi"

-- Tuning presets
local tunings                   = {
    ["Standard (EADGBE)"]       = {64,59,55,50,45,40},
    ["Drop D (DADGBE)"]         = {64,59,55,50,45,38},
    ["Open G (DGDGBD)"]         = {62,59,55,50,43,38},
    ["Open D (DADF#AD)"]        = {62,57,54,50,45,38},
    ["DADGAD"]                  = {62,57,55,50,45,38}
}

local builtin_tuning_order      = {"Standard (EADGBE)", "Drop D (DADGBE)", "Open G (DGDGBD)", "Open D (DADF#AD)", "DADGAD"}

-- Tuning names in a fixed order: built-in presets first, then custom tunings A-Z
-- (pairs() gave a different, random order in the dropdown)
local function GetTuningNames()
    local names, seen, custom = {}, {}, {}
    for _, n in ipairs(builtin_tuning_order) do
        if tunings[n] then names[#names + 1] = n; seen[n] = true end
    end
    for n in pairs(tunings) do
        if not seen[n] then custom[#custom + 1] = n end
    end
    table.sort(custom, function(a, b) return a:lower() < b:lower() end)
    for _, n in ipairs(custom) do names[#names + 1] = n end
    return names
end

local selected_tuning           = "Standard (EADGBE)"
base_notes                      = tunings[selected_tuning]

-- Visual styling
local finger_colors             = {
    [1]                         = 0xEF0038FF,
    [2]                         = 0x38B549FF,
    [3]                         = 0x0099DDFF,
    [4]                         = 0xF5811FFF
}

-- Laad opgeslagen instellingen
show_sequence                   = r.GetExtState("TK_GTR2MIDI", "show_sequence") == "true" 
show_chord                      = r.GetExtState("TK_GTR2MIDI", "show_chord") == "true"
chord_board_horizontal          = r.GetExtState("TK_GTR2MIDI", "chord_board_horizontal") == "true"
local is_xl_mode                = r.GetExtState("TK_GTR2MIDI", "is_xl_mode") == "true"
local font                      = is_xl_mode and font_large or font_small
is_left_handed                  = r.GetExtState("TK_GTR2MIDI", "is_left_handed") == "true"
is_mirror_mode                  = r.GetExtState("TK_GTR2MIDI", "is_mirror_mode") == "true"
local num_strings               = tonumber(r.GetExtState("TK_GTR2MIDI", "num_strings")) or 6

local function setNumStrings(n)
    n = tonumber(n) or 6
    if n < 1 then n = 1 elseif n > 16 then n = 16 end
    num_strings = n
    r.SetExtState("TK_GTR2MIDI","num_strings", tostring(n), true)

    local cur = base_notes or {}
    local new = {}
    if #cur >= n then
        for i=1,n do new[i] = cur[i] end
    else
        for i=1,#cur do new[i] = cur[i] end
        for i=#cur+1,n do new[i] = (new[i-1] or 40) - 5 end
    end
    base_notes = new

    local cn = {}
    if custom_notes and #custom_notes > 0 then
        for i=1,math.min(#custom_notes, n) do cn[i] = custom_notes[i] end
        for i=#cn+1,n do cn[i] = (cn[i-1] or 40) - 5 end
    else
        for i=1,n do cn[i] = base_notes[i] or 40 end
    end
    custom_notes = cn

    string_thicknesses = {}
    for i=1,n do
        local t = (i-1)/math.max(1,(n-1))
        string_thicknesses[i] = 3.0 - 2.2*t
    end

    local frets = {}
    for f in (input_chord or ""):gmatch("%S+") do table.insert(frets, f) end
    if #frets < n then
        for i=#frets+1,n do frets[i] = "X" end
    elseif #frets > n then
        while #frets > n do table.remove(frets) end
    end
    input_chord = (#frets>0) and table.concat(frets, " ") or input_chord

    if selected_string > n then selected_string = n end
    if selected_string < 1 then selected_string = 1 end
end

setNumStrings(num_strings)

------------------------------------------------------------------------
-- Live preview + strum
-- Notes go to the selected track through REAPER's virtual MIDI keyboard queue
-- (StuffMIDIMessage). A track only hears that queue when it is armed, monitored and takes
-- MIDI input; when it does not, it is set up that way for the preview and put back afterwards.
-- One table instead of many locals: the main chunk is a big file (see the Lua local limit).
local Preview = {
    enabled  = r.GetExtState("TK_GTR2MIDI", "preview_enabled") ~= "false",
    velocity = tonumber(r.GetExtState("TK_GTR2MIDI", "note_velocity")) or 100,
    strum    = r.GetExtState("TK_GTR2MIDI", "strum_mode"),          -- "Off", "Down", "Up"
    strum_ms = tonumber(r.GetExtState("TK_GTR2MIDI", "strum_ms")) or 15,
    events   = {},     -- { t, status, pitch, vel } waiting to be sent, sorted by t
    sounding = {},     -- [ch * 128 + pitch] = true for notes that got a note-on
    lit      = {},     -- [string, 1 = the lowest] = { t = when it was struck, off = when it stopped, pitch }
    saved    = nil,    -- { track, arm, input, mon } to put back after the preview
    restore_at = 0,
    loop     = r.GetExtState("TK_GTR2MIDI", "preview_loop") == "true", -- Repeat switch
    looping  = false,  -- a Play is repeating right now
    loop_at  = 0,      -- when the next round starts
    loop_fn  = nil,    -- plays one round again (set by the UI)
}
if Preview.strum ~= "Down" and Preview.strum ~= "Up" then Preview.strum = "Off" end

local VKB_ALL_CHANNELS = 4096 + (62 << 5) -- I_RECINPUT: MIDI, device 62 = virtual keyboard, all channels

-- Make sure the selected track hears the virtual keyboard. Returns the track and how long to
-- wait before the first note (a freshly armed track needs a moment), or nil when no track.
function Preview.PrepareTrack()
    local track = r.GetSelectedTrack(0, 0)
    if not track then return nil end
    if r.GetPlayState() & 4 == 4 then return track, 0 end -- recording: never touch arm/input
    local saved = Preview.saved
    if saved and saved.track ~= track then Preview.RestoreTrack() ; saved = nil end
    if saved then return track, 0 end
    local arm   = r.GetMediaTrackInfo_Value(track, "I_RECARM")
    local input = math.floor(r.GetMediaTrackInfo_Value(track, "I_RECINPUT"))
    local mon   = r.GetMediaTrackInfo_Value(track, "I_RECMON")
    local is_midi = input >= 0 and (input & 4096) ~= 0
    local device  = (input >> 5) & 127
    local hears_vkb = is_midi and (device == 62 or device == 63) and (input & 31) == 0
    if arm == 1 and mon > 0 and hears_vkb then return track, 0 end
    Preview.saved = { track = track, arm = arm, input = input, mon = mon }
    r.SetMediaTrackInfo_Value(track, "I_RECINPUT", VKB_ALL_CHANNELS)
    r.SetMediaTrackInfo_Value(track, "I_RECMON", 1)
    r.SetMediaTrackInfo_Value(track, "I_RECARM", 1)
    return track, 0.08
end

function Preview.RestoreTrack()
    local saved = Preview.saved
    Preview.saved = nil
    if not saved or not r.ValidatePtr(saved.track, "MediaTrack*") then return end
    r.SetMediaTrackInfo_Value(saved.track, "I_RECARM", saved.arm)
    r.SetMediaTrackInfo_Value(saved.track, "I_RECINPUT", saved.input)
    r.SetMediaTrackInfo_Value(saved.track, "I_RECMON", saved.mon)
end

-- Note-offs for everything sounding, drop what is still queued
function Preview.Silence()
    UI.ArtReset()
    for key in pairs(Preview.sounding) do
        r.StuffMIDIMessage(0, 0x80 + (key // 128), key % 128, 0)
    end
    Preview.sounding = {}
    Preview.lit = {}
    Preview.events = {}
    Preview.tl, Preview.prev_tl = nil, nil
end

-- notes = { {pitch=, ch=}, ... } lowest string first; strum = "Off"/"Down"/"Up"; spacing in s.
-- explicit = a Play button: plays even when automatic preview is switched off.
-- start_at = next round of Repeat: queued behind what is still playing, at that exact time.
function Preview.Play(notes, strum, hold, spacing, explicit, start_at)
    local any = false
    for _, n in ipairs(notes) do if not n.rest then any = true break end end
    if not (Preview.enabled or explicit) or not any then return end
    if not start_at then Preview.Silence() end
    local track, delay = Preview.PrepareTrack()
    if not track then return end
    local now = start_at or (r.time_precise() + delay)
    Preview.started = now
    -- a sequence in time: remember when each step plays, for the moving highlight
    if spacing then
        local map, starts = {}, {}
        for i, n in ipairs(notes) do map[i], starts[i] = n.step or i, (i - 1) * spacing end
        Preview.prev_tl = start_at and Preview.tl or nil
        Preview.tl = { start = now, starts = starts, total = #notes * spacing, map = map }
    end
    local order = {}
    for i = 1, #notes do order[i] = notes[i] end
    if strum == "Up" then
        for i = 1, #order // 2 do order[i], order[#order + 1 - i] = order[#order + 1 - i], order[i] end
    end
    local step = (strum == "Off") and 0 or (Preview.strum_ms / 1000)
    local last_off = now
    for i, n in ipairs(order) do
        local on = now + (spacing and (i - 1) * spacing or (i - 1) * step)
        local off = spacing and (on + spacing * 0.95) or (now + hold)
        if off <= on then off = on + 0.05 end
        if not n.rest then
            Preview.events[#Preview.events + 1] = { t = on,  status = 0x90 + n.ch, pitch = n.pitch, vel = Preview.velocity, str = n.str }
            Preview.events[#Preview.events + 1] = { t = off, status = 0x80 + n.ch, pitch = n.pitch, vel = 0, str = n.str }
        end
        if off > last_off then last_off = off end
    end
    table.sort(Preview.events, function(a, b) return a.t < b.t end)
    Preview.restore_at = last_off + 0.4 -- let the release ring before the track is put back
end

-- Called every frame: send what is due, put the track back once everything has finished
function Preview.Update()
    local now = r.time_precise()
    local ev = Preview.events
    local sent = 0
    for i = 1, #ev do
        if ev[i].t > now then break end
        local e = ev[i]
        local ch = e.status & 15
        if e.status & 0xF0 == 0x90 then
            Preview.sounding[ch * 128 + e.pitch] = true
            if e.str then Preview.lit[e.str] = { t = e.t, pitch = e.pitch } end
        elseif e.status & 0xF0 == 0x80 then
            Preview.sounding[ch * 128 + e.pitch] = nil
            local l = e.str and Preview.lit[e.str]
            if l and l.pitch == e.pitch then l.off = e.t end
        end
        r.StuffMIDIMessage(0, e.status, e.pitch, e.vel)
        sent = i
    end
    if sent > 0 then
        for _ = 1, sent do table.remove(ev, 1) end
    end
    -- queue the next round a little early so it starts on time, not on the next frame
    if Preview.looping and now >= Preview.loop_at - 0.15 then
        if Preview.loop and Preview.loop_fn then Preview.loop_fn(Preview.loop_at) else Preview.looping = false end
    end
    if Preview.saved and #ev == 0 and now >= Preview.restore_at and not Preview.looping then
        Preview.RestoreTrack()
    end
end

-- How bright a string is, 0-1: full when it is struck, down to a soft glow while it rings, out
-- soon after it stops. pitch: only when that is the note that sounds.
function Preview.Glow(str, pitch)
    local l = Preview.lit[str]
    if not l or l.pitch ~= pitch then return 0 end
    local now = r.time_precise()
    local g = 0.25 + 0.75 * math.exp(-math.max(0, now - l.t) / 0.35)
    if l.off and now > l.off then g = g * (1 - (now - l.off) / 0.2) end
    if g <= 0 then Preview.lit[str] = nil return 0 end
    return g
end

-- Step (or progression slot) playing right now, and how far into it (0-1), or nil
function Preview.CurrentStep()
    local now = r.time_precise()
    for _, tl in ipairs({ Preview.tl or false, Preview.prev_tl or false }) do
        if tl and now >= tl.start and now < tl.start + tl.total then
            local rel = now - tl.start
            for k = #tl.starts, 1, -1 do
                if rel >= tl.starts[k] then
                    local nxt = tl.starts[k + 1] or tl.total
                    return tl.map[k], (rel - tl.starts[k]) / math.max(1e-6, nxt - tl.starts[k])
                end
            end
        end
    end
    return nil
end

-- A progression: list = { {notes=, dur= seconds, step=, hits=}, ... }, each chord strummed and
-- held for its length (an empty notes list is a rest). hits = { {at=, len= seconds, up=, vel=} }
-- strums it again inside the slot (Every). Returns the total length in seconds.
function Preview.PlayChords(list, explicit, start_at)
    local any = false
    for _, ch in ipairs(list) do if #ch.notes > 0 then any = true break end end
    if not (Preview.enabled or explicit) or not any then return end
    if not start_at then Preview.Silence() end
    local track, delay = Preview.PrepareTrack()
    if not track then return end
    local now = start_at or (r.time_precise() + delay)
    Preview.started = now
    local t, starts, map, last_off = 0, {}, {}, now
    local art_st = {}
    for k, ch in ipairs(list) do
        starts[k], map[k] = t, ch.step or k
        for _, hit in ipairs(ch.hits or { { at = 0, len = ch.dur, up = Preview.strum == "Up", vel = 1 } }) do
            local order = {}
            local src = (hit.only and { ch.notes[hit.only] }) or (hit.part and UI.PartOf(ch.notes, hit.part)) or ch.notes
            for i = 1, #src do order[i] = src[i] end
            local hstep = (Preview.strum == "Off" and not hit.force) and 0 or ((hit.strum or Preview.strum_ms) / 1000)
            if hit.up then
                for i = 1, #order // 2 do order[i], order[#order + 1 - i] = order[#order + 1 - i], order[i] end
            end
            local t0 = now + t + hit.at
            local off = t0 + hit.len * 0.95
            local vel = math.max(1, math.min(127, math.floor(Preview.velocity * (hit.vel or 1) + 0.5)))
            vel = UI.ArtVel(hit, vel)
            UI.ArtQueue(UI.ArtPlan(hit, t0, off, art_st), now)
            for i, n in ipairs(order) do
                local on = math.min(t0 + (i - 1) * hstep, off - 0.02)
                Preview.events[#Preview.events + 1] = { t = on,  status = 0x90 + n.ch, pitch = n.pitch, vel = vel, str = n.str }
                Preview.events[#Preview.events + 1] = { t = off, status = 0x80 + n.ch, pitch = n.pitch, vel = 0, str = n.str }
            end
            if off > last_off then last_off = off end
        end
        t = t + ch.dur
    end
    UI.ArtQueue(UI.ArtEnd(now + t, art_st), now)
    table.sort(Preview.events, function(a, b) return a.t < b.t end)
    Preview.prev_tl = start_at and Preview.tl or nil
    Preview.tl = { start = now, starts = starts, total = t, map = map, prog = true }
    Preview.restore_at = last_off + 0.4
    return t
end

function Preview.Stop()
    Preview.looping = false
    Preview.Silence()
    Preview.RestoreTrack()
end

-- MIDI channel for a string (1 = highest string), as Insert uses it
local function StringChannel(string_idx)
    return per_string_channels and (string_idx - 1) or 0
end

-- Chord grip ("X 3 2 0 1 0", lowest string first) -> notes for Preview.Play
function Preview.ChordNotes(chord)
    local notes, i = {}, 0
    for fret in (chord or ""):gmatch("%S+") do
        i = i + 1
        if fret ~= "X" and tonumber(fret) and i <= num_strings then
            local string_idx = (num_strings + 1) - i
            notes[#notes + 1] = { pitch = base_notes[string_idx] + tonumber(fret), ch = StringChannel(string_idx), str = i }
        end
    end
    return notes
end

function Preview.Chord(chord, explicit)
    Preview.Play(Preview.ChordNotes(chord), Preview.strum, 1.4, nil, explicit)
end

-- A rest in a sequence: "R" (one step of silence)
local function IsRest(tok) return tok ~= nil and tok:match("^%s*[Rr]%s*$") ~= nil end

-- Sequence "1:0-6:3-R-3:2" (string:fret, string 1 = highest, R = rest) or legacy "0-3-5" on the
-- selected string. Rests come back as { rest = true } so the timing keeps its gaps.
function Preview.SequenceNotes(seq)
    local notes, step = {}, 0
    for tok in (seq or ""):gmatch("([^-]+)") do
        step = step + 1 -- position in the step list, so playback can point at the right chip
        if IsRest(tok) then notes[#notes + 1] = { rest = true, step = step } end
        local s, f = tok:match("^%s*(%d+)%s*:%s*(%-?%d+)%s*$")
        if s then
            s, f = tonumber(s), tonumber(f)
        else
            s, f = selected_string, tonumber(tok)
        end
        if s and f and s >= 1 and s <= num_strings and f >= 0 and f <= 24 and base_notes[s] then
            notes[#notes + 1] = { pitch = base_notes[s] + f, ch = StringChannel(s), step = step }
        end
    end
    return notes
end

-- Plays a sequence in time: one note per selected duration at the current tempo
function Preview.Sequence(seq, explicit, start_at)
    local bpm = r.Master_GetTempo()
    if not bpm or bpm <= 0 then bpm = 120 end
    local qn = 4 / (tonumber(selected_duration) or 4)
    Preview.Play(Preview.SequenceNotes(seq), "Off", 0, qn * 60 / bpm, explicit, start_at)
end

-- After a fretboard click: play the note that was just added
function Preview.AfterClick(is_chord, before)
    if is_chord then
        local old, new = {}, {}
        for t in (before or ""):gmatch("%S+") do old[#old + 1] = t end
        for t in (input_chord or ""):gmatch("%S+") do new[#new + 1] = t end
        for i = 1, #new do
            if new[i] ~= old[i] and new[i] ~= "X" and tonumber(new[i]) then
                local string_idx = (num_strings + 1) - i
                Preview.Play({ { pitch = base_notes[string_idx] + tonumber(new[i]), ch = StringChannel(string_idx), str = i } }, "Off", 0.8)
                return
            end
        end
    else
        local old_n, new_n = 0, 0
        for _ in (before or ""):gmatch("([^-]+)") do old_n = old_n + 1 end
        for _ in (input_sequence or ""):gmatch("([^-]+)") do new_n = new_n + 1 end
        if new_n > old_n then -- the step just added: the selected one (it may sit mid-riff)
            local tok = (UI.Steps()[UI.seq_sel or new_n] or {}).tok
            Preview.Play(Preview.SequenceNotes(tok), "Off", 0.8)
        end
    end
end

r.atexit(function() Preview.Stop() end)

-- Generator: load one generated voicing into the chord input (grip + fingers)
local function ApplyGeneratedVoicing(idx)
    local v = gen_voicings[idx]
    if not v then return false end
    gen_selected_idx = idx
    input_chord = v.grip
    local f_arr = {}
    for f in (v.fingers or ""):gmatch("%S+") do f_arr[#f_arr + 1] = tonumber(f) end
    chord_fingers[input_chord] = f_arr
    Preview.Chord(input_chord) -- hear each variation while browsing
    return true
end

-- Generator: solve root/type for the current tuning and select the best match.
-- Every place that changes root, type, tuning or complexity goes through here.
local function RegenerateVoicings()
    gen_voicings = UI.Solve(gen_root_note, gen_chord_type_idx)
    gen_selected_idx = 1
    local best = 1
    for i, v in ipairs(gen_voicings) do
        if v.default then best = i break end
    end
    if not (gen_voicings[best] and gen_voicings[best].default) then
        for i, v in ipairs(gen_voicings) do
            if v.best then best = i break end
        end
    end
    if not ApplyGeneratedVoicing(best) then input_chord = "" end
    return #gen_voicings > 0
end
------------------------------------------------------------------------
local function GetCurrentTimeSig()
    local timepos = r.GetCursorPosition()
    local timesig_num, timesig_denom = r.TimeMap_GetTimeSigAtTime(0, timepos)
    return timesig_num, timesig_denom
end

local function GTR2MIDI_esc_key()
    -- Escape while typing in a field only leaves the field; it does not close the window
    if ImGui.IsKeyPressed(ctx, ImGui.Key_Escape) and not ImGui.IsAnyItemActive(ctx)
        and not ImGui.IsPopupOpen(ctx, "", ImGui.PopupFlags_AnyPopupId | ImGui.PopupFlags_AnyPopupLevel) then
        return true
    end
    return false
end

function GetNoteName(midi_note)
    local notes = {"C","C#","D","D#","E","F","F#","G","G#","A","A#","B"}
    local note_index = (midi_note % 12) + 1
    return notes[note_index]
end

function DetermineChordName(chord_shape)
    -- 1. My name for this grip
    local frets_table = {}
    for fret in chord_shape:gmatch("%S+") do
        table.insert(frets_table, fret)
    end
    local mine = UI.MyFind(table.concat(frets_table, " "))
    if mine and mine.name then return mine.name end

    -- 2. Check Generator (Engine)
    if use_chord_generator and gen_voicings and #gen_voicings > 0 then
        -- Check if the current shape matches one of the generated variations
        for _, v in ipairs(gen_voicings) do
            if v.grip == chord_shape then
                -- the same short name as the chord card: C, Am7, Gsus4
                return UI.PcName(gen_root_note) .. UI.TypeLabel(gen_chord_type_idx)
            end
        end
    end

    -- 3. Name the notes themselves (any grip clicked on the neck)
    if UI and UI.Identify then
        local notes, string_num = {}, 1
        for fret in chord_shape:gmatch("%S+") do
            local n = tonumber(fret) and GetMidiNote(string_num, fret)
            if n then notes[#notes + 1] = n end
            string_num = string_num + 1
        end
        local root, type_idx = UI.Identify(notes)
        if root then return UI.PcName(root) .. UI.TypeLabel(type_idx) end
    end

    return "?"
end

function GetMidiNote(string_num, fret)
    if fret == "X" then return nil end
    local base_note = base_notes[(num_strings + 1) - string_num]
    return base_note + tonumber(fret)
end

function FindFretForNote(string_num, target_note)
    local base_note = base_notes[(num_strings + 1) - string_num]
    local fret = target_note - base_note
    if fret >= 0 and fret <= 24 then
        return tostring(fret)
    end
    return "X"
end

function TransposeChord(interval, direction)
    local new_chord = {}
    local string_num = 1
    
    local current_notes = {}
    for fret in input_chord:gmatch("%S+") do
        local note = GetMidiNote(string_num, fret)
        if note then
            current_notes[string_num] = note
        end
        string_num = string_num + 1
    end
    string_num = 1
    for fret in input_chord:gmatch("%S+") do
        if fret == "X" then
            table.insert(new_chord, "X")
        else
            local current_note = current_notes[string_num]
            local target_note = current_note + (interval * direction)
            local new_fret = FindFretForNote(string_num, target_note)
            table.insert(new_chord, new_fret)
        end
        string_num = string_num + 1
    end
    
    return table.concat(new_chord, " ")
end

function TransposeSequence(interval, direction)
    local new_seq = {}
    for tok in (input_sequence or ""):gmatch("([^-]+)") do
        local s, f = tok:match("^%s*(%d+)%s*:%s*(%-?%d+)%s*$")
        if IsRest(tok) then
            table.insert(new_seq, "R")
        elseif s then
            s = tonumber(s); f = tonumber(f)
            local base_note = base_notes[s]
            local current_note = base_note + f
            local target_note = current_note + (interval * direction)
            local new_fret = target_note - base_note
            if new_fret >= 0 and new_fret <= 24 then
                table.insert(new_seq, tostring(s) .. ":" .. tostring(new_fret))
            end
        else
            local f2 = tonumber(tok)
            if f2 ~= nil then
                local base_note = base_notes[selected_string]
                local current_note = base_note + f2
                local target_note = current_note + (interval * direction)
                local new_fret = target_note - base_note
                if new_fret >= 0 and new_fret <= 24 then
                    table.insert(new_seq, tostring(new_fret))
                end
            end
        end
    end
    return table.concat(new_seq, "-")
end

function SaveCustomTunings(tunings)
    local file = io.open(script_path .. separator .. "CustomTunings.txt", "w")
    if file then
        for name, notes in pairs(tunings) do
            if type(notes) == "table" then  
                file:write(name .. "|" .. table.concat(notes, " ") .. "\n")
            end
        end
        file:close()
    end
end

function LoadCustomTunings()
    local custom_tunings = {}
    local file = io.open(script_path .. separator .. "CustomTunings.txt", "r")
    if file then
        for line in file:lines() do
            local name, notes = line:match("(.+)|(.+)")
            if name and notes then
                local note_table = {}
                for note in notes:gmatch("%d+") do
                    table.insert(note_table, tonumber(note))
                end
                custom_tunings[name] = note_table
                tunings[name] = note_table  
            end
        end
        file:close()
    end
    return custom_tunings
end

local custom_tunings = LoadCustomTunings()

-- Characters Windows does not allow in a file name become "_"
function SafeFileName(name)
    return (tostring(name or ""):gsub('[\\/:%*%?"<>|]', "_"))
end

function DeleteCustomTuning(tuning_name)
    if custom_tunings[tuning_name] then
        custom_tunings[tuning_name] = nil
        tunings[tuning_name] = nil
        SaveCustomTunings(custom_tunings)

        -- (an old ChordVoicings_<tuning>.txt stays: since 1.1.0 it is the player's own file)

        if selected_tuning == tuning_name then
            selected_tuning = "Standard (EADGBE)"
            base_notes = tunings[selected_tuning]
        end
    end
end

function ShowCustomTuningWindow()
    -- Colours come from the Studio theme the main window has pushed
    ImGui.PushFont(ctx, UI.f("body").font)
    ImGui.PushStyleVar(ctx, ImGui.StyleVar_WindowPadding, UI.s(16), UI.s(14))

    local flags = ImGui.WindowFlags_AlwaysAutoResize | ImGui.WindowFlags_NoScrollbar
    if not custom_tuning_initialized then
        -- Prefill from current selection; resize to current string count
        local src = tunings[selected_tuning] or base_notes or {}
        custom_notes = {}
        for i=1, math.min(#src, num_strings) do custom_notes[i] = src[i] end
        for i=#custom_notes+1, num_strings do custom_notes[i] = (custom_notes[i-1] or 40) - 5 end
        custom_tuning_name = selected_tuning
        custom_tuning_initialized = true
    end

    local visible, open = ImGui.Begin(ctx, "Custom Tuning Editor", true, flags)
    if visible then
        ImGui.Text(ctx, "Name:")
        ImGui.SameLine(ctx)
        ImGui.PushItemWidth(ctx, 220)
        local _, name_val = ImGui.InputTextWithHint(ctx, "##ct_name", "My Tuning", custom_tuning_name or "")
        custom_tuning_name = name_val
        ImGui.PopItemWidth(ctx)

        ImGui.Separator(ctx)
        ImGui.TextColored(ctx, UI.C.dim, "Strings (1 = highest):")

        -- Per-string editors
        local col_min_x, _ = ImGui.GetWindowContentRegionMin(ctx)
        local col_max_x, _ = ImGui.GetWindowContentRegionMax(ctx)
        local cell_w = (col_max_x - col_min_x - 6) / 2
        for i=1, num_strings do
            local idx = i
            local label = string.format("String %d", idx)
            ImGui.AlignTextToFramePadding(ctx)
            ImGui.Text(ctx, label)
            ImGui.SameLine(ctx, UI.s(70))
            ImGui.PushItemWidth(ctx, UI.s(96))
            local val = tonumber(custom_notes[idx]) or 40
            local changed, new_val = ImGui.InputInt(ctx, "##ct_note_"..idx, val, 1, 12)
            if changed then
                if new_val < 0 then new_val = 0 end
                if new_val > 127 then new_val = 127 end
                custom_notes[idx] = new_val
            end
            ImGui.PopItemWidth(ctx)
            ImGui.SameLine(ctx)
            ImGui.Text(ctx, GetNoteName(custom_notes[idx]))
        end

        ImGui.Separator(ctx)
        if ImGui.Button(ctx, "Save", 80, 0) then
            -- "|" separates name and notes in CustomTunings.txt, so it cannot be part of a name
            local name = (custom_tuning_name or ""):gsub("|", ""):gsub("^%s+", ""):gsub("%s+$", "")
            if name == "" then name = os.date("Custom %Y-%m-%d %H.%M.%S") end
            local arr = {}
            for i=1, num_strings do arr[i] = tonumber(custom_notes[i]) or 40 end
            tunings[name] = {table.unpack(arr)}
            custom_tunings[name] = {table.unpack(arr)}
            SaveCustomTunings(custom_tunings)
            selected_tuning = name
            base_notes = {table.unpack(arr)}
            
            if use_chord_generator then
                RegenerateVoicings()
            end

            show_custom_tuning_window = false
            custom_tuning_initialized = false
        end
        ImGui.SameLine(ctx)
        if ImGui.Button(ctx, "Delete", 80, 0) then
            local is_builtin = false
            for _, n in ipairs(builtin_tuning_order) do
                if n == selected_tuning then is_builtin = true end
            end
            if not is_builtin then
                DeleteCustomTuning(selected_tuning)
            end
            show_custom_tuning_window = false
            custom_tuning_initialized = false
        end
        ImGui.SameLine(ctx)
        if ImGui.Button(ctx, "Cancel", 80, 0) then
            show_custom_tuning_window = false
            custom_tuning_initialized = false
        end
        ImGui.End(ctx)
    end
    ImGui.PopStyleVar(ctx, 1)
    ImGui.PopFont(ctx)
end

-- Ticks per quarter note of a take. Follows REAPER's MIDI preference instead of assuming 960.
function GetTakePPQ(take)
    local ppq = r.MIDI_GetPPQPosFromProjQN(take, 1) - r.MIDI_GetPPQPosFromProjQN(take, 0)
    if not ppq or ppq <= 0 then ppq = 960 end
    return ppq
end

function CreateMIDIItem(insert_type)
    local track = r.GetSelectedTrack(0,0)
    if not track then return end

    local existing_item, existing_take = GetSelectedMIDIItem()
    local cursor_pos = r.GetCursorPosition()
    local dur_val = tonumber(selected_duration) or 4
    -- Length of a single note in quarter-notes (QN). E.g. 4 -> 1.0 QN, 8 -> 0.5 QN
    local qn_per_note = 4 / dur_val

    if existing_item and insert_in_existing then
        -- Move cursor by the musical length using tempo map
        local cursor_qn = r.TimeMap2_timeToQN(0, cursor_pos)
        local qn_total = qn_per_note
        if insert_type == "sequence" then
            local note_count = 0
            for _ in input_sequence:gmatch("([^-]+)") do note_count = note_count + 1 end
            qn_total = qn_per_note * note_count
        elseif insert_type == "progression" then
            qn_total = UI.prog_qn or qn_per_note
        end
        local item_end = r.TimeMap2_QNToTime(0, cursor_qn + qn_total)
        r.SetEditCurPos(item_end, true, true)
        return existing_item, existing_take, GetTakePPQ(existing_take) * qn_per_note
    end

    local note_count = 0
    for _ in input_sequence:gmatch("([^-]+)") do 
        note_count = note_count + 1 
    end
    
    local cursor_qn = r.TimeMap2_timeToQN(0, cursor_pos)
    local qn_total
    if insert_type == "sequence" then
        qn_total = qn_per_note * note_count
    elseif insert_type == "progression" then
        qn_total = UI.prog_qn or qn_per_note
    else
        qn_total = qn_per_note
    end
    local item_end = r.TimeMap2_QNToTime(0, cursor_qn + qn_total)

    local item = r.CreateNewMIDIItemInProj(track, cursor_pos, item_end, false)
    if not item then return end
    local take = r.GetActiveTake(item)
    r.SetEditCurPos(item_end, true, true)

    return item, take, GetTakePPQ(take) * qn_per_note
end

function GetSelectedMIDIItem()
    local item = r.GetSelectedMediaItem(0, 0)
    if item then
        local take = r.GetActiveTake(item)
        if take and r.TakeIsMIDI(take) then
            return item, take
        end
    end
    return nil, nil
end

function DetermineFingerPositions(chord_shape)
    -- chord_fingers is keyed by the grip itself (as in the voicing file), not by chord name
    local known = chord_fingers[chord_shape]
    if known then return known end
    local fingers = {}
    local fret_finger_map = {}
    local lowest_playing_fret = 99 
    local i = 1
    for fret in chord_shape:gmatch("%S+") do
        if fret ~= "X" and fret ~= "0" then
            local fret_num = tonumber(fret)
            lowest_playing_fret = math.min(lowest_playing_fret, fret_num)
        end
        i = i + 1
    end
    i = 1
    for fret in chord_shape:gmatch("%S+") do
        if fret == "X" or fret == "0" then
            -- 0 = no finger; keeps one entry per string, like the voicing file
            -- (inserting nil added nothing and shifted every finger to the wrong string)
            table.insert(fingers, 0)
        else
            local fret_num = tonumber(fret)
            if not fret_finger_map[fret_num] then
                local finger = 1 + (fret_num - lowest_playing_fret)
                if finger > 4 then finger = 4 end
                fret_finger_map[fret_num] = finger
            end
            table.insert(fingers, fret_finger_map[fret_num])
        end
        i = i + 1
    end
    return fingers
end

function InsertChord(take, frets, note_length, start_ppq, up, velocity, hit)
    local ppq_pos = start_ppq or 0
    if up == nil then up = (Preview.strum == "Up") end
    velocity = velocity or Preview.velocity
    -- Strum: each next string starts strum_ms later (Down = lowest string first, Up = highest
    -- first); every note still ends together, like a real strum
    local sounding = {}
    for string_num, fret in ipairs(frets) do
        if fret ~= "X" and tonumber(fret) then sounding[#sounding + 1] = string_num end
    end
    if hit and hit.only then sounding = { sounding[hit.only] } -- a pluck: one string
    elseif hit and hit.part then sounding = UI.PartOf(sounding, hit.part) end
    local sms = (hit and hit.strum) or Preview.strum_ms
    if up then
        for i = 1, #sounding // 2 do
            sounding[i], sounding[#sounding + 1 - i] = sounding[#sounding + 1 - i], sounding[i]
        end
    end
    local start_time = r.MIDI_GetProjTimeFromPPQPos(take, ppq_pos)
    local end_ppq = ppq_pos + note_length
    for k, string_num in ipairs(sounding) do
        local fret = frets[string_num]
        -- frets[1] is the lowest string; channels count from the highest string
        -- (channel 1 = high E), the same as Sequence mode and guitar MIDI convention
        local string_idx = (num_strings + 1) - string_num
        local note = base_notes[string_idx] + tonumber(fret)
        local midi_channel = per_string_channels and (string_idx - 1) or 0
        local on_ppq = ppq_pos
        if (Preview.strum ~= "Off" or (hit and hit.force)) and k > 1 then
            on_ppq = math.floor(r.MIDI_GetPPQPosFromProjTime(take, start_time + (k - 1) * sms / 1000) + 0.5)
            if on_ppq > end_ppq - 1 then on_ppq = end_ppq - 1 end
        end
        r.MIDI_InsertNote(take, false, false, on_ppq, end_ppq, midi_channel, note, velocity, false)
    end
    local chord_shape = table.concat(frets, " ")
    local chord_name = DetermineChordName(chord_shape)
    local take_name = string.format("%s (%s)", chord_name, chord_shape)
    r.GetSetMediaItemTakeInfo_String(take, "P_NAME", take_name, true)
    r.MIDI_Sort(take)
end

function InsertSequence(take, notes, note_length, start_ppq)
    local position = start_ppq or 0
    r.GetSetMediaItemTakeInfo_String(take, "P_NAME", notes, true)
    for tok in (notes or ""):gmatch("([^-]+)") do
        local s, f = tok:match("^%s*(%d+)%s*:%s*(%-?%d+)%s*$")
        if IsRest(tok) then
            position = position + note_length
        elseif s then
            s = tonumber(s); f = tonumber(f)
            if s and f and s >= 1 and s <= num_strings and f >= 0 and f <= 24 then
                local base = base_notes[s]
                local midi_note = base + f
                local midi_channel = per_string_channels and (s - 1) or 0
                r.MIDI_InsertNote(take, false, false, position, position + note_length, midi_channel, midi_note, Preview.velocity, false)
                position = position + note_length
            end
        else
            local f2 = tonumber(tok)
            if f2 and f2 >= 0 and f2 <= 24 then
                local base = base_notes[selected_string]
                local midi_note = base + f2
                local midi_channel = per_string_channels and (selected_string - 1) or 0
                r.MIDI_InsertNote(take, false, false, position, position + note_length, midi_channel, midi_note, Preview.velocity, false)
                position = position + note_length
            end
        end
    end
    r.MIDI_Sort(take)
end

function HandleChordSelection(string_num, fret, rightClick)
    local frets={}
    for i=1,num_strings do frets[i] = "X" end
    local i=1
    for existing_fret in input_chord:gmatch("%S+") do
        frets[i]=existing_fret
        i=i+1
    end
    
    if rightClick then
        frets[string_num+1] = "X"
    else
        if frets[string_num+1] == tostring(fret) then
            frets[string_num+1] = "X"
        else
            frets[string_num+1] = tostring(fret)
        end
    end
    
    input_chord=table.concat(frets," ")
end


function FilterChordInput(input)
    local filtered = input:gsub("[^X0-9%s]", "")
    return filtered
end

function IsBarre(chord_shape)
    local frets = {}
    local fingers = chord_fingers[chord_shape]
    if not fingers then
        return false
    end
    
    local chord_frets = {}
    for fret in chord_shape:gmatch("%S+") do
        table.insert(chord_frets, fret)
    end
    
    for i, finger in ipairs(fingers) do
        if finger == 1 then
            local fret = chord_frets[i]
            if fret ~= "X" and fret ~= "0" then
                local fret_num = tonumber(fret)
                if fret_num then
                    table.insert(frets, fret_num)
                end
            end
        end
    end
    
    if #frets >= 2 then
        local first_fret = frets[1]
        for i=2, #frets do
            if frets[i] ~= first_fret then
                return false
            end
        end
        return true
    end
    return false
end

------------------------------------------------------------------------
-- STUDIO UI (1.0 make-over)
-- Everything the window draws lives in two tables, UI and Neck, so the main chunk stays far
-- below Lua's 200-local limit. All drawing is DrawList lines/rects/circles plus three shipped
-- fonts (GTR2MIDI_Fonts): Barlow Semi Condensed for the interface, JetBrains Mono for grips.
-- Text is ASCII + Latin-1 only: the default ImGui glyph range has no arrows, stars or dashes,
-- those are drawn as icons.
------------------------------------------------------------------------
UI = {
    accents      = { 0xF0A43AFF, 0xE5484DFF, 0x3FB7C9FF, 0x9B8CF2FF },
    accent_names = { "Amber", "Red", "Teal", "Violet" },
    accent_idx   = tonumber(r.GetExtState("TK_GTR2MIDI", "ui_accent")) or 1,
    S = 1, alpha = 1, fonts = { {}, {} }, cache = {}, cache_n = 0,
    font_dir = script_path .. separator .. "GTR2MIDI_Fonts" .. separator,
    C = {
        bg        = 0x161719FF, bar      = 0x131416FF, card     = 0x1D1F22FF,
        line      = 0x2A2C30FF, line2    = 0x24262AFF, field    = 0x121315FF,
        pill      = 0x202226FF, pill_bd  = 0x2E3135FF, pill_hov = 0x4A4D52FF,
        seg_on    = 0x2B2D31FF, hover    = 0x2A2C30FF, popup_hi = 0x34373CFF,
        white     = 0xFFFFFFFF, text     = 0xEBE7DFFF, text2    = 0xD9D6CFFF,
        dim       = 0x9A9CA1FF, faint    = 0x8A8D92FF, icon     = 0xB9BBBFFF,
        on_accent = 0x1A1306FF, logo     = 0xE5484DFF,
        green     = 0x8FD4A8FF, green_bg = 0x18241CFF, green_bd = 0x2C4A37FF,
        err       = 0xFF6B5EFF, warn     = 0xE0904AFF,
        pearl     = 0xE8E2D6FF, nut      = 0xECE4D0FF, fret     = 0xC9C3B8FF,
        plain     = 0xDADCDEFF, wound    = 0xC7A46CFF, mute     = 0xE0604CFF,
        -- drawn on the card around the neck and in the slot diagrams
        fretnum   = 0xE8E2D6FF, fretnum_off = 0x6F7277FF, box_bd = 0x6F7277FF,
        dia_grid  = 0x3F4247FF, dia_nut  = 0xECE4D0FF, dia_dot  = 0xE8E2D6FF,
        scale_dot = 0xFFFFFF90, dashed   = 0x3A3D42FF,
        neck_ink  = 0xFFFFFFFF, -- text and rings on the (always dark) wooden neck
        open_ring = 0xEFE9DCFF, ghost    = 0xFFFFFF00, -- open strings sit left of the nut, on the card
    },
    -- chips shown for the most used chord types; the rest sit behind "More"
    quick_types  = { "Maj", "m", "7", "M7", "m7", "sus4", "add9", "dim", "aug" },
    pretty_type  = { Maj = "", M7 = "maj7", M9 = "maj9" },
    intervals    = { [0] = "R", "b9", "9", "m3", "3", "4", "b5", "5", "#5", "6", "b7", "7" },
    durations    = { { "1", "1" }, { "2", "1/2" }, { "4", "1/4" }, { "8", "1/8" }, { "16", "1/16" } },
}
if not UI.accents[UI.accent_idx] then UI.accent_idx = 1 end

-- Looks: Dark, Light, or follow TK Theme (its palette says light or dark). The wooden neck
-- stays wood in both; only the window around it changes.
UI.theme_dark = {}
for k, v in pairs(UI.C) do UI.theme_dark[k] = v end
UI.theme_light = setmetatable({
    bg        = 0xEEECE7FF, bar      = 0xE4E1DBFF, card     = 0xFAF9F6FF,
    line      = 0xD9D5CDFF, line2    = 0xE5E1DAFF, field    = 0xFFFFFFFF,
    pill      = 0xF0EDE7FF, pill_bd  = 0xD2CEC6FF, pill_hov = 0x9C988FFF,
    seg_on    = 0xFFFFFFFF, hover    = 0xE8E4DDFF, popup_hi = 0xE0DCD4FF,
    white     = 0x141518FF, text     = 0x26272BFF, text2    = 0x3B3C40FF,
    dim       = 0x66686DFF, faint    = 0x7E8085FF, icon     = 0x4E5055FF,
    logo      = 0xD63A3FFF,
    green     = 0x1F7A45FF, green_bg = 0xE2F1E7FF, green_bd = 0x95C7A6FF,
    err       = 0xCC3326FF, warn     = 0xB85E12FF,
    fretnum   = 0x3B3C40FF, fretnum_off = 0xA3A098FF, box_bd = 0x9C988FFF,
    dia_grid  = 0xC9C5BDFF, dia_nut  = 0x3B3C40FF, dia_dot  = 0x6A6C71FF,
    scale_dot = 0x6A6C71A0, dashed   = 0xC2BEB6FF,
    open_ring = 0x3B3C40FF, ghost    = 0x14151800,
}, { __index = UI.theme_dark })
UI.theme_mode = r.GetExtState("TK_GTR2MIDI", "ui_theme")
if UI.theme_mode ~= "light" and UI.theme_mode ~= "tk" then UI.theme_mode = "dark" end
-- TK Theme's palette: read again only when its revision changes
function UI.TKThemeLight()
    local rev = r.GetExtState("TK Theme Palette", "rev")
    if UI.tk_rev ~= rev or UI.tk_light == nil then
        UI.tk_rev, UI.tk_light = rev, false
        local f = io.open(r.GetResourcePath() .. separator .. "Data" .. separator .. "TK Theme" .. separator .. "palette.txt", "r")
        if f then
            for line in f:lines() do
                local m = line:match("^mode=(%a+)")
                if m then UI.tk_light = (m:lower() == "light") end
            end
            f:close()
        end
    end
    return UI.tk_light
end
function UI.ApplyTheme()
    local light = (UI.theme_mode == "light") or (UI.theme_mode == "tk" and UI.TKThemeLight())
    if light == UI.is_light then return end
    UI.is_light = light
    local src = light and UI.theme_light or UI.theme_dark
    for k in pairs(UI.theme_dark) do UI.C[k] = src[k] end
end
Neck = { frets = 24, span = 12, from = tonumber(r.GetExtState("TK_GTR2MIDI", "neck_from")) or 0 } -- span frets in view, the first one after fret wire 'from'

-- Neither mode saved yet (fresh install): open in Chord mode
if not show_sequence then show_chord = true end
UI.prog_mode = (r.GetExtState("TK_GTR2MIDI", "show_prog") == "true")
if UI.prog_mode then show_chord, show_sequence = true, false end
-- New finger colours: they also differ in lightness, so they stay apart for colour-blind eyes
finger_colors[1], finger_colors[2], finger_colors[3], finger_colors[4] = 0xD6304AFF, 0x1F9A64FF, 0x2B78C9FF, 0xE08A1EFF

do -- fonts: one set per scale (normal / XL); a missing file falls back to the system sans
    local defs = {
        body  = { "BarlowSemiCondensed-Medium.ttf",   14 }, bodyB = { "BarlowSemiCondensed-SemiBold.ttf", 14 },
        small = { "BarlowSemiCondensed-Medium.ttf",   12 }, cap   = { "BarlowSemiCondensed-SemiBold.ttf", 11 },
        big   = { "BarlowSemiCondensed-SemiBold.ttf", 50 }, mid   = { "BarlowSemiCondensed-Medium.ttf",   24 },
        logo  = { "BarlowSemiCondensed-Bold.ttf",     16 }, dot   = { "BarlowSemiCondensed-Bold.ttf",     12 },
        btn   = { "BarlowSemiCondensed-Bold.ttf",     14 },
        mono  = { "JetBrainsMono-Medium.ttf",         13 }, monoS = { "JetBrainsMono-Medium.ttf",         11 },
    }
    for set, scale in ipairs({ 1, 1.25 }) do
        for key, d in pairs(defs) do
            local size = math.floor(d[2] * scale + 0.5)
            local path = UI.font_dir .. d[1]
            local f = r.file_exists(path) and ImGui.CreateFont(path, size) or ImGui.CreateFont('sans-serif', size)
            ImGui.Attach(ctx, f)
            UI.fonts[set][key] = { font = f, size = size, file = r.file_exists(path) and d[1] or nil }
        end
    end
end

function UI.f(key) return UI.fonts[is_xl_mode and 2 or 1][key] end
function UI.s(v) return math.floor(v * UI.S + 0.5) end
-- Where the capitals sit, as a share of the line height (hhea ascent - descent):
-- mid = middle of the capitals from the top of the line, asc = the baseline.
UI.font_metrics = {
    Barlow = { mid = (1000 - 350) / 1200, asc = 1000 / 1200 },
    Jet    = { mid = (1020 - 365) / 1320, asc = 1020 / 1320 },
    other  = { mid = 0.5, asc = 0.8 },
}
function UI.fm(key)
    local file = UI.f(key).file or ""
    return (file:find("^Barlow") and UI.font_metrics.Barlow) or (file:find("^JetBrains") and UI.font_metrics.Jet)
        or UI.font_metrics.other
end
-- Real line height of a font, measured once. ReaImGui 0.9 reads a font size as the line
-- height, 0.10 as the em size (lines ~20% taller), so nothing may assume either.
function UI.LH(key)
    local f = UI.f(key)
    if not f.LH then
        ImGui.PushFont(ctx, f.font)
        local _, h = ImGui.CalcTextSize(ctx, "A")
        ImGui.PopFont(ctx)
        f.LH = (h and h > 0) and h or f.size
    end
    return f.LH
end
-- "Optical" height: text drawn at  centre - lh / 2  has its capitals in the middle
function UI.lh(key) return 2 * UI.fm(key).mid * UI.LH(key) end
-- Top of the line for text whose baseline must land on y
function UI.top_for_baseline(key, y) return y - UI.fm(key).asc * UI.LH(key) end

-- Colour helpers. DrawList colours do not get the style alpha, so the window transparency
-- setting is applied by hand to everything drawn here.
function UI.a(c)
    if UI.alpha >= 0.999 then return c end
    return (c & 0xFFFFFF00) | math.floor((c & 0xFF) * UI.alpha)
end
function UI.mix(c1, c2, t) -- t = 0 gives c1, 1 gives c2
    local function ch(c, sh) return (c >> sh) & 0xFF end
    local out = 0
    for _, sh in ipairs({ 24, 16, 8 }) do
        out = out | (math.floor(ch(c1, sh) + (ch(c2, sh) - ch(c1, sh)) * t + 0.5) << sh)
    end
    return out | 0xFF
end

-- Drawing helpers on UI.dl (the current window's draw list)
function UI.rect(x1, y1, x2, y2, c, rnd) ImGui.DrawList_AddRectFilled(UI.dl, x1, y1, x2, y2, UI.a(c), rnd or 0) end
function UI.frame(x1, y1, x2, y2, c, rnd, th) ImGui.DrawList_AddRect(UI.dl, x1, y1, x2, y2, UI.a(c), rnd or 0, 0, th or 1) end
function UI.line(x1, y1, x2, y2, c, th) ImGui.DrawList_AddLine(UI.dl, x1, y1, x2, y2, UI.a(c), th or 1) end
function UI.circle(x, y, rad, c) ImGui.DrawList_AddCircleFilled(UI.dl, x, y, rad, UI.a(c)) end
function UI.ring(x, y, rad, c, th) ImGui.DrawList_AddCircle(UI.dl, x, y, rad, UI.a(c), 0, th or 1) end
function UI.tri(x1, y1, x2, y2, x3, y3, c) ImGui.DrawList_AddTriangleFilled(UI.dl, x1, y1, x2, y2, x3, y3, UI.a(c)) end
function UI.text(key, x, y, c, s)
    local f = UI.f(key)
    ImGui.DrawList_AddTextEx(UI.dl, f.font, f.size, x, y, UI.a(c), s)
end
function UI.tw(key, s) -- text width in a given font, cached
    local k = (is_xl_mode and "X" or "") .. key .. "\1" .. s
    local w = UI.cache[k]
    if not w then
        ImGui.PushFont(ctx, UI.f(key).font)
        w = ImGui.CalcTextSize(ctx, s)
        ImGui.PopFont(ctx)
        if UI.cache_n > 3000 then UI.cache, UI.cache_n = {}, 0 end
        UI.cache[k], UI.cache_n = w, UI.cache_n + 1
    end
    return w
end
-- Letter-spaced capitals for the small section labels
function UI.cap(x, y, s, c)
    local sp = 1.2 * UI.S
    for ch in s:gmatch(".") do
        UI.text("cap", x, y, c or UI.C.dim, ch)
        x = x + UI.tw("cap", ch) + sp
    end
    return x
end
function UI.spaced(key, x, y, s, c, sp)
    for ch in s:gmatch(".") do
        UI.text(key, x, y, c, ch)
        x = x + UI.tw(key, ch) + sp
    end
    return x
end

-- Icons, drawn in a 24x24 box (the same paths as the mock-up)
function UI.icon(name, x, y, sz, c)
    local k = sz / 24
    local th = math.max(1.2, 2 * k)
    local function L(a, b, c2, d) UI.line(x + a * k, y + b * k, x + c2 * k, y + d * k, c, th) end
    if name == "close" then L(6, 6, 18, 18); L(18, 6, 6, 18)
    elseif name == "pin" then
        L(8, 3, 16, 3); L(9, 3, 9, 10); L(15, 3, 15, 10); L(9, 10, 5, 15); L(15, 10, 19, 15); L(5, 15, 19, 15); L(12, 15, 12, 22)
    elseif name == "lock" then
        UI.frame(x + 4 * k, y + 11 * k, x + 20 * k, y + 21 * k, c, 2 * k, th)
        ImGui.DrawList_PathArcTo(UI.dl, x + 12 * k, y + 8 * k, 4.5 * k, math.pi, 2 * math.pi, 12)
        ImGui.DrawList_PathStroke(UI.dl, UI.a(c), 0, th)
        L(7.5, 8, 7.5, 11); L(16.5, 8, 16.5, 11)
    elseif name == "pick" then -- plectrum: a round top narrowing to the tip
        ImGui.DrawList_PathArcTo(UI.dl, x + 12 * k, y + 15 * k, 10.5 * k, math.pi * 1.16, math.pi * 1.84, 16)
        ImGui.DrawList_PathStroke(UI.dl, UI.a(c), 0, th)
        L(2.8, 10.2, 5, 16); L(5, 16, 12, 22); L(21.2, 10.2, 19, 16); L(19, 16, 12, 22)
    elseif name == "compact" then -- two arrows to the middle
        L(4, 4, 10, 10); L(10, 5, 10, 10); L(5, 10, 10, 10); L(20, 20, 14, 14); L(14, 19, 14, 14); L(19, 14, 14, 14)
    elseif name == "expand" then -- two arrows outwards
        L(4, 4, 10, 10); L(4, 9, 4, 4); L(4, 4, 9, 4); L(20, 20, 14, 14); L(20, 15, 20, 20); L(20, 20, 15, 20)
    elseif name == "diagram" then -- a chord diagram
        L(5, 4, 19, 4); L(5, 12, 19, 12); L(5, 20, 19, 20); L(5, 4, 5, 20); L(12, 4, 12, 20); L(19, 4, 19, 20)
    elseif name == "sliders" then
        L(3, 6, 13, 6); L(17, 6, 21, 6); UI.ring(x + 15 * k, y + 6 * k, 2 * k, c, th)
        L(3, 12, 7, 12); L(11, 12, 21, 12); UI.ring(x + 9 * k, y + 12 * k, 2 * k, c, th)
        L(3, 18, 15, 18); L(19, 18, 21, 18); UI.ring(x + 17 * k, y + 18 * k, 2 * k, c, th)
    elseif name == "pencil" then
        L(16.5, 3.5, 20.5, 7.5); L(16.5, 3.5, 5, 15); L(20.5, 7.5, 9, 19); L(5, 15, 4, 20); L(4, 20, 9, 19); L(13, 21, 21, 21)
    elseif name == "search" then UI.ring(x + 11 * k, y + 11 * k, 6.5 * k, c, th); L(16, 16, 20.5, 20.5)
    elseif name == "left" then L(15, 6, 9, 12); L(9, 12, 15, 18)
    elseif name == "right" then L(9, 6, 15, 12); L(15, 12, 9, 18)
    elseif name == "caret" then L(6, 9, 12, 15); L(12, 15, 18, 9)
    elseif name == "caret_up" then L(6, 15, 12, 9); L(12, 9, 18, 15)
    elseif name == "minus" then L(6, 12, 18, 12)
    elseif name == "plus" then L(6, 12, 18, 12); L(12, 6, 12, 18)
    elseif name == "rest" then -- crotchet rest
        L(10, 3, 15, 9); L(15, 9, 11, 13); L(11, 13, 16, 18); L(16, 18, 12, 17); L(12, 17, 13, 21)
    elseif name == "stop" then UI.rect(x + 6 * k, y + 6 * k, x + 18 * k, y + 18 * k, c, 1.5 * k)
    elseif name == "undo" or name == "redo" then
        local function X(v) return (name == "redo") and (24 - v) or v end
        L(X(9), 5, X(4), 10); L(X(4), 10, X(9), 15); L(X(4), 10, X(14), 10)
        local px_, py_ = 14, 10
        for i = 1, 6 do -- the curve back, as a half circle
            local an = -math.pi / 2 + i * math.pi / 6
            local nx, ny = 14 + 5 * math.cos(an), 15 + 5 * math.sin(an)
            L(X(px_), py_, X(nx), ny)
            px_, py_ = nx, ny
        end
        L(X(14), 20, X(8), 20)
    elseif name == "scale" then
        for _, p in ipairs({ { 5, 7 }, { 12, 7 }, { 19, 7 }, { 8.5, 13 }, { 15.5, 13 }, { 5, 19 }, { 12, 19 }, { 19, 19 } }) do
            UI.circle(x + p[1] * k, y + p[2] * k, 1.7 * k + 0.4, c)
        end
    elseif name == "loop" then
        L(4, 13, 4, 10); L(4, 10, 7, 7); L(7, 7, 19, 7); L(16, 4, 19, 7); L(19, 7, 16, 10)
        L(20, 11, 20, 14); L(20, 14, 17, 17); L(17, 17, 5, 17); L(8, 14, 5, 17); L(5, 17, 8, 20)
    elseif name == "play" then UI.tri(x + 7 * k, y + 4 * k, x + 20 * k, y + 12 * k, x + 7 * k, y + 20 * k, c)
    elseif name == "insert" then L(12, 3, 12, 15); L(7, 10, 12, 15); L(12, 15, 17, 10); L(4, 21, 20, 21)
    elseif name == "rhythm" then
        L(7, 4, 7, 20); L(3, 16, 7, 20); L(7, 20, 11, 16)
        L(17, 20, 17, 4); L(13, 8, 17, 4); L(17, 4, 21, 8)
    elseif name == "down" then L(12, 4, 12, 20); L(6, 14, 12, 20); L(12, 20, 18, 14)
    elseif name == "up" then L(12, 20, 12, 4); L(6, 10, 12, 4); L(12, 4, 18, 10)
    elseif name == "neckH" then UI.frame(x + 2 * k, y + 7 * k, x + 22 * k, y + 17 * k, c, 1.5 * k, th); L(8, 7, 8, 17); L(14, 7, 14, 17)
    elseif name == "neckV" then UI.frame(x + 7 * k, y + 2 * k, x + 17 * k, y + 22 * k, c, 1.5 * k, th); L(7, 8, 17, 8); L(7, 14, 17, 14)
    elseif name == "lefty" then L(12, 3, 12, 21); L(8, 7, 12, 3); L(12, 3, 16, 7); L(8, 17, 12, 21); L(12, 21, 16, 17)
    elseif name == "mirror" then L(3, 12, 21, 12); L(7, 8, 3, 12); L(3, 12, 7, 16); L(17, 8, 21, 12); L(21, 12, 17, 16)
    elseif name == "star" then
        local cx, cy = x + 12 * k, y + 12.5 * k
        local pts = {}
        for i = 0, 9 do
            local rad = (i % 2 == 0) and 10 * k or 4.2 * k
            local ang = -math.pi / 2 + i * math.pi / 5
            pts[#pts + 1] = { cx + rad * math.cos(ang), cy + rad * math.sin(ang) }
        end
        for i = 1, 10 do
            local p, q = pts[i], pts[i % 10 + 1]
            UI.tri(cx, cy, p[1], p[2], q[1], q[2], c)
        end
    elseif name == "bin" then L(4, 7, 20, 7); L(9, 7, 9, 4); L(9, 4, 15, 4); L(15, 4, 15, 7); L(6, 7, 7.5, 20)
        L(7.5, 20, 16.5, 20); L(16.5, 20, 18, 7); L(10.5, 11, 10.5, 16); L(13.5, 11, 13.5, 16)
    elseif name == "XL" then
        local w = UI.tw("cap", "XL")
        UI.text("cap", x + (sz - w) / 2, y + (sz - UI.lh("cap")) / 2, c, "XL")
    end
end

-- Widgets. All take screen coordinates; an invisible button catches the mouse.
function UI.hit(id, x, y, w, h, flags)
    ImGui.SetCursorScreenPos(ctx, x, y)
    local clicked = ImGui.InvisibleButton(ctx, id, math.max(1, w), math.max(1, h), flags or 0)
    return clicked, ImGui.IsItemHovered(ctx), ImGui.IsItemActive(ctx)
end
function UI.tip(s)
    if s and ImGui.IsItemHovered(ctx) then ImGui.SetTooltip(ctx, s) end
end
function UI.centered(key, x, y, w, h, c, s)
    UI.text(key, x + (w - UI.tw(key, s)) / 2, y + (h - UI.lh(key)) / 2, c, s)
end

-- style: nil = plain pill, "on" = chosen (accent outline), "fill" = accent button, "ghost" = outline only
function UI.pill(id, x, y, w, h, label, style, key, tip)
    local C = UI.C
    local clicked, hov, act = UI.hit(id, x, y, w, h)
    local bg, bd, fg = C.pill, C.pill_bd, C.text2
    if style == "fill" then
        bg, bd, fg = (act and UI.accent_act) or (hov and UI.accent_hov) or UI.accent, UI.accent, C.on_accent
    elseif style == "on" then
        bg, bd, fg = UI.accent_soft, UI.accent, UI.accent
    elseif hov then
        bd, fg = C.pill_hov, C.white
    end
    if style == "dim" and not hov then fg = C.dim end
    local rnd = UI.s(5)
    UI.rect(x, y, x + w, y + h, bg, rnd)
    UI.frame(x + 0.5, y + 0.5, x + w - 0.5, y + h - 0.5, bd, rnd)
    if label and label ~= "" then UI.centered(key or "body", x, y, w, h, fg, label) end
    UI.tip(tip)
    return clicked, hov
end

-- items: { {label=, icon=, w=, tip=} }; accent = selected part filled with the accent colour
function UI.seg(id, x, y, h, items, sel, key, accent)
    local C = UI.C
    local total = 2
    for _, it in ipairs(items) do total = total + it.w end
    UI.rect(x, y, x + total, y + h, accent and C.field or C.pill, UI.s(6))
    UI.frame(x + 0.5, y + 0.5, x + total - 0.5, y + h - 0.5, accent and C.line or C.pill_bd, UI.s(6))
    local cx, picked = x + 1, nil
    for i, it in ipairs(items) do
        local clicked, hov = UI.hit(id .. i, cx, y + 1, it.w, h - 2)
        if clicked and i ~= sel then picked = i end
        local on = (i == sel)
        if on then UI.rect(cx + (accent and 1 or 0), y + (accent and 2 or 1), cx + it.w - (accent and 1 or 0), y + h - (accent and 2 or 1), accent and UI.accent or C.seg_on, UI.s(5)) end
        local fg = on and (accent and C.on_accent or C.white) or (hov and C.white or C.dim)
        if it.icon then
            local isz = math.floor((h - 2) * 0.6)
            UI.icon(it.icon, cx + (it.w - isz) / 2, y + (h - isz) / 2, isz, fg)
        else
            UI.centered(on and accent and "bodyB" or (key or "body"), cx, y, it.w, h, fg, it.label)
        end
        UI.tip(it.tip)
        cx = cx + it.w
    end
    return picked, total
end

function UI.iconbtn(id, x, y, sz, icon, on, tip, col)
    local C = UI.C
    local clicked, hov = UI.hit(id, x, y, sz, sz)
    if on then UI.rect(x, y, x + sz, y + sz, C.seg_on, UI.s(5))
    elseif hov then UI.rect(x, y, x + sz, y + sz, C.hover, UI.s(5)) end
    local isz = math.floor(sz * 0.6)
    UI.icon(icon, x + (sz - isz) / 2, y + (sz - isz) / 2, isz, col or ((on or hov) and C.white or C.icon))
    UI.tip(tip)
    return clicked
end

function UI.check(id, x, y, label, value, tip)
    local C = UI.C
    local bx = UI.s(12)
    local w = bx + UI.s(6) + UI.tw("small", label)
    local clicked, hov = UI.hit(id, x, y, w, bx + UI.s(4))
    local by = y + UI.s(2)
    if value then
        UI.rect(x, by, x + bx, by + bx, UI.accent, UI.s(3))
        UI.line(x + bx * 0.22, by + bx * 0.52, x + bx * 0.42, by + bx * 0.72, C.on_accent, UI.s(2))
        UI.line(x + bx * 0.42, by + bx * 0.72, x + bx * 0.80, by + bx * 0.28, C.on_accent, UI.s(2))
    else
        UI.frame(x + 0.5, by + 0.5, x + bx - 0.5, by + bx - 0.5, hov and C.pill_hov or C.box_bd, UI.s(3), 1.5)
    end
    UI.text("small", x + bx + UI.s(6), y + (bx + UI.s(4) - UI.lh("small")) / 2, hov and C.white or C.faint, label)
    UI.tip(tip)
    if clicked then return true, not value end
    return false, value, w
end

-- A text field drawn by ImGui itself, in our colours
function UI.input(id, x, y, w, h, value, hint, key, pad_left)
    local C = UI.C
    local f = UI.f(key or "body")
    ImGui.SetCursorScreenPos(ctx, x, y)
    ImGui.PushFont(ctx, f.font)
    ImGui.PushStyleVar(ctx, ImGui.StyleVar_FramePadding, pad_left or UI.s(8), math.max(0, (h - UI.LH(key or "body")) / 2))
    ImGui.PushStyleVar(ctx, ImGui.StyleVar_FrameRounding, UI.s(5))
    ImGui.PushStyleVar(ctx, ImGui.StyleVar_FrameBorderSize, 1)
    ImGui.PushStyleColor(ctx, ImGui.Col_FrameBg, C.field)
    ImGui.PushStyleColor(ctx, ImGui.Col_FrameBgHovered, C.field)
    ImGui.PushStyleColor(ctx, ImGui.Col_FrameBgActive, C.field)
    ImGui.PushStyleColor(ctx, ImGui.Col_Border, C.line)
    ImGui.SetNextItemWidth(ctx, w)
    local changed, nv = ImGui.InputTextWithHint(ctx, id, hint or "", value or "")
    local active = ImGui.IsItemActive(ctx)
    ImGui.PopStyleColor(ctx, 4)
    ImGui.PopStyleVar(ctx, 3)
    ImGui.PopFont(ctx)
    if active then UI.frame(x + 0.5, y + 0.5, x + w - 0.5, y + h - 0.5, UI.accent, UI.s(5)) end
    return changed, nv
end

-- Button that opens a popup; draw_fn(x, y, w, h, hovered) paints its face
function UI.dropbtn(id, x, y, w, h, draw_fn, tip)
    local C = UI.C
    local clicked, hov = UI.hit(id, x, y, w, h)
    UI.rect(x, y, x + w, y + h, C.pill, UI.s(5))
    UI.frame(x + 0.5, y + 0.5, x + w - 0.5, y + h - 0.5, hov and C.pill_hov or C.pill_bd, UI.s(5))
    draw_fn(x, y, w, h, hov)
    local isz = UI.s(12)
    UI.icon("caret", x + w - isz - UI.s(7), y + (h - isz) / 2, isz, C.dim)
    UI.tip(tip)
    return clicked
end

-- Value you drag sideways or scroll; returns the new value when it changed
function UI.dragval(id, x, y, w, h, value, lo, hi, fmt, tip, speed)
    local C = UI.C
    local _, hov, act = UI.hit(id, x, y, w, h)
    local nv = value
    if act then
        local dx = ImGui.GetMouseDelta(ctx)
        UI.drag_acc = (UI.drag_acc or 0) + dx * (speed or 0.25)
        local step = (UI.drag_acc > 0) and math.floor(UI.drag_acc) or math.ceil(UI.drag_acc)
        if step ~= 0 then nv = nv + step; UI.drag_acc = UI.drag_acc - step end
    elseif hov then
        local wheel = ImGui.GetMouseWheel(ctx)
        if wheel ~= 0 then nv = nv + (wheel > 0 and 1 or -1) end
    end
    if hov or act then ImGui.SetMouseCursor(ctx, ImGui.MouseCursor_ResizeEW) end
    nv = math.max(lo, math.min(hi, nv))
    UI.rect(x, y, x + w, y + h, (hov or act) and C.seg_on or C.pill, UI.s(5))
    UI.frame(x + 0.5, y + 0.5, x + w - 0.5, y + h - 0.5, act and UI.accent or C.pill_bd, UI.s(5))
    UI.centered("monoS", x, y, w, h, C.text2, string.format(fmt, nv))
    UI.tip(tip)
    if nv ~= value then return nv end
end

-- Thin slider bar (velocity); returns the new value when it changed
function UI.minislider(id, x, y, w, value, lo, hi, tip)
    local C = UI.C
    local h = UI.s(14)
    local _, hov, act = UI.hit(id, x, y, w, h)
    local nv = value
    if act then
        local mx = ImGui.GetMousePos(ctx)
        nv = math.floor(lo + (hi - lo) * math.max(0, math.min(1, (mx - x) / w)) + 0.5)
    elseif hov then
        local wheel = ImGui.GetMouseWheel(ctx)
        if wheel ~= 0 then nv = math.max(lo, math.min(hi, nv + (wheel > 0 and 1 or -1))) end
    end
    local by = y + h / 2 - UI.s(2)
    UI.rect(x, by, x + w, by + UI.s(4), C.line, UI.s(2))
    local fx = x + w * (nv - lo) / (hi - lo)
    UI.rect(x, by, fx, by + UI.s(4), (hov or act) and UI.accent or C.faint, UI.s(2))
    if hov or act then UI.circle(fx, by + UI.s(2), UI.s(5), C.white) end
    UI.tip(tip)
    if nv ~= value then return nv end
end

-- Push/pop the theme colours for everything ImGui draws itself (combos, popups, sliders...)
function UI.PushTheme()
    local C = UI.C
    local cols = {
        { ImGui.Col_WindowBg, C.bg }, { ImGui.Col_PopupBg, C.card }, { ImGui.Col_Border, C.line },
        { ImGui.Col_Text, C.text }, { ImGui.Col_TextDisabled, C.faint },
        { ImGui.Col_FrameBg, C.pill }, { ImGui.Col_FrameBgHovered, C.seg_on }, { ImGui.Col_FrameBgActive, C.seg_on },
        { ImGui.Col_Button, C.pill }, { ImGui.Col_ButtonHovered, C.seg_on }, { ImGui.Col_ButtonActive, C.line },
        { ImGui.Col_Header, C.seg_on }, { ImGui.Col_HeaderHovered, C.popup_hi }, { ImGui.Col_HeaderActive, C.popup_hi },
        { ImGui.Col_CheckMark, UI.accent }, { ImGui.Col_SliderGrab, UI.accent }, { ImGui.Col_SliderGrabActive, UI.accent_hov },
        { ImGui.Col_Separator, C.line }, { ImGui.Col_TitleBg, C.bar }, { ImGui.Col_TitleBgActive, C.bar }, { ImGui.Col_TitleBgCollapsed, C.bar }, { ImGui.Col_TextSelectedBg, (UI.accent & 0xFFFFFF00) | 0x66 },
    }
    for _, p in ipairs(cols) do ImGui.PushStyleColor(ctx, p[1], p[2]) end
    ImGui.PushStyleVar(ctx, ImGui.StyleVar_Alpha, UI.alpha)
    ImGui.PushStyleVar(ctx, ImGui.StyleVar_WindowRounding, UI.s(10))
    ImGui.PushStyleVar(ctx, ImGui.StyleVar_FrameRounding, UI.s(5))
    ImGui.PushStyleVar(ctx, ImGui.StyleVar_PopupRounding, UI.s(6))
    ImGui.PushStyleVar(ctx, ImGui.StyleVar_GrabRounding, UI.s(4))
    ImGui.PushStyleVar(ctx, ImGui.StyleVar_WindowBorderSize, 1)
    ImGui.PushStyleVar(ctx, ImGui.StyleVar_PopupBorderSize, 1)
    ImGui.PushStyleVar(ctx, ImGui.StyleVar_FramePadding, UI.s(8), UI.s(4))
    ImGui.PushStyleVar(ctx, ImGui.StyleVar_ItemSpacing, UI.s(8), UI.s(6))
    UI.theme_n = #cols
end
function UI.PopTheme()
    ImGui.PopStyleVar(ctx, 9)
    ImGui.PopStyleColor(ctx, UI.theme_n)
end

------------------------------------------------------------------------
-- Chord facts for the read-out
------------------------------------------------------------------------
-- The chord as an array, lowest string first, always num_strings long
function UI.Frets(grip) -- of the chord at hand, or of another grip
    local frets = {}
    for f in (grip or input_chord or ""):gmatch("%S+") do frets[#frets + 1] = f end
    for i = #frets + 1, num_strings do frets[i] = "X" end
    while #frets > num_strings do table.remove(frets) end
    return frets
end

-- Name a set of notes: every note must belong to the chord, the root must sound; a missing
-- fifth is cheap, any other missing note is not; root in the bass wins ties.
function UI.Identify(notes)
    if #notes < 2 then return nil end
    local set = {}
    for _, n in ipairs(notes) do set[n % 12] = true end
    local bass = notes[1] % 12
    local best, best_root, best_type
    for ti, fo in ipairs(ChordEngine.Formulas) do
        for root = 0, 11 do
            if set[root] then
                local fset, ok = {}, true
                for _, iv in ipairs(fo.intervals) do fset[(root + iv) % 12] = true end
                for pc in pairs(set) do if not fset[pc] then ok = false break end end
                if ok then
                    local cost = (root == bass) and 0 or 5
                    for pc in pairs(fset) do
                        if not set[pc] then cost = cost + (((pc - root) % 12 == 7) and 10 or 30) end
                    end
                    cost = cost + ti * 0.01
                    if not best or cost < best then best, best_root, best_type = cost, root, ti end
                end
            end
        end
    end
    if best and best < 25 then return best_root, best_type end
end

function UI.TypeLabel(type_idx)
    local short = ChordEngine.Formulas[type_idx].short
    local p = UI.pretty_type[short]
    if p then return p end
    return short
end

-- Root + rest of the name, the notes and their intervals; cached until the chord changes
function UI.ChordInfo()
    local key = table.concat({ input_chord or "", gen_root_note, gen_chord_type_idx, #gen_voicings, UI.my_gen,
        tostring(UI.solfege), table.concat(base_notes, ","), UI.KeyOn() and (UI.prog.key_root .. ":" .. UI.prog.key_mode) or "-" }, "|")
    if UI.ci_key == key then return UI.ci end
    local frets = UI.Frets()
    local notes = {}
    for c = 1, num_strings do
        local f = tonumber(frets[c])
        if f and base_notes[num_strings + 1 - c] then notes[#notes + 1] = base_notes[num_strings + 1 - c] + f end
    end
    local info = { notes = notes }
    -- one order everywhere: my name for this grip, the chord it was picked as, its notes
    local mine = UI.MyFind(input_chord)
    if mine and mine.name then
        info.root, info.mine = mine.root, mine
        info.name_root, info.name_rest = UI.SplitName(mine.name)
    else
        for _, v in ipairs(gen_voicings) do
            if v.grip == input_chord then info.root, info.type = gen_root_note, gen_chord_type_idx break end
        end
        if not info.root then info.root, info.type = UI.Identify(notes) end
        if info.root then
            info.name_root = UI.PcName(info.root)
            info.name_rest = UI.TypeLabel(info.type)
        end
    end
    -- a grip typed or clicked on the neck gets my fingers or the engine's for that chord
    if (input_chord or "") ~= "" and not chord_fingers[input_chord] then
        local fs = info.mine and info.mine.fingers or (UI.MyFind(input_chord) or {}).fingers
        if not fs and info.root and info.type then
            for _, v in ipairs(UI.Solve(info.root, info.type)) do
                if v.grip == input_chord then fs = v.fingers break end
            end
        end
        if fs then chord_fingers[input_chord] = UI.FingerArr(fs) end
    end
    -- notes bass to top, each pitch class once, with its interval to the root
    info.parts = {}
    local seen = {}
    for _, n in ipairs(notes) do
        local pc = n % 12
        if not seen[pc] then
            seen[pc] = true
            info.parts[#info.parts + 1] = { pc = pc, name = UI.ChordNoteName(pc, info.root), iv = info.root and UI.intervals[(pc - info.root) % 12] or nil }
        end
    end
    UI.ci_key, UI.ci = key, info
    return info
end

function UI.GripDesc()
    local mn, mx, opens = 99, 0, 0
    for _, f in ipairs(UI.Frets()) do
        local n = tonumber(f)
        if n == 0 then opens = opens + 1 elseif n then mn = math.min(mn, n); mx = math.max(mx, n) end
    end
    if mx == 0 then return opens > 0 and "Open strings" or "Click the neck to build a chord" end
    if IsBarre(input_chord) then return string.format("Barre at fret %d", mn) end
    if opens > 0 and mx <= 4 then return string.format("Open position, frets 0-%d", mx) end
    if mn == mx then return "Fret " .. mn end
    return string.format("Frets %d-%d", mn, mx)
end

------------------------------------------------------------------------
-- Actions (the same work the old buttons did)
------------------------------------------------------------------------
function UI.SetStatus(msg, col, secs)
    status_message = msg
    status_color = col or UI.C.err
    status_timer = r.time_precise() + (secs or 3.0)
end

------------------------------------------------------------------------
-- My grips: the player's own layer over the engine. GTR2MIDI_MyGrips.txt next to the script,
-- not part of the ReaPack package, so updates leave it alone; made on the first save.
-- One line per grip and tuning (TAB separated):
--   tuning notes | tuning name | flags | root | type | name | grip | fingers
-- flags: "own" = an extra voicing of root + type, "default" = the voicing that chord starts
-- on; a line without flags only carries a name and/or fingers for that grip.
------------------------------------------------------------------------
UI.my_file = script_path .. separator .. "GTR2MIDI_MyGrips.txt"
UI.my, UI.my_gen = {}, 0
function UI.TuningKey(notes) return table.concat(notes or base_notes, " ") end
function UI.TuningShort(name) return ((name or ""):gsub("%s*%b()", "")) end
function UI.MyLoad()
    UI.my = {}
    UI.my_gen = UI.my_gen + 1
    local f = io.open(UI.my_file, "r")
    if not f then return end
    for line in f:lines() do
        line = line:gsub("\r$", "")
        if line ~= "" and not line:match("^#") then
            local t = {}
            for fld in (line .. "\t"):gmatch("([^\t]*)\t") do t[#t + 1] = fld end
            if (t[1] or "") ~= "" and (t[7] or "") ~= "" then
                local flags = t[3] or ""
                UI.my[#UI.my + 1] = { tk = t[1], tname = t[2], own = flags:find("own", 1, true) ~= nil,
                    default = flags:find("default", 1, true) ~= nil, root = tonumber(t[4]),
                    type = (t[5] or "") ~= "" and UI.TypeIdx(t[5]) or nil, name = (t[6] or "") ~= "" and t[6] or nil,
                    grip = t[7], fingers = (t[8] or "") ~= "" and t[8] or nil }
            end
        end
    end
    f:close()
end
function UI.MySave()
    -- an entry that says nothing any more goes
    for i = #UI.my, 1, -1 do
        local e = UI.my[i]
        if not (e.own or e.default or e.name or e.fingers) then table.remove(UI.my, i) end
    end
    UI.my_gen = UI.my_gen + 1
    local f = io.open(UI.my_file, "w")
    if not f then UI.SetStatus("Could not write GTR2MIDI_MyGrips.txt") return false end
    f:write("# TK GTR2MIDI - my grips. Written by the script: change them in the window.\n")
    f:write("# tuning notes | tuning name | flags | root | type | name | grip | fingers (TAB separated)\n")
    for _, e in ipairs(UI.my) do
        local flags = {}
        if e.own then flags[#flags + 1] = "own" end
        if e.default then flags[#flags + 1] = "default" end
        local fo = e.type and ChordEngine.Formulas[e.type]
        f:write(table.concat({ e.tk, e.tname or "", table.concat(flags, ","), e.root and tostring(e.root) or "",
            fo and fo.short or "", e.name or "", e.grip, e.fingers or "" }, "\t"), "\n")
    end
    f:close()
    return true
end
-- The entry of a grip in a tuning (the open one when tk is nil)
function UI.MyFind(grip, tk)
    if not grip or grip == "" then return nil end
    tk = tk or UI.TuningKey()
    for _, e in ipairs(UI.my) do if e.tk == tk and e.grip == grip then return e end end
end
function UI.MyEntry(grip)
    local e = UI.MyFind(grip)
    if not e then
        e = { tk = UI.TuningKey(), tname = UI.TuningShort(selected_tuning), grip = grip }
        UI.my[#UI.my + 1] = e
    end
    return e
end
-- A name as root + rest for the read-outs ("Esus#4add9" -> "E", "sus#4add9")
function UI.SplitName(name)
    local root = name:match("^([A-G][#b]?)")
    if not root then
        for _, sol in ipairs({ "Sol", "Do", "Re", "Mi", "Fa", "La", "Si" }) do
            if name:sub(1, #sol) == sol then root = sol .. (name:sub(#sol + 1, #sol + 1):match("[#b]") or "") break end
        end
    end
    if not root then return name, "" end
    return root, (name:sub(#root + 1):gsub("^%s+", ""))
end
-- What to call an entry in lists
function UI.MyLabel(e)
    if e.name then return e.name end
    if e.root and e.type then
        local t = UI.TypeLabel(e.type)
        return UI.PcName(e.root) .. t
    end
    return e.grip
end
-- The engine's voicings of root + type with mine on top: my default first, then my own grips,
-- then the engine's; a grip only once. Fingers I set win.
function UI.MyMerge(list, root, typ)
    local tk = UI.TuningKey()
    local def, mine = nil, {}
    for _, e in ipairs(UI.my) do
        if e.tk == tk and e.root == root and e.type == typ and (e.default or e.own) then
            if e.default and not def then def = e else mine[#mine + 1] = e end
        end
    end
    local at = {}
    for i, v in ipairs(list) do at[v.grip] = i end
    local out, seen = {}, {}
    local function add(v) if not seen[v.grip] then seen[v.grip] = true; out[#out + 1] = v end end
    local function from(e)
        local v = {}
        local i = at[e.grip]
        if i then for k, x in pairs(list[i]) do v[k] = x end end
        v.grip, v.own, v.default, v.engine_idx = e.grip, e.own, e.default, i
        if e.fingers then v.fingers = e.fingers end
        return v
    end
    if def then add(from(def)) end
    for _, e in ipairs(mine) do add(from(e)) end
    for i, v in ipairs(list) do
        if not seen[v.grip] then
            local e = UI.MyFind(v.grip, tk)
            local nv = {}
            for k, x in pairs(v) do nv[k] = x end
            nv.engine_idx = i
            if e and e.fingers then nv.fingers = e.fingers end
            add(nv)
        end
    end
    return out
end
-- Rebuild the builder's voicing list and keep this grip selected (0 when it is not in it)
function UI.MyRefresh(grip)
    gen_voicings = UI.Solve(gen_root_note, gen_chord_type_idx)
    gen_selected_idx = 0
    for i, v in ipairs(gen_voicings) do if v.grip == grip then gen_selected_idx = i break end end
end
function UI.MySetDefault(grip, root, typ, on)
    local tk = UI.TuningKey()
    if on then
        for _, e in ipairs(UI.my) do
            if e.tk == tk and e.root == root and e.type == typ then e.default = false end
        end
    end
    local e = UI.MyEntry(grip)
    e.root, e.type, e.default = root, typ, on
    UI.MySave()
    if root == gen_root_note and typ == gen_chord_type_idx then UI.MyRefresh(input_chord) end
    UI.SetStatus(on and (UI.MyLabel(e) .. " now starts on this grip") or "Default removed: the engine picks again", UI.C.green)
end
-- Keep a grip as one of the voicings of root + type
function UI.MyAddOwn(grip, root, typ, fingers, select)
    local e = UI.MyEntry(grip)
    e.root, e.type, e.own = root, typ, true
    if e.name and UI.MyFind(grip) == e then e.name = nil end -- it is a known chord now
    if fingers and fingers ~= "" then e.fingers = fingers end
    UI.MySave()
    if select then
        gen_root_note, gen_chord_type_idx = root, typ
        UI.MyRefresh(grip)
    elseif root == gen_root_note and typ == gen_chord_type_idx then
        UI.MyRefresh(input_chord)
    end
    UI.SetStatus("Saved as one of your " .. UI.MyLabel(e) .. " voicings", UI.C.green)
end
function UI.MyRemove(grip)
    local e = UI.MyFind(grip)
    if not e then return end
    for i, x in ipairs(UI.my) do if x == e then table.remove(UI.my, i) break end end
    UI.MySave()
    UI.MyRefresh(input_chord)
    if grip == input_chord and gen_selected_idx < 1 and e.own and #gen_voicings > 0 then
        -- the grip I was on is gone: back to the chord's default or best
        local idx = 1
        for i, v in ipairs(gen_voicings) do if v.default then idx = i break end end
        if not gen_voicings[idx].default then for i, v in ipairs(gen_voicings) do if v.best then idx = i break end end end
        gen_selected_idx = idx
        input_chord = gen_voicings[idx].grip
        local fa = UI.FingerArr(gen_voicings[idx].fingers)
        if fa then chord_fingers[input_chord] = fa end
    end
    UI.SetStatus("Removed from my grips", UI.C.green)
end
-- Load an entry of My chords into the builder
function UI.MyLoadEntry(e)
    if e.root and e.type then
        gen_root_note, gen_chord_type_idx = e.root, e.type
        UI.MyRefresh(e.grip)
    end
    input_chord, quick_chord_input, status_message = e.grip, "", ""
    local v = gen_voicings[gen_selected_idx]
    local fa = UI.FingerArr(e.fingers or (v and v.grip == e.grip and v.fingers) or nil)
    if fa then chord_fingers[e.grip] = fa end
    Preview.Chord(input_chord)
end

-- "Am7", "F#m7b5", "Do#m" (solfege too), "EMaj7 V3", "Mi m (Var2)" -> root, type (nil when unknown)
UI.type_alias = { [""] = "Maj", maj = "Maj", major = "Maj", M = "Maj", m = "m", min = "m", minor = "m", ["-"] = "m",
    maj7 = "M7", ma7 = "M7", maj9 = "M9", ["7"] = "7", dom7 = "7", ["+"] = "aug" }
function UI.ParseChord(text, loose)
    text = (text or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if loose then -- library leftovers: "(Var2)", " V3", trailing words
        text = text:gsub("%s*%b()%s*$", ""):gsub("%s+[Vv]%d+$", "")
    end
    for sol, let in pairs({ Sol = "G", Do = "C", Re = "D", Mi = "E", Fa = "F", La = "A", Si = "B" }) do
        if text:sub(1, #sol):lower() == sol:lower() and (loose or UI.solfege) then text = let .. text:sub(#sol + 1) break end
    end
    local root_str, type_str = text:match("^([A-Ga-g][#b]?)(.*)$")
    if not root_str then return nil end
    root_str = root_str:sub(1, 1):upper() .. root_str:sub(2)
    local note_map = { C = 0, ["C#"] = 1, Db = 1, D = 2, ["D#"] = 3, Eb = 3, E = 4, F = 5, ["F#"] = 6, Gb = 6,
                       G = 7, ["G#"] = 8, Ab = 8, A = 9, ["A#"] = 10, Bb = 10, B = 11, Cb = 11, Fb = 4, ["E#"] = 5, ["B#"] = 0 }
    local root = note_map[root_str]
    local target = type_str:gsub("%s+", "")
    local short = UI.type_alias[target] or UI.type_alias[target:lower()] or target
    local typ = UI.TypeIdx(short)
    if not typ then
        local t = target:lower()
        for i, fo in ipairs(ChordEngine.Formulas) do
            if fo.short:lower() == t or fo.name:lower() == t then typ = i break end
        end
    end
    return root, typ
end

-- Old voicing files (ChordVoicings_*.txt: "grip | name | fingers") into my grips. The tuning
-- comes from the file name (ChordVoicings_<tuning>.txt), else from tk_notes / Standard.
UI.shipped_voicings = { ["ChordVoicings.txt"] = true, ["ChordVoicings_DoReMi.txt"] = true }
function UI.FileTuning(filename, fallback_notes, fallback_name)
    local stem = filename:match("^ChordVoicings_(.+)%.txt$")
    if stem then
        for name, notes in pairs(tunings) do
            if SafeFileName(name) == stem then return notes, name end
        end
    end
    if fallback_notes then return fallback_notes, fallback_name end
    return tunings["Standard (EADGBE)"] or { 64, 59, 55, 50, 45, 40 }, "Standard (EADGBE)"
end
function UI.MyImportFile(path, notes, tname)
    local f = io.open(path, "r")
    if not f then return 0, 0, 0 end
    local tk, added, dup, skipped = UI.TuningKey(notes), 0, 0, 0
    for line in f:lines() do
        line = line:gsub("\r$", "")
        if not line:match("^%s*#") and line:find("|", 1, true) then
            local grip, name, fingers = line:match("^([^|]+)|([^|]+)|?(.*)$")
            if grip and name then
                local toks = {}
                for t in grip:gmatch("%S+") do toks[#toks + 1] = t:upper() end
                grip = table.concat(toks, " ")
                name = name:gsub("^%s+", ""):gsub("%s+$", ""):gsub("[\t]", " ")
                local ft = {}
                for t in (fingers or ""):gmatch("%S+") do ft[#ft + 1] = t end
                if #toks ~= #notes or name == "" then
                    skipped = skipped + 1
                elseif UI.MyFind(grip, tk) then
                    dup = dup + 1
                else
                    local root, typ = UI.ParseChord(name, true)
                    local e = { tk = tk, tname = UI.TuningShort(tname), grip = grip,
                                fingers = (#ft == #toks) and table.concat(ft, " ") or nil }
                    if root and typ then e.root, e.type, e.own = root, typ, true
                    else e.root, e.name = root, name end
                    UI.my[#UI.my + 1] = e
                    added = added + 1
                end
            end
        end
    end
    f:close()
    return added, dup, skipped
end
-- Once, at the first start of 1.1.0: every ChordVoicings_*.txt that is not ReaPack's
function UI.MyImportOld()
    r.SetExtState("TK_GTR2MIDI", "mygrips_import", "done", true)
    local total, files, i = 0, 0, 0
    repeat
        local fn = r.EnumerateFiles(script_path .. separator, i)
        if fn and fn:match("^ChordVoicings.*%.txt$") and not UI.shipped_voicings[fn] then
            local notes, tname = UI.FileTuning(fn)
            local added = UI.MyImportFile(script_path .. separator .. fn, notes, tname)
            if added > 0 then total, files = total + added, files + 1 end
        end
        i = i + 1
    until not fn
    if total > 0 then
        UI.MySave()
        UI.SetStatus(string.format("Imported %d grip%s from %d voicing file%s  -  the files are left as they were",
            total, total == 1 and "" or "s", files, files == 1 and "" or "s"), UI.C.green, 8)
    end
end
function UI.MyImportPick()
    if not r.GetUserFileNameForRead then UI.SetStatus("This REAPER has no file dialog for scripts") return end
    local ok, path = r.GetUserFileNameForRead(script_path .. separator, "Import voicing file", "txt")
    if not ok or not path or path == "" then return end
    local fn = path:match("([^/\\]+)$") or path
    local notes, tname = UI.FileTuning(fn, base_notes, selected_tuning)
    local added, dup, skipped = UI.MyImportFile(path, notes, tname)
    if added > 0 then UI.MySave() end
    if added > 0 then UI.MyRefresh(input_chord) end
    local extra = {}
    if dup > 0 then extra[#extra + 1] = string.format("%d %s already yours", dup, dup == 1 and "was" or "were") end
    if skipped > 0 then extra[#extra + 1] = string.format("%d skipped: not %d strings", skipped, #notes) end
    UI.SetStatus(string.format("Imported %d grip%s from %s%s", added, added == 1 and "" or "s", fn,
        #extra > 0 and (" (" .. table.concat(extra, ", ") .. ")") or ""), added > 0 and UI.C.green or UI.C.dim, 8)
end
-- Counts for My chords: this tuning by kind, and the other tunings
function UI.MyCounts()
    local tk = UI.TuningKey()
    local c, other = { all = 0, def = 0, own = 0, named = 0 }, {}
    for _, e in ipairs(UI.my) do
        if e.tk == tk then
            c.all = c.all + 1
            if e.default then c.def = c.def + 1 end
            if e.own then c.own = c.own + 1 end
            if e.name then c.named = c.named + 1 end
        else
            local n = e.tname ~= "" and e.tname or e.tk
            other[n] = (other[n] or 0) + 1
        end
    end
    return c, other
end

------------------------------------------------------------------------
-- Saved sequences: GTR2MIDI_Sequences.txt next to the script (not part of the ReaPack
-- package, so updates leave it alone). One per line: name TAB sequence TAB step length TAB tuning
------------------------------------------------------------------------
UI.seq_file = script_path .. separator .. "GTR2MIDI_Sequences.txt"
function UI.LoadSeqs()
    UI.seqs = {}
    local f = io.open(UI.seq_file, "r")
    if not f then return end
    for line in f:lines() do
        local name, seq, dur, tun = line:match("^([^\t]+)\t([^\t]*)\t?([^\t]*)\t?([^\t]*)")
        if name and seq and seq ~= "" then
            UI.seqs[#UI.seqs + 1] = { name = name, seq = seq, dur = dur ~= "" and dur or nil, tuning = tun ~= "" and tun or nil }
        end
    end
    f:close()
end
function UI.WriteSeqs()
    local f = io.open(UI.seq_file, "w")
    if not f then UI.SetStatus("Could not write " .. UI.seq_file) return false end
    for _, e in ipairs(UI.seqs) do
        f:write(e.name, "\t", e.seq, "\t", e.dur or "", "\t", e.tuning or "", "\n")
    end
    f:close()
    return true
end
function UI.FindSeq(name)
    for i, e in ipairs(UI.seqs) do if e.name:lower() == name:lower() then return i end end
end
-- Save the current sequence under a name (same name = overwrite), sorted by name
function UI.StoreSeq(name)
    name = (name or ""):gsub("[\t\r\n]", " "):match("^%s*(.-)%s*$")
    if name == "" or (input_sequence or "") == "" then return false end
    local e = { name = name, seq = input_sequence, dur = selected_duration, tuning = selected_tuning }
    local i = UI.FindSeq(name)
    if i then UI.seqs[i] = e else UI.seqs[#UI.seqs + 1] = e end
    table.sort(UI.seqs, function(a, b) return a.name:lower() < b.name:lower() end)
    if UI.WriteSeqs() then
        UI.seq_name = name
        UI.SetStatus("Saved \"" .. name .. "\"", UI.C.green)
    end
    return true
end
function UI.RecallSeq(i)
    local e = UI.seqs[i]
    if not e then return end
    if Preview.looping then Preview.Stop() end
    input_sequence, UI.seq_sel, UI.seq_name = e.seq, nil, e.name
    if e.dur then selected_duration = e.dur end
    local note = (e.tuning and e.tuning ~= selected_tuning) and (" - saved in " .. e.tuning .. " tuning") or ""
    UI.SetStatus("Loaded \"" .. e.name .. "\"" .. note, note ~= "" and UI.C.warn or UI.C.green)
end
function UI.DeleteSeq(i)
    local e = table.remove(UI.seqs, i)
    if e and UI.WriteSeqs() then UI.SetStatus("Deleted \"" .. e.name .. "\"", UI.C.dim) end
end
UI.LoadSeqs()

function UI.Transpose(dir)
    quick_chord_input = ""
    local steps = transpose_modes[selected_transpose_mode] or 1
    input_sequence = TransposeSequence(steps, dir)
    input_chord = TransposeChord(steps, dir)
    if show_chord then Preview.Chord(input_chord) else Preview.Sequence(input_sequence) end
end

-- mode = "chord", "seq" or "prog" (Progression is Chord mode plus the slot row)
function UI.SetMode(mode)
    if Preview.looping then Preview.Stop() end
    local was_prog = UI.prog_mode
    show_chord, show_sequence = (mode ~= "seq"), (mode == "seq")
    UI.prog_mode = (mode == "prog")
    r.SetExtState("TK_GTR2MIDI", "show_chord", tostring(show_chord), true)
    r.SetExtState("TK_GTR2MIDI", "show_sequence", tostring(show_sequence), true)
    r.SetExtState("TK_GTR2MIDI", "show_prog", tostring(UI.prog_mode), true)
    if UI.prog_mode and not was_prog then
        local P = UI.prog
        if P.sel and P.slots[P.sel] then UI.SelectSlot(P.sel, true) else P.sel = nil end
        P.last_seen = input_chord
    end
end

-- Play button: once, or round after round while Repeat is on. Each round reads the chord or
-- sequence again, so changes are heard on the next round.
function UI.PlayCurrent(start_at)
    local bpm = r.Master_GetTempo()
    if not bpm or bpm <= 0 then bpm = 120 end
    local note_s = (4 / (tonumber(selected_duration) or 4)) * 60 / bpm
    local period
    Preview.started = nil
    if UI.prog_mode then
        period = Preview.PlayChords(UI.ProgChords(), true, start_at)
    elseif UI.ChordPattern() then
        UI.RhPlay(start_at) -- loops by itself
        return
    elseif show_chord then
        if Preview.loop then
            period = math.max(note_s, 0.25)
            Preview.Play(Preview.ChordNotes(input_chord), Preview.strum, period * 0.92, nil, true, start_at)
        else
            Preview.Chord(input_chord, true)
        end
    else
        Preview.Sequence(input_sequence, true, start_at)
        period = #Preview.SequenceNotes(input_sequence) * note_s
    end
    if Preview.loop and period and period > 0 and Preview.started then
        Preview.looping, Preview.loop_at, Preview.loop_fn = true, Preview.started + period, UI.PlayCurrent
    else
        Preview.looping = false
    end
end

function UI.PickTuning(tuning_name)
    selected_tuning = tuning_name
    local src = tunings[tuning_name] or {}
    local arr = {}
    for i = 1, math.min(#src, num_strings) do arr[i] = src[i] end
    for i = #arr + 1, num_strings do arr[i] = (arr[i - 1] or 40) - 5 end
    base_notes = arr
    if use_chord_generator then RegenerateVoicings() end
end

-- Find box: parse "F#m7" (or "Fa#m7" with Do Re Mi names) into root + type and solve
function UI.Find(text)
    quick_chord_input = text
    status_message = ""
    if not text or text == "" then return end
    do
        if UI.solfege then
            for sol, let in pairs({ Sol = "G", Do = "C", Re = "D", Mi = "E", Fa = "F", La = "A", Si = "B" }) do
                if text:sub(1, #sol):lower() == sol:lower() then text = let .. text:sub(#sol + 1) break end
            end
        end
        local root_str, type_str = text:match("^%s*([A-Ga-g][#b]?)(.*)$")
        if not root_str then UI.SetStatus("Invalid root") return end
        root_str = root_str:sub(1, 1):upper() .. root_str:sub(2)
        local note_map = { C = 0, ["C#"] = 1, Db = 1, D = 2, ["D#"] = 3, Eb = 3, E = 4, F = 5, ["F#"] = 6, Gb = 6,
                           G = 7, ["G#"] = 8, Ab = 8, A = 9, ["A#"] = 10, Bb = 10, B = 11 }
        local root_idx = note_map[root_str]
        local target = type_str:gsub("%s+", "")
        if target == "" then target = "Maj" end
        local type_idx
        for i, fo in ipairs(ChordEngine.Formulas) do
            if fo.short == target then type_idx = i break end
        end
        if not type_idx then
            local t = target:lower()
            local alias = { m = 2, min = 2, ["-"] = 2, maj = 1, M = 1, maj7 = 5, maj9 = 16 }
            type_idx = alias[target] or alias[t]
            if not type_idx then
                for i, fo in ipairs(ChordEngine.Formulas) do
                    if fo.short:lower() == t or fo.name:lower() == t then type_idx = i break end
                end
            end
        end
        if root_idx and type_idx then
            gen_root_note, gen_chord_type_idx = root_idx, type_idx
            if not RegenerateVoicings() then UI.SetStatus("No voicings found") end
        else
            UI.SetStatus("Unknown chord type")
        end
    end
end

-- The name of the chord on the neck as a Cue text event (type 7, see UI.InsertProgression)
function UI.ChordCue(take, ppq)
    if not UI.prog_names then return end
    local info = UI.ChordInfo()
    if #info.notes == 0 then return end
    r.MIDI_InsertTextSysexEvt(take, false, false, ppq, 7, (info.name_root or "?") .. (info.name_rest or ""))
end
function UI.InsertChord()
    local frets = {}
    for fret in input_chord:gmatch("%S+") do frets[#frets + 1] = fret end
    if #frets ~= num_strings then
        UI.SetStatus(string.format("Chord has %d positions, tuning has %d strings", #frets, num_strings))
        return
    end
    if not r.GetSelectedTrack(0, 0) then UI.SetStatus("Select a track first") return end
    if UI.ChordPattern() then UI.InsertChordPattern(frets) return end
    -- One undo step for item + notes + cursor move
    r.Undo_BeginBlock()
    r.PreventUIRefresh(1)
    local cursor_pos = r.GetCursorPosition()
    local _, take, note_length = CreateMIDIItem("chord")
    if take then
        if insert_in_existing then
            local ppq_pos = r.MIDI_GetPPQPosFromProjTime(take, cursor_pos)
            UI.ChordCue(take, ppq_pos)
            InsertChord(take, frets, note_length, ppq_pos)
            r.SetEditCurPos(r.MIDI_GetProjTimeFromPPQPos(take, ppq_pos + note_length), true, true)
        else
            UI.ChordCue(take, 0)
            InsertChord(take, frets, note_length, 0)
            r.SetEditCurPos(r.MIDI_GetProjTimeFromPPQPos(take, note_length), true, true)
        end
    end
    r.PreventUIRefresh(-1)
    r.UpdateArrange()
    r.Undo_EndBlock("TK GTR2MIDI: Insert chord", -1)
end

-- Chord mode, STRUM = Pattern: the chord strummed to the pattern, for the pattern's bars
function UI.InsertChordPattern(frets)
    local p = UI.chord_rh
    local num, denom = GetCurrentTimeSig()
    local qn_bar = num * 4 / denom
    local len_qn = p.bars * qn_bar
    UI.prog_qn = len_qn
    r.Undo_BeginBlock()
    r.PreventUIRefresh(1)
    local cursor_pos = r.GetCursorPosition()
    local _, take = CreateMIDIItem("progression")
    if take then
        local ppq_qn = GetTakePPQ(take)
        local pos = insert_in_existing and math.floor(r.MIDI_GetPPQPosFromProjTime(take, cursor_pos) + 0.5) or 0
        local len_ppq = math.floor(len_qn * ppq_qn + 0.5)
        local art_st = {}
        UI.ChordCue(take, pos)
        for _, hit in ipairs(UI.RhHits(p, len_qn, qn_bar, true, true, Preview.ChordNotes(input_chord))) do
            local at = pos + math.floor(hit.at * ppq_qn + 0.5)
            local hl = math.floor((hit.at + hit.len) * ppq_qn + 0.5) - math.floor(hit.at * ppq_qn + 0.5)
            local nl = math.max(1, math.min(hl, pos + len_ppq - at))
            UI.ArtInsert(take, UI.ArtPlan(hit, r.MIDI_GetProjTimeFromPPQPos(take, at), r.MIDI_GetProjTimeFromPPQPos(take, at + nl), art_st))
            InsertChord(take, frets, nl, at, hit.up,
                UI.ArtVel(hit, math.max(1, math.min(127, math.floor(Preview.velocity * hit.vel + 0.5)))), hit)
        end
        UI.ArtInsert(take, UI.ArtEnd(r.MIDI_GetProjTimeFromPPQPos(take, pos + len_ppq), art_st))
        r.MIDI_Sort(take)
        r.SetEditCurPos(r.MIDI_GetProjTimeFromPPQPos(take, pos + len_ppq), true, true)
    end
    r.PreventUIRefresh(-1)
    r.UpdateArrange()
    r.Undo_EndBlock("TK GTR2MIDI: Insert chord with pattern", -1)
end

function UI.InsertSequence()
    if not r.GetSelectedTrack(0, 0) then UI.SetStatus("Select a track first") return end
    r.Undo_BeginBlock()
    r.PreventUIRefresh(1)
    local cursor_pos = r.GetCursorPosition()
    local _, take, note_length = CreateMIDIItem("sequence")
    if take then
        local note_count = 0
        for _ in input_sequence:gmatch("([^-]+)") do note_count = note_count + 1 end
        local ppq_pos = insert_in_existing and r.MIDI_GetPPQPosFromProjTime(take, cursor_pos) or 0
        InsertSequence(take, input_sequence, note_length, ppq_pos)
        r.SetEditCurPos(r.MIDI_GetProjTimeFromPPQPos(take, ppq_pos + note_length * note_count), true, true)
    end
    r.PreventUIRefresh(-1)
    r.UpdateArrange()
    r.Undo_EndBlock("TK GTR2MIDI: Insert sequence", -1)
end

-- Sequence steps as a list: { tok=, s=, f= } (legacy fret-only tokens use the selected string)
function UI.Steps()
    local steps = {}
    for tok in (input_sequence or ""):gmatch("([^-]+)") do
        local s, f = tok:match("^%s*(%d+)%s*:%s*(%-?%d+)%s*$")
        if IsRest(tok) then
            steps[#steps + 1] = { tok = "R", rest = true }
        else
            if s then s, f = tonumber(s), tonumber(f) else s, f = selected_string, tonumber(tok) end
            steps[#steps + 1] = { tok = tok, s = s, f = f }
        end
    end
    return steps
end
function UI.SetSteps(steps)
    local out = {}
    for _, st in ipairs(steps) do out[#out + 1] = st.tok end
    input_sequence = table.concat(out, "-")
end

------------------------------------------------------------------------
-- The neck: one geometry for drawing and clicking, horizontal or vertical,
-- left-handed (strings flipped) and mirrored (frets run right to left).
-- c = string in chord order (1 = lowest), f = fret (0 = open).
------------------------------------------------------------------------
function Neck.Geometry(x, y, w, vertical)
    local s = UI.s
    local n = num_strings
    local G = { vertical = vertical, n = n, lefty = is_left_handed, dir = 1, open = s(26), nut = s(5) }
    G.gap = vertical and s(30) or s(26)
    Neck.from = math.max(0, math.min(Neck.frets - Neck.span, math.floor(Neck.from)))
    G.lo, G.hi = Neck.from + 1, Neck.from + Neck.span
    G.q0 = 2 ^ (-Neck.from / 12)
    G.k = 1 / (G.q0 - 2 ^ (-(G.hi + 0.45) / 12))
    if vertical then
        G.names = s(18)                  -- row with string names above the open zone
        G.numw  = s(24)                  -- column with fret numbers left of the board
        G.len   = s(340)
        G.w     = G.numw + n * G.gap + s(4) + s(22)
        G.h     = G.names + G.open + G.nut + G.len + s(4)
        G.x, G.y = x + math.max(0, (w - G.w) / 2), y
        G.cr0   = G.x + G.numw
        G.ax    = G.y + G.names + G.open + G.nut
    else
        local names = s(18)
        G.w, G.h = w, s(4) + n * G.gap + s(22) + s(16)
        G.x, G.y = x, y
        G.cr0 = y + s(4)
        G.len = w - names - G.open - G.nut - s(4)
        if is_mirror_mode then
            G.dir = -1
            G.ax = x + w - names - G.open - G.nut
            G.names_x = x + w - names
        else
            G.ax = x + names + G.open + G.nut
            G.names_x = x
        end
        G.names = names
    end
    return G
end

function Neck.P(G, f) -- distance of fret wire f from the nut (real guitar spacing)
    return G.len * (G.q0 - 2 ^ (-f / 12)) * G.k
end

function Neck.In(G, f) return f == 0 or (f >= G.lo and f <= G.hi) end
-- Shift the view. auto = it followed a chord or step, so it may go home by itself
Neck.auto = Neck.from == 0
function Neck.Shift(from, auto)
    from = math.max(0, math.min(Neck.frets - Neck.span, math.floor(from + 0.5)))
    Neck.auto = auto or from == 0
    if not auto then Neck.before = nil end -- shifted by hand while playing: it stays there
    if from == Neck.from then return end
    Neck.from = from
    if auto and Neck.before then return end -- only following what plays: nothing to remember
    r.SetExtState("TK_GTR2MIDI", "neck_from", auto and "0" or tostring(from), true)
end
-- Bring frets lo..hi into view. What fits on frets 1-12 goes back there, unless the user shifted
-- the neck and it is in view already
function Neck.Show(lo, hi)
    local seen = lo > Neck.from and hi <= Neck.from + Neck.span
    if hi <= Neck.span then
        if Neck.auto or not seen then Neck.Shift(0, true) end
    elseif not seen then
        if hi - lo >= Neck.span then -- too wide to see at once: only when all of it is out of view
            if lo > Neck.from + Neck.span or hi <= Neck.from then Neck.Shift(lo - 1, true) end
        else Neck.Shift((lo + hi - Neck.span) / 2, true) end
    end
end
function Neck.Range(list)
    local lo, hi
    for _, f in ipairs(list) do
        if f and f > 0 and f <= Neck.frets then lo = math.min(lo or f, f); hi = math.max(hi or f, f) end
    end
    return lo, hi
end
-- While a progression plays the neck shows the chord that sounds: Neck.shown = { grip, slot }, or
-- nil for the chord at hand (also when the slot that plays is the selected one, so it stays editable)
function Neck.Playing()
    local step = nil
    if UI.prog_mode and Preview.tl and Preview.tl.prog then
        step = Preview.CurrentStep()
        if step and not UI.prog.slots[step] then step = nil end -- (0 = a pattern on the selected slot)
    end
    if not step then
        Neck.shown = nil
        if Neck.before then -- done: back to where the neck was
            Neck.from, Neck.auto, Neck.key = Neck.before.from, Neck.before.auto, Neck.before.key
        end
        Neck.before, Neck.following = nil, nil
        return
    end
    if not Neck.following then
        Neck.following = true
        Neck.before = { from = Neck.from, auto = Neck.auto, key = Neck.key }
    end
    local sl = UI.prog.slots[step]
    if step == UI.prog.sel then Neck.shown = nil
    elseif (sl.grip or "") ~= "" then Neck.shown = { grip = sl.grip, slot = step }
        if not chord_fingers[sl.grip] then chord_fingers[sl.grip] = UI.FingerArr(sl.fingers) end
    end -- an empty slot is a rest: the last chord stays
end
-- What the neck shows now; Follow shifts along when that changes
function Neck.Key(mode)
    if mode == "chord" then return "c" .. (Neck.shown and Neck.shown.grip or input_chord or "") end
    return "s" .. (input_sequence or "")
end
function Neck.Follow(mode)
    Neck.Playing()
    local key = Neck.Key(mode)
    local first = Neck.key == nil
    local changed = key ~= Neck.key
    Neck.key = key
    if first and Neck.from > 0 then -- a remembered place wins over the first chord
        Neck.sel = UI.seq_sel
        return
    end
    if mode == "chord" then
        if not changed then return end
        local list = {}
        for _, f in ipairs(UI.Frets(Neck.shown and Neck.shown.grip)) do list[#list + 1] = tonumber(f) or 0 end
        local lo, hi = Neck.Range(list)
        if lo then Neck.Show(lo, hi) end
        return
    end
    local steps = UI.Steps()
    if changed then
        local list, some = {}, false
        for _, st in ipairs(steps) do
            local f = st.f or 0
            list[#list + 1] = f
            if f > Neck.from and f <= Neck.from + Neck.span then some = true end
        end
        local lo, hi = Neck.Range(list)
        -- editing a riff leaves a place you chose alone, as long as a part of the riff is there
        if lo and (Neck.auto or not some) then Neck.Show(lo, hi) end
    end
    -- the step that sounds, else the one just selected
    local playing = Preview.CurrentStep()
    local at = playing
    if not playing and (changed or UI.seq_sel ~= Neck.sel) then at = UI.seq_sel end
    Neck.sel = UI.seq_sel
    local f = at and steps[at] and steps[at].f
    if f and f > 0 and f <= Neck.frets and (f <= Neck.from or f > Neck.from + Neck.span) then Neck.Show(f, f) end
end

function Neck.Slot(G, c) -- 0-based row/column of string c
    if G.vertical then return G.lefty and (G.n - c) or (c - 1) end
    return G.lefty and (c - 1) or (G.n - c)
end

function Neck.At(G, c, f) -- screen position of string c, fret f
    local across = G.cr0 + (Neck.Slot(G, c) + 0.5) * G.gap
    local along
    if f == 0 then along = G.ax - G.dir * (G.nut + G.open / 2)
    else along = G.ax + G.dir * (Neck.P(G, f - 1) + Neck.P(G, f)) / 2 end
    if G.vertical then return across, along end
    return along, across
end

function Neck.Hit(G, mx, my)
    local along, across = mx, my
    if G.vertical then along, across = my, mx end
    local k = math.floor((across - G.cr0) / G.gap)
    if k < 0 or k >= G.n then return nil end
    local c
    if G.vertical then c = G.lefty and (G.n - k) or (k + 1)
    else c = G.lefty and (k + 1) or (G.n - k) end
    local d = (along - G.ax) * G.dir
    if d < 0 then
        if d >= -(G.open + G.nut) then return c, 0 end
        return nil
    end
    for f = G.lo, G.hi do
        if d <= Neck.P(G, f) then return c, f end
    end
    return nil
end

Neck.marks = { 3, 5, 7, 9, 12, 15, 17, 19, 21, 24 }
Neck.is_mark = {}
for _, f in ipairs(Neck.marks) do Neck.is_mark[f] = true end
-- A note on a fret that is out of view: an arrow at that end of the board
function Neck.Beyond(G, c, f, col)
    local s = UI.s
    local low = f < G.lo
    local across = G.cr0 + (Neck.Slot(G, c) + 0.5) * G.gap
    local al = low and (G.ax + G.dir * s(6)) or (G.ax + G.dir * (G.len - s(6)))
    local d = G.dir * (low and -1 or 1) * s(5)
    if G.vertical then UI.tri(across - s(5), al - d, across + s(5), al - d, across, al + d, col)
    else UI.tri(al - d, across - s(5), al - d, across + s(5), al + d, across, col) end
end
-- The whole neck in small, with the part in view; click or drag to shift
function Neck.Strip(G, mode)
    local s, C = UI.s, UI.C
    local th = s(12)
    local x1, y1, x2, y2
    if G.vertical then x1, y1 = G.cr0 + G.n * G.gap + s(12), G.ax; x2, y2 = x1 + th, G.ax + G.len
    else x1, x2 = math.min(G.ax, G.ax + G.dir * G.len), math.max(G.ax, G.ax + G.dir * G.len); y1 = G.cr0 + G.n * G.gap + s(22); y2 = y1 + th end
    local L = G.len
    local k = 1 / (1 - 2 ^ (-(Neck.frets + 0.45) / 12))
    local function at(f) return L * (1 - 2 ^ (-f / 12)) * k end
    local function R(a, b) -- along a..b to a screen rect
        if G.vertical then return x1, y1 + a, x2, y1 + b end
        if G.dir < 0 then return x2 - b, y1, x2 - a, y2 end
        return x1 + a, y1, x1 + b, y2
    end
    local _, hov, act = UI.hit("##neck_strip", x1, y1, x2 - x1, y2 - y1)
    UI.tip("The whole neck. Drag the frame, or click where you want to be.\nThe mouse wheel over the neck shifts it too.")
    local a, b = at(Neck.from), at(Neck.from + Neck.span)
    if act then
        local mx, my = ImGui.GetMousePos(ctx)
        local al = ((G.vertical and my or mx) - G.ax) * G.dir
        -- hold the frame where it was taken; a click beside it centres it there
        if not Neck.grab then Neck.grab = (al >= a and al <= b) and al - a or (b - a) / 2 end
        local best, dist
        for f = 0, Neck.frets - Neck.span do
            local d = math.abs(at(f) - (al - Neck.grab))
            if not dist or d < dist then best, dist = f, d end
        end
        if best ~= Neck.from then Neck.Shift(best); a, b = at(Neck.from), at(Neck.from + Neck.span) end
    else Neck.grab = nil end
    if hov or act then ImGui.SetMouseCursor(ctx, ImGui.MouseCursor_Hand) end
    UI.rect(x1, y1, x2, y2, C.field, s(3))
    for f = 1, Neck.frets do
        local a1, b1, a2, b2 = R(at(f), at(f))
        UI.line(a1 + 1, G.vertical and b1 or b1 + 1, G.vertical and a2 - 1 or a2 + 1, G.vertical and b2 or b2 - 1, Neck.is_mark[f] and C.pill_hov or C.line, 1)
    end
    local vx1, vy1, vx2, vy2 = R(a, b)
    UI.rect(vx1, vy1, vx2, vy2, UI.accent_soft, s(3))
    UI.frame(vx1 + 0.5, vy1 + 0.5, vx2 - 0.5, vy2 - 0.5, (act or hov) and C.white or UI.accent, s(3))
    -- the notes, small
    local function dot(c, f, col)
        if f < 1 or f > Neck.frets then return end
        local al = (at(f - 1) + at(f)) / 2
        local ac = s(2) + (th - s(4)) * (Neck.Slot(G, c) + 0.5) / G.n
        local px1, py1, px2 = R(al, al)
        if G.vertical then UI.circle(x1 + ac, py1, s(1.7), col) else UI.circle(px1, y1 + ac, s(1.7), col) end
    end
    if mode == "chord" then
        local fr = UI.Frets(Neck.shown and Neck.shown.grip)
        for c = 1, G.n do local f = tonumber(fr[c]); if f then dot(c, f, C.text) end end
    else
        for _, st in ipairs(UI.Steps()) do if st.s and st.f and st.s <= G.n then dot(G.n + 1 - st.s, st.f, C.text) end end
    end
end

function Neck.Dot(x, y, R, fill, txt_col, label, root, ring)
    local s = UI.s
    if root then
        UI.rect(x - R + 1, y - R + 2, x + R + 1, y + R + 2, 0x00000070, R * 0.45)
        UI.rect(x - R, y - R, x + R, y + R, fill, R * 0.45)
        UI.frame(x - R, y - R, x + R, y + R, 0xFFFFFFFF, R * 0.45, s(2))
    else
        UI.circle(x + 1, y + 2, R, 0x00000070)
        UI.circle(x, y, R, fill)
        UI.ring(x, y, R, ring or 0xFFFFFF59, ring and s(2) or 1)
    end
    if label and label ~= "" then UI.centered("dot", x - R, y - R, 2 * R, 2 * R, txt_col, label) end
end

function Neck.Draw(G, mode)
    local s, C = UI.s, UI.C
    local n = G.n
    local board_a1 = G.ax
    local board_a2 = G.ax + G.dir * G.len
    local a_lo, a_hi = math.min(board_a1, board_a2), math.max(board_a1, board_a2)
    local c_lo, c_hi = G.cr0, G.cr0 + n * G.gap
    local function R(al1, cr1, al2, cr2) -- along/across rect to screen rect
        if G.vertical then return cr1, al1, cr2, al2 end
        return al1, cr1, al2, cr2
    end
    local function Lalong(al, cr1, cr2, col, th) -- line across the board at 'al'
        if G.vertical then UI.line(cr1, al, cr2, al, col, th) else UI.line(al, cr1, al, cr2, col, th) end
    end
    -- wood with a soft fall-off across the strings and a faint grain along the neck
    do
        local x1, y1, x2, y2 = R(a_lo, c_lo, a_hi, c_hi)
        local top, bot = UI.a(0x432A1CFF), UI.a(0x331F15FF)
        if G.vertical then
            ImGui.DrawList_AddRectFilledMultiColor(UI.dl, x1, y1, x2, y2, top, bot, bot, top)
        else
            ImGui.DrawList_AddRectFilledMultiColor(UI.dl, x1, y1, x2, y2, top, top, bot, bot)
        end
        local step = s(6)
        for o = step, (c_hi - c_lo) - 1, step do
            local cr = c_lo + o
            local col = ((o // step) % 3 == 0) and 0x00000014 or 0x0000000A
            if G.vertical then UI.line(cr, a_lo + 1, cr, a_hi - 1, col) else UI.line(a_lo + 1, cr, a_hi - 1, cr, col) end
        end
        UI.frame(x1, y1, x2, y2, 0x00000090, 0, 1)
    end
    -- inlays
    local mid = (c_lo + c_hi) / 2
    for _, f in ipairs(Neck.marks) do
        if f >= G.lo and f <= G.hi then
            local al = G.ax + G.dir * (Neck.P(G, f - 1) + Neck.P(G, f)) / 2
            local list = (f % 12 == 0) and { mid - G.gap, mid + G.gap } or { mid }
            for _, cr in ipairs(list) do
                local px, py = al, cr
                if G.vertical then px, py = cr, al end
                UI.circle(px, py, s(5), 0xE6DFD2C8)
            end
        end
    end
    -- fret wires
    for f = G.lo, G.hi do
        local al = G.ax + G.dir * Neck.P(G, f)
        Lalong(al + G.dir, c_lo, c_hi, 0x00000066, s(1))
        Lalong(al, c_lo, c_hi, C.fret, s(2))
    end
    -- nut
    do
        local x1, y1, x2, y2 = R(math.min(G.ax, G.ax - G.dir * G.nut), c_lo - s(2), math.max(G.ax, G.ax - G.dir * G.nut), c_hi + s(2))
        if Neck.from == 0 then UI.rect(x1, y1, x2, y2, C.nut, s(1))
        else
            UI.rect(x1, y1 + s(2), x2, y2 - s(2), C.card)
            Lalong(G.ax, c_lo, c_hi, C.fret, s(2))
        end
    end
    -- strings, names
    local open_from = G.ax - G.dir * (G.nut + G.open)
    for c = 1, n do
        local th = (string_thicknesses[c] or 1.5) * 0.85 * UI.S + 0.4
        local col = (th >= 1.9 * UI.S) and C.wound or C.plain
        local cr = G.cr0 + (Neck.Slot(G, c) + 0.5) * G.gap
        local e = board_a2
        if G.vertical then
            UI.line(cr + 1, open_from, cr + 1, e, 0x00000080, th)
            UI.line(cr, open_from, cr, e, col, th)
            local name = GetNoteName(base_notes[n + 1 - c] or 40)
            UI.centered("monoS", cr - G.gap / 2, G.y, G.gap, G.names, C.faint, name)
        else
            UI.line(open_from, cr + 1, e, cr + 1, 0x00000080, th)
            UI.line(open_from, cr, e, cr, col, th)
            local name = GetNoteName(base_notes[n + 1 - c] or 40)
            UI.centered("monoS", G.names_x, cr - G.gap / 2, G.names, G.gap, C.faint, name)
        end
    end
    -- fret numbers
    for f = 0, G.hi do
        if Neck.In(G, f) then
        local mark = Neck.is_mark[f]
        local col = mark and C.fretnum or C.fretnum_off
        local x, y = Neck.At(G, 1, f)
        if G.vertical then
            UI.centered("monoS", G.x, y - G.gap / 2, G.numw, G.gap, col, tostring(f))
        else
            UI.centered("monoS", x - s(12), c_hi + s(3), s(24), s(18), col, tostring(f))
        end
        end
    end

    Neck.Strip(G, mode)
    -- mouse: one invisible button over the whole neck
    ImGui.SetCursorScreenPos(ctx, G.x, G.y)
    ImGui.InvisibleButton(ctx, "##neck", math.max(1, G.w - (G.vertical and s(22) or 0)), math.max(1, G.h - (G.vertical and 0 or s(16))),
        ImGui.ButtonFlags_MouseButtonLeft | ImGui.ButtonFlags_MouseButtonRight)
    local hov = ImGui.IsItemHovered(ctx)
    local hc, hf
    if hov then
        local wheel = ImGui.GetMouseWheel(ctx) -- up = up the neck; small steps of a touchpad add up
        if wheel ~= 0 then
            Neck.roll = (Neck.roll or 0) + wheel
            local st = Neck.roll >= 0 and math.floor(Neck.roll) or math.ceil(Neck.roll)
            if st ~= 0 then Neck.roll = Neck.roll - st; Neck.Shift(Neck.from + st) end
        end
        local mx, my = ImGui.GetMousePos(ctx)
        hc, hf = Neck.Hit(G, mx, my)
        if hc then
            ImGui.SetMouseCursor(ctx, ImGui.MouseCursor_Hand)
            local left, right = ImGui.IsItemClicked(ctx, 0), ImGui.IsItemClicked(ctx, 1)
            if left or right then
                if mode == "chord" and Neck.shown then -- another slot's chord: do not edit it by accident
                    Preview.Stop()
                    Neck.shown = nil
                    UI.SetStatus("Stopped: the neck shows your own slot again")
                elseif mode == "chord" then
                    local before = input_chord
                    Neck.ChordClick(hc, hf, right)
                    Neck.key = Neck.Key(mode) -- the neck stays where you click
                    if left then Preview.AfterClick(true, before) end
                else
                    local before = input_sequence
                    Neck.SeqClick(hc, hf, right)
                    Neck.key, Neck.sel = Neck.Key(mode), UI.seq_sel
                    if left then Preview.AfterClick(false, before) end
                end
            end
        end
    end

    local R0 = s(11)
    local occupied = {}
    -- the key's notes as small dots under everything else (the tonic in the accent colour)
    if UI.KeyOn() and UI.neck_scale then
        local set, tonic = UI.ScaleSet(), UI.prog.key_root
        for c = 1, n do
            local base = base_notes[n + 1 - c]
            if base then
                for f = 0, G.hi do
                    local pc = (base + f) % 12
                    if set[pc] and Neck.In(G, f) then
                        local x, y = Neck.At(G, c, f)
                        if pc == tonic then UI.circle(x, y, R0 * 0.36, (UI.accent & 0xFFFFFF00) | 0xC0)
                        else UI.circle(x, y, R0 * 0.3, 0xFFFFFF48) end
                    end
                end
            end
        end
    end
    if mode == "chord" then
        local shown = Neck.shown and UI.prog.slots[Neck.shown.slot] and Neck.shown
        local grip = shown and shown.grip or input_chord
        local frets = UI.Frets(grip)
        local info = shown and UI.SlotInfo(UI.prog.slots[shown.slot]) or UI.ChordInfo()
        local fingers = shown and UI.FingerArr(UI.prog.slots[shown.slot].fingers) or chord_fingers[grip]
        -- the strings that sound, from the finger to the end of the board
        for c = 1, n do
            local f, base = tonumber(frets[c]), base_notes[n + 1 - c]
            local g = (f and base) and Preview.Glow(c, base + f) or 0
            if g > 0 then
                local x, y = Neck.At(G, c, math.max(0, math.min(G.hi, (f > 0 and f < G.lo) and G.lo or f)))
                local col = (UI.accent & 0xFFFFFF00) | math.floor(200 * g)
                if G.vertical then UI.line(x, y, x, board_a2, col, s(3)) else UI.line(x, y, board_a2, y, col, s(3)) end
            end
        end
        -- barre: finger 1 on one fret over several strings
        if fingers and IsBarre(grip) then
            local bf, c1, c2
            for c = 1, n do
                if fingers[c] == 1 and tonumber(frets[c]) and tonumber(frets[c]) > 0 then
                    bf = tonumber(frets[c]); c1 = c1 or c; c2 = c
                end
            end
            if bf and c1 ~= c2 and Neck.In(G, bf) then
                local xa, ya = Neck.At(G, c1, bf)
                local xb, yb = Neck.At(G, c2, bf)
                local bw = R0 * 0.75
                if G.vertical then
                    UI.rect(math.min(xa, xb), ya - bw, math.max(xa, xb), ya + bw, (finger_colors[1] & 0xFFFFFF00) | 0xD0, bw)
                else
                    UI.rect(xa - bw, math.min(ya, yb), xa + bw, math.max(ya, yb), (finger_colors[1] & 0xFFFFFF00) | 0xD0, bw)
                end
            end
        end
        for c = 1, n do
            local fv = frets[c]
            local note = base_notes[n + 1 - c]
            local x, y = Neck.At(G, c, 0)
            if fv == "X" or not tonumber(fv) then
                local h = R0 * 0.45
                UI.line(x - h, y - h, x + h, y + h, C.mute, s(2))
                UI.line(x - h, y + h, x + h, y - h, C.mute, s(2))
            else
                local f = tonumber(fv)
                local pc = (note + f) % 12
                local is_root = info.root ~= nil and pc == info.root
                x, y = Neck.At(G, c, f)
                occupied[c .. ":" .. f] = true
                local glow = Neck.In(G, f) and Preview.Glow(c, note + f) or 0
                if glow > 0 then -- sounding: a glow around the dot
                    local r1 = (f == 0) and R0 * 0.62 or R0
                    local ac = UI.accent & 0xFFFFFF00
                    UI.circle(x, y, r1 + s(8), ac | math.floor(0x58 * glow))
                    UI.circle(x, y, r1 + s(4), ac | math.floor(0xD0 * glow))
                end
                if not Neck.In(G, f) then Neck.Beyond(G, c, f, finger_colors[fingers and fingers[c] or 0] or C.pearl)
                elseif f == 0 then
                    local rr = R0 * 0.62
                    if is_root then UI.frame(x - rr, y - rr, x + rr, y + rr, C.open_ring, s(3), s(2))
                    else UI.ring(x, y, rr, C.open_ring, s(2)) end
                else
                    local fing = fingers and fingers[c]
                    if fing and finger_colors[fing] then
                        Neck.Dot(x, y, R0, finger_colors[fing], fing == 4 and C.on_accent or C.neck_ink, tostring(fing), is_root)
                    else
                        Neck.Dot(x, y, R0, C.pearl, C.on_accent, UI.PcName(pc), is_root)
                    end
                end
            end
        end
    else
        local steps = UI.Steps()
        local playing = Preview.CurrentStep()
        for i, st in ipairs(steps) do
            if st.s and st.f and st.s >= 1 and st.s <= n and st.f >= 0 and not Neck.In(G, st.f) then
                Neck.Beyond(G, n + 1 - st.s, st.f, UI.accent)
            elseif st.s and st.f and st.s >= 1 and st.s <= n and st.f >= 0 and st.f <= Neck.frets then
                local c = n + 1 - st.s
                local x, y = Neck.At(G, c, st.f)
                occupied[c .. ":" .. st.f] = true
                local sel = (i == UI.seq_sel)
                if i == playing then -- sounding now: a glow around the dot
                    UI.circle(x, y, R0 + s(7), (UI.accent & 0xFFFFFF00) | 0x40)
                    UI.circle(x, y, R0 + s(4), (UI.accent & 0xFFFFFF00) | 0x70)
                end
                if st.f == 0 then
                    UI.circle(x, y, R0, C.bg)
                    UI.ring(x, y, R0 - 1, UI.accent, s(2))
                    if sel then UI.ring(x, y, R0 + s(2), C.white, s(2)) end
                    UI.centered("dot", x - R0, y - R0, 2 * R0, 2 * R0, UI.accent, tostring(i))
                else
                    Neck.Dot(x, y, R0, UI.accent, C.on_accent, tostring(i), false, sel and C.neck_ink or nil)
                end
            end
        end
    end
    -- hover ghost with the note you would get
    if hc and not (mode == "chord" and Neck.shown) and not occupied[hc .. ":" .. hf] then
        local x, y = Neck.At(G, hc, hf)
        local note = (base_notes[n + 1 - hc] or 40) + hf
        local gc = (hf == 0) and C.ghost or 0xFFFFFF00 -- an open string sits on the card, not on the wood
        UI.circle(x, y, R0, gc | 0x1C)
        UI.ring(x, y, R0, gc | 0x70, 1)
        UI.centered("dot", x - R0, y - R0, 2 * R0, 2 * R0, gc | 0xC0, UI.PcName(note))
    end
end

function Neck.ChordClick(c, f, right)
    local frets = UI.Frets()
    if right then
        frets[c] = "X"
    elseif f == 0 then
        frets[c] = (frets[c] == "0") and "X" or "0"
    else
        frets[c] = (frets[c] == tostring(f)) and "X" or tostring(f)
    end
    input_chord = table.concat(frets, " ")
    status_message = ""
end

function Neck.SeqClick(c, f, right)
    local s = num_strings + 1 - c
    local steps = UI.Steps()
    if right then
        for i, st in ipairs(steps) do
            if st.s == s and st.f == f then
                table.remove(steps, i)
                if UI.seq_sel and UI.seq_sel >= i then UI.seq_sel = math.max(1, UI.seq_sel - 1) end
                break
            end
        end
    else
        -- after the selected step (editing the middle of a riff), else at the end
        local at = (UI.seq_sel and UI.seq_sel < #steps) and UI.seq_sel + 1 or #steps + 1
        table.insert(steps, at, { tok = s .. ":" .. f })
        UI.seq_sel = at
    end
    UI.SetSteps(steps)
    selected_string = s
end

------------------------------------------------------------------------
-- Window sections
------------------------------------------------------------------------
function UI.Card(x1, y1, x2, y2)
    UI.rect(x1, y1, x2, y2, UI.C.card, UI.s(8))
    UI.frame(x1 + 0.5, y1 + 0.5, x2 - 0.5, y2 - 0.5, UI.C.line, UI.s(8))
end

function UI.TitleBar(x, y, W)
    local s, C = UI.s, UI.C
    local h = s(42)
    UI.line(x, y + h - 0.5, x + W, y + h - 0.5, C.line2)
    local ty = y + (h - UI.lh("logo")) / 2
    UI.text("logo", x + s(14), ty, C.logo, "TK")
    local lx = UI.spaced("logo", x + s(14) + UI.tw("logo", "TK") + s(6), ty, "GTR2MIDI", C.text, 2 * UI.S)
    -- undo / redo for the mode on screen
    local ub = s(26)
    local ux, uy = lx + s(14), y + (h - ub) / 2
    local can_u, can_r = UI.HistCan(-1), UI.HistCan(1)
    if UI.iconbtn("##undo", ux, uy, ub, "undo", false, can_u and "Undo" or "Nothing to undo", (not can_u) and C.pill_bd or nil) and can_u then
        UI.HistGo(-1)
    end
    if UI.iconbtn("##redo", ux + ub + s(2), uy, ub, "redo", false, can_r and "Redo" or "Nothing to redo", (not can_r) and C.pill_bd or nil) and can_r then
        UI.HistGo(1)
    end
    -- mode switch in the middle
    local items = { { label = "Chord", w = s(70), tip = "Build chords and insert them" },
                    { label = "Sequence", w = s(84), tip = "Click notes one by one and insert them as a line" },
                    { label = "Progression", w = s(96), tip = "A row of chords, one per bar (or longer, or shorter)" } }
    local segw = s(70) + s(84) + s(96) + 2
    local cur = (UI.prog_mode and 3) or (show_chord and 1) or 2
    local pick = UI.seg("##mode", x + (W - segw) / 2, y + (h - s(28)) / 2, s(28), items, cur, "body", true)
    if pick then UI.SetMode(({ "chord", "seq", "prog" })[pick]) end
    -- window buttons, right to left
    local ib = s(26)
    local by = y + (h - ib) / 2
    local rx = x + W - s(10) - ib
    local keep = true
    if UI.iconbtn("##close", rx, by, ib, "close", false, "Close (Esc)") then keep = false end
    UI.line(rx - s(5), y + s(12), rx - s(5), y + h - s(12), C.pill_bd)
    rx = rx - s(10) - ib
    if UI.iconbtn("##settings", rx, by, ib, "sliders", show_settings_window, "Settings") then
        show_settings_window = not show_settings_window
        if show_settings_window then
            settings_next_pos = { x = rx - s(300), y = y + h + s(4) }
        end
    end
    rx = rx - s(2) - ib
    local art_used = false
    for _, k in ipairs(UI.art_kinds) do if UI.art[k.id].mode ~= "short" then art_used = true end end
    if UI.iconbtn("##articulations", rx, by, ib, "pick", UI.art_win,
        "Guitar VST articulations: chuck (X), palm mute (M) and harmonic (H)\n" .. UI.ArtSummary(),
        art_used and UI.accent or nil) then
        UI.ArtToggle(rx - s(330), y + h + s(4))
    end
    rx = rx - s(2) - ib
    if UI.iconbtn("##nomove", rx, by, ib, "lock", is_nomove, is_nomove and "Window is locked in place" or "Lock window position",
        is_nomove and UI.accent or nil) then is_nomove = not is_nomove end
    rx = rx - s(2) - ib
    if UI.iconbtn("##pin", rx, by, ib, "pin", is_pinned, is_pinned and "Stays on top" or "Keep on top",
        is_pinned and UI.accent or nil) then is_pinned = not is_pinned end
    if UI.prog_mode then
        rx = rx - s(2) - ib
        if UI.iconbtn("##compact", rx, by, ib, "compact", false,
            "Compact view: only the chords, to play and insert.\nNothing can be changed there.") then UI.SetCompact(true) end
    end
    return y + h, keep
end

function UI.TuningLabel()
    local name = selected_tuning:match("^(.-)%s*%(") or selected_tuning
    local t = {}
    for i = num_strings, 1, -1 do t[#t + 1] = GetNoteName(base_notes[i] or 40) end
    return name, table.concat(t, " ")
end

function UI.InstrumentBar(x, y, W)
    local s, C = UI.s, UI.C
    local h = s(40)
    UI.rect(x + 1, y, x + W - 1, y + h, C.bar)
    UI.line(x, y + h - 0.5, x + W, y + h - 0.5, C.line2)
    local cy = y + h / 2
    local capy = cy - UI.lh("cap") / 2
    local px = x + s(14)
    px = UI.cap(px, capy, "TUNING") + s(8)
    local tw = s(220)
    local name, notes = UI.TuningLabel()
    if UI.dropbtn("##tuning", px, cy - s(12), tw, s(24), function(bx, by, bw, bh, hov)
        UI.text("body", bx + s(9), by + (bh - UI.lh("body")) / 2, hov and C.white or C.text2, name)
        local nx = bx + s(9) + UI.tw("body", name) + s(8)
        if nx + UI.tw("monoS", notes) < bx + bw - s(24) then
            UI.text("monoS", nx, by + (bh - UI.lh("monoS")) / 2, C.dim, notes)
        end
    end, "Tuning") then ImGui.OpenPopup(ctx, "##tuning_popup") end
    px = px + tw + s(4)
    if UI.iconbtn("##customtun", px, cy - s(13), s(26), "pencil", show_custom_tuning_window, "Custom tunings: make, edit or delete your own") then
        show_custom_tuning_window = true
    end
    px = px + s(26) + s(16)
    px = UI.cap(px, capy, "STRINGS") + s(8)
    -- stepper
    local sh = s(24)
    UI.rect(px, cy - sh / 2, px + s(66), cy + sh / 2, C.pill, s(5))
    UI.frame(px + 0.5, cy - sh / 2 + 0.5, px + s(66) - 0.5, cy + sh / 2 - 0.5, C.pill_bd, s(5))
    local new_n
    if UI.iconbtn("##strings_dn", px + 1, cy - s(11), s(22), "minus", false, "Fewer strings") then new_n = num_strings - 1 end
    UI.centered("mono", px + s(22), cy - sh / 2, s(22), sh, C.text, tostring(num_strings))
    if UI.iconbtn("##strings_up", px + s(43), cy - s(11), s(22), "plus", false, "More strings (up to 16)") then new_n = num_strings + 1 end
    if new_n and new_n >= 1 and new_n <= 16 then
        setNumStrings(new_n)
        status_message = ""
        if use_chord_generator and show_chord then RegenerateVoicings() end
    end
    -- tuning popup
    if ImGui.BeginPopup(ctx, "##tuning_popup") then
        for _, tname in ipairs(GetTuningNames()) do
            if ImGui.Selectable(ctx, tname, selected_tuning == tname) then UI.PickTuning(tname) end
        end
        ImGui.Separator(ctx)
        if ImGui.Selectable(ctx, "Custom tunings...", false) then show_custom_tuning_window = true end
        ImGui.EndPopup(ctx)
    end
    return y + h
end

function UI.capw(str)
    local w = 0
    for ch in str:gmatch(".") do w = w + UI.tw("cap", ch) + 1.2 * UI.S end
    return w
end

-- A grip typed or clicked on the neck: when it is not one of the listed voicings but has a
-- name, the root and type buttons move to that chord and its voicings are listed (the grip
-- itself stays). Runs once per new grip.
function UI.FollowGrip()
    local g = input_chord or ""
    if g == UI.follow_grip then return end
    UI.follow_grip = g
    if g == "" or not use_chord_generator then return end
    for i, v in ipairs(gen_voicings) do
        if v.grip == g then gen_selected_idx = i return end
    end
    local info = UI.ChordInfo()
    if info.root and info.type and (info.root ~= gen_root_note or info.type ~= gen_chord_type_idx or #gen_voicings == 0) then
        gen_root_note, gen_chord_type_idx = info.root, info.type
        gen_voicings = UI.Solve(gen_root_note, gen_chord_type_idx)
        gen_selected_idx = 0
        for i, v in ipairs(gen_voicings) do
            if v.grip == g then gen_selected_idx = i break end
        end
    elseif #gen_voicings == 0 then
        gen_voicings = UI.Solve(gen_root_note, gen_chord_type_idx)
        gen_selected_idx = 0
    end
end

function UI.ChordPanel(x, y, w)
    local s, C = UI.s, UI.C
    UI.FollowGrip()
    local h = s(156)
    if UI.chord_tab == "mine" then h = math.max(h, UI.MyPanelH()) end
    local lw = s(232)
    local gap = s(12)
    -- left card: the read-out
    UI.Card(x, y, x + lw, y + h)
    local ix, iy = x + s(14), y + s(12)
    local cap_end = UI.cap(ix, iy, UI.prog_mode and (UI.prog.sel and ("SLOT " .. UI.prog.sel) or "NEXT SLOT") or "CHORD")
    local info = UI.ChordInfo()
    if not UI.prog_mode then
        local kbw = s(104)
        UI.KeyButton("##ckey", x + lw - s(10) - kbw, iy - s(5), kbw, s(22))
        UI.KeyMenu("##ckey", x + lw - s(10) - kbw, iy + s(19))
    end
    if UI.KeyOn() and info.root and input_chord ~= "" then
        local deg = UI.InfoRoman(info)
        if deg then
            UI.text("small", cap_end + s(8), iy + UI.lh("cap") / 2 - UI.lh("small") / 2, UI.accent,
                UI.prog_mode and (deg .. " of " .. UI.KeyName()) or deg)
        end
    end
    local base = y + s(76) -- baseline of the big name
    -- Chord mode: + Progression at the right of the name; next to a long name + Prog
    local can_add = not UI.prog_mode and #info.notes > 0
    local nmw = lw - s(28) - (can_add and s(22) + UI.tw("small", "Prog") + s(10) or 0) -- room for the name
    local name_end = ix + s(34) + UI.tw("small", "Name this chord...") + s(18) -- (a grip without a name)
    if info.name_root then
        local root, rest = info.name_root, info.name_rest or ""
        local bk, mk = "big", "mid"
        if UI.tw("big", root) + UI.tw("mid", rest) > nmw then bk = "mid" end
        if UI.tw(bk, root) + UI.tw("mid", rest) > nmw then bk, mk = "mid", "body" end
        if UI.tw(bk, root) + UI.tw(mk, rest) > nmw then -- a long name of my own: cut it
            rest = ""
            while #root > 1 and UI.tw(bk, root .. "...") > nmw do root = root:sub(1, -2) end
            if root ~= info.name_root then root = root .. "..." end
        end
        name_end = ix + UI.tw(bk, root) + s(2) + UI.tw(mk, rest)
        UI.text(bk, ix - s(1), UI.top_for_baseline(bk, base), C.text, root)
        UI.text(mk, ix + UI.tw(bk, root) + s(2), UI.top_for_baseline(mk, base), UI.accent, rest)
        local full = info.name_root .. (info.name_rest or "")
        if root .. rest ~= full then
            UI.hit("##card_name", ix, base - s(44), nmw, s(48))
            UI.tip(full)
        end
    elseif #info.notes > 0 then
        -- no name for these notes: give it one of your own
        UI.text("big", ix - s(1), UI.top_for_baseline("big", base), C.warn, "?")
        local nbl = "Name this chord..."
        local nbw = UI.tw("small", nbl) + s(18)
        if UI.pill("##name_card", ix + s(34), base - s(30), nbw, s(22), nbl, "on", "small",
            "No chord name for these notes: give this grip a name of your own") then UI.NameOpen(input_chord) end
    else
        UI.text("big", ix - s(1), UI.top_for_baseline("big", base), C.line, "-")
        UI.text("small", ix + s(26), UI.top_for_baseline("small", base - s(8)), C.faint, "Nothing chosen yet")
    end
    if can_add then
        local al = "Progression"
        local abh = s(24)
        local abw = s(22) + UI.tw("small", al) + s(8)
        local abr = x + lw - s(10)
        if abr - abw < name_end + s(6) then al = "Prog"; abw = s(22) + UI.tw("small", al) + s(8) end
        local aby = base - s(30)
        local ac, ah = UI.pill("##to_prog", abr - abw, aby, abw, abh, "", nil, nil,
            "Add this chord to the progression, as slot " .. (#UI.prog.slots + 1))
        local ink = ah and C.white or C.text2
        UI.icon("plus", abr - abw + s(5), aby + s(5), s(14), ink)
        UI.text("small", abr - abw + s(22), aby + (abh - UI.lh("small")) / 2, ink, al)
        if ac then UI.AddChordToProg() end
    end
    -- notes with their intervals (in Progression mode: notes outside the key in orange)
    local py = y + s(104) -- baseline of the notes row
    local px = ix
    local scale = (UI.KeyOn() and #info.parts > 0) and UI.ScaleSet() or nil
    local stop_at = x + lw - s(30)
    if scale then
        local out = 0
        for _, p in ipairs(info.parts) do
            if p.pc and not scale[p.pc] then out = out + 1 end
        end
        local fit_label = (out == 0) and "in key" or "outside the key"
        local flw = UI.tw("small", fit_label)
        UI.text("small", x + lw - s(14) - flw, UI.top_for_baseline("small", py), (out == 0) and C.green or C.warn, fit_label)
        stop_at = x + lw - s(14) - flw - s(16)
    end
    for _, p in ipairs(info.parts) do
        local ink = C.text2
        if scale then
            if p.pc and not scale[p.pc] then ink = C.warn end
        end
        UI.text("mono", px, UI.top_for_baseline("mono", py), ink, p.name)
        px = px + UI.tw("mono", p.name) + s(1)
        if p.iv then
            UI.text("monoS", px, UI.top_for_baseline("monoS", py + s(3)), C.faint, p.iv)
            px = px + UI.tw("monoS", p.iv)
        end
        px = px + s(9)
        if px > stop_at then break end
    end
    -- grip field + clear + transpose
    local fy = y + h - s(12) - s(26)
    local bw = s(24)
    local fw = lw - s(28) - 3 * (bw + s(4))
    -- long grips (two-digit frets, 7+ strings) switch to the small mono font so they still fit
    local fkey = (UI.tw("mono", input_chord or "") > fw - s(14)) and "monoS" or "mono"
    local changed, nv = UI.input("##chord", ix, fy, fw, s(26), input_chord, "X 3 2 0 1 0", fkey, s(7))
    if changed then input_chord = FilterChordInput(nv); status_message = "" end
    local bx = ix + fw + s(4)
    if UI.pill("##clearchord", bx, fy + 1, bw, s(24), "", nil, nil, "Clear the chord") then input_chord = ""; status_message = "" end
    UI.icon("close", bx + s(5), fy + s(6), s(14), C.icon)
    bx = bx + bw + s(4)
    if UI.pill("##tr_down", bx, fy + 1, bw, s(24), "", nil, nil, "Transpose down (" .. selected_transpose_mode:lower() .. " tone)") then UI.Transpose(-1) end
    UI.icon("minus", bx + s(5), fy + s(6), s(14), C.icon)
    bx = bx + bw + s(4)
    if UI.pill("##tr_up", bx, fy + 1, bw, s(24), "", nil, nil, "Transpose up (" .. selected_transpose_mode:lower() .. " tone)") then UI.Transpose(1) end
    UI.icon("plus", bx + s(5), fy + s(6), s(14), C.icon)

    -- right card: find + pick
    local rx = x + lw + gap
    local rw = w - lw - gap
    UI.Card(rx, y, rx + rw, y + h)
    local cx, cw = rx + s(12), rw - s(24)
    local row = y + s(10)
    -- two tabs: build a chord with the engine, or pick one of my own
    local mine_tab = (UI.chord_tab == "mine")
    local t1, t2 = "Find & build", "My chords " .. UI.MyCounts().all
    local tp, tabw = UI.seg("##chordtab", cx, row + 1, s(24), {
        { label = t1, w = UI.tw("body", t1) + s(18), tip = "Pick a root and a type: the engine finds the voicings" },
        { label = t2, w = UI.tw("body", t2) + s(18), tip = "Your own grips in this tuning: defaults, saved grips and named chords" } },
        mine_tab and 2 or 1, "body")
    if tp then
        mine_tab = (tp == 2)
        UI.chord_tab = mine_tab and "mine" or "build"
        r.SetExtState("TK_GTR2MIDI", "chord_tab", UI.chord_tab, true)
    end
    local fx, fw2 = cx + tabw + s(8), cw - tabw - s(8)
    if mine_tab then
        local qc, qv = UI.input("##myquery", fx, row, fw2, s(26), UI.my_query, "Find in my chords - Am, Hendrix ...", "body", s(28))
        if qc then UI.my_query = qv end
    else
        local fchanged, fq = UI.input("##quickchord", fx, row, fw2, s(26), quick_chord_input, "Find a chord - Am7, F#m7 ...", "body", s(28))
        if fchanged then UI.Find(fq) end
    end
    UI.icon("search", fx + s(8), row + s(6), s(14), C.dim)
    row = row + s(26) + s(8)
    if not mine_tab then
        -- 12 roots
        local pw = (cw - 11 * s(3)) / 12
        local scale = UI.KeyOn() and UI.ScaleSet() or nil
        for i, nname in ipairs(note_names_sharp) do
            local on = (gen_root_note == i - 1)
            local style = on and "fill" or ((scale and not scale[i - 1]) and "dim" or nil)
            local shown = UI.PcName(i - 1)
            local tip = scale and (shown .. (scale[i - 1] and " is in " or " is not in ") .. UI.KeyName()) or nil
            if UI.pill("##root_" .. nname, cx + (i - 1) * (pw + s(3)), row, pw, s(24), shown, style, on and "btn" or "body", tip) and (not on or input_chord == "") then
                gen_root_note = i - 1
                quick_chord_input = ""
                RegenerateVoicings()
            end
        end
        row = row + s(24) + s(8)
        -- chord types
        local tx = cx
        local in_quick = false
        for _, short in ipairs(UI.quick_types) do
            local idx
            for i, fo in ipairs(ChordEngine.Formulas) do if fo.short == short then idx = i break end end
            if idx then
                local label = UI.TypeLabel(idx)
                if label == "" then label = "maj" end
                local tw = UI.tw("body", label) + s(16)
                local on = (gen_chord_type_idx == idx)
                if on then in_quick = true end
                local outside = UI.KeyOn() and UI.OutsideKey(gen_root_note, idx) or nil
                local fits = outside and #outside == 0
                local ttip = ChordEngine.Formulas[idx].name
                if outside then
                    ttip = ttip .. "\n" .. UI.PcName(gen_root_note) .. (label == "maj" and "" or label)
                        .. (fits and (" fits " .. UI.KeyName()) or (": " .. table.concat(outside, ", ") .. " not in " .. UI.KeyName()))
                end
                if UI.pill("##type_" .. short, tx, row, tw, s(24), label, on and "on" or nil, on and "bodyB" or "body", ttip) and (not on or input_chord == "") then
                    gen_chord_type_idx = idx
                    quick_chord_input = ""
                    RegenerateVoicings()
                end
                if fits then UI.circle(tx + tw / 2, row + s(24) - s(4), s(1.6), UI.accent) end
                tx = tx + tw + s(3)
            end
        end
        local more = in_quick and "More" or UI.TypeLabel(gen_chord_type_idx)
        local mw = UI.tw("body", more) + s(30)
        if UI.pill("##type_more", tx, row, mw, s(24), "", (not in_quick) and "on" or nil, nil, "All chord types") then
            ImGui.OpenPopup(ctx, "##types_popup")
        end
        local mcol = in_quick and C.dim or UI.accent
        UI.text(in_quick and "body" or "bodyB", tx + s(8), row + (s(24) - UI.lh("body")) / 2, mcol, more)
        UI.icon("caret", tx + mw - s(18), row + s(6), s(12), mcol)
        if ImGui.BeginPopup(ctx, "##types_popup") then
            for i, fo in ipairs(ChordEngine.Formulas) do
                local label = UI.TypeLabel(i)
                local outside = UI.KeyOn() and UI.OutsideKey(gen_root_note, i) or nil
                local mark = (outside and #outside == 0) and "   - in key" or ""
                if ImGui.Selectable(ctx, (label == "" and "maj" or label) .. "   " .. fo.name .. mark .. "##typepick" .. i, gen_chord_type_idx == i) then
                    gen_chord_type_idx = i
                    quick_chord_input = ""
                    RegenerateVoicings()
                end
            end
            ImGui.EndPopup(ctx)
        end
        -- voicing browser
        local vy = y + h - s(10) - s(26)
        local vcy = vy + s(13)
        local vx = UI.cap(cx, vcy - UI.lh("cap") / 2, "VOICING") + s(6)
        local total = #gen_voicings
        local cur = gen_voicings[gen_selected_idx]
        local in_list = cur and cur.grip == input_chord
        if not in_list then -- a grip changed back on the neck finds its place again
            for i, v in ipairs(gen_voicings) do
                if v.grip == input_chord then gen_selected_idx, cur, in_list = i, v, true break end
            end
        end
        if UI.iconbtn("##var_prev", vx, vy, s(26), "left", false, "Previous voicing") and total > 0 then
            local idx = (in_list and gen_selected_idx or 1) - 1
            if idx < 1 then idx = total end
            ApplyGeneratedVoicing(idx)
        end
        vx = vx + s(26)
        local label = total > 0 and (in_list and string.format("%d / %d", gen_selected_idx, total) or string.format("- / %d", total)) or "none"
        local lw2 = s(58)
        local clicked, hov = UI.hit("##var_list", vx, vy, lw2, s(26))
        if hov then UI.rect(vx, vy, vx + lw2, vy + s(26), C.hover, s(5)) end
        UI.centered("mono", vx, vy, lw2, s(26), hov and C.white or C.text, label)
        UI.tip("Show all voicings")
        if clicked and total > 0 then ImGui.OpenPopup(ctx, "##var_popup") end
        vx = vx + lw2
        if UI.iconbtn("##var_next", vx, vy, s(26), "right", false, "Next voicing") and total > 0 then
            local idx = (in_list and gen_selected_idx or 0) + 1
            if idx > total then idx = 1 end
            ApplyGeneratedVoicing(idx)
        end
        vx = vx + s(26) + s(8)
        -- right side, from the right edge: Best, then my own buttons
        local right = cx + cw
        local best_idx
        for i, v in ipairs(gen_voicings) do if v.best then best_idx = i break end end
        if best_idx then
            local is_best = in_list and (best_idx == gen_selected_idx)
            local bl = is_best and "Best fit" or "Best"
            local bw2 = UI.tw("small", bl) + s(30)
            local bx2 = right - bw2
            local bc, bhov = UI.hit("##var_best", bx2, vy + s(1), bw2, s(24))
            UI.rect(bx2, vy + s(1), bx2 + bw2, vy + s(25), is_best and C.green_bg or C.pill, s(5))
            UI.frame(bx2 + 0.5, vy + s(1.5), bx2 + bw2 - 0.5, vy + s(24.5), is_best and C.green_bd or (bhov and C.pill_hov or C.pill_bd), s(5))
            local col = is_best and C.green or (bhov and C.white or C.dim)
            UI.icon("star", bx2 + s(7), vy + s(7), s(12), col)
            UI.text("small", bx2 + s(22), vcy - UI.lh("small") / 2, col, bl)
            UI.tip(is_best and "This is the voicing the engine rates best" or "Jump to the voicing the engine rates best")
            if bc and not is_best then ApplyGeneratedVoicing(best_idx) end
            right = bx2 - s(4)
        end
        local info = UI.ChordInfo()
        local desc = UI.GripDesc()
        local chord_name = UI.PcName(gen_root_note) .. UI.TypeLabel(gen_chord_type_idx)
        if in_list then
            if cur.default then
                desc = "Your default"
            elseif cur.own then
                desc = "My grip"
            end
            if cur.own then
                right = right - s(24)
                if UI.iconbtn("##my_remove", right, vy + s(1), s(24), "bin", false, "Remove from my grips") then UI.MyRemove(cur.grip) end
                right = right - s(2)
            end
            right = right - s(24)
            if UI.iconbtn("##my_fingers", right, vy + s(1), s(24), "pencil", false, "Edit the fingers of this grip") then UI.FingersOpen(cur.grip) end
            right = right - s(4)
            local dl = cur.default and "Default" or "Make default"
            local dw = UI.tw("small", dl) + s(30)
            right = right - dw
            local dc, dh = UI.hit("##my_default", right, vy + s(1), dw, s(24))
            UI.rect(right, vy + s(1), right + dw, vy + s(25), cur.default and UI.accent_soft or C.pill, s(5))
            UI.frame(right + 0.5, vy + s(1.5), right + dw - 0.5, vy + s(24.5), cur.default and UI.accent or (dh and C.pill_hov or C.pill_bd), s(5))
            local dcol = cur.default and UI.accent or (dh and C.white or C.dim)
            UI.icon("star", right + s(7), vy + s(7), s(12), dcol)
            UI.text("small", right + s(22), vcy - UI.lh("small") / 2, dcol, dl)
            UI.tip(cur.default and ("Your default: " .. chord_name .. " starts on this grip everywhere.\nClick to let the engine pick again")
                or ("Make this the grip " .. chord_name .. " starts on, everywhere"))
            if dc then UI.MySetDefault(cur.grip, gen_root_note, gen_chord_type_idx, not cur.default) end
        elseif #info.notes > 0 then
            if info.mine then
                desc = "Named by you"
                right = right - s(24)
                if UI.iconbtn("##my_rename", right, vy + s(1), s(24), "pencil", false, "Rename this chord") then UI.NameOpen(input_chord) end
            elseif info.type then
                desc = "Your own grip, not saved yet"
                local sl = "Save as my grip"
                local sw2 = UI.tw("small", sl) + s(32)
                right = right - sw2
                if UI.pill("##my_save", right, vy + s(1), sw2, s(24), "", "fill", nil,
                    "Keep it as one of your " .. UI.PcName(info.root) .. UI.TypeLabel(info.type) .. " voicings") then
                    UI.MyAddOwn(input_chord, info.root, info.type, UI.FingerStr(chord_fingers[input_chord]), true)
                end
                UI.icon("plus", right + s(8), vy + s(7), s(12), C.on_accent)
                UI.text("small", right + s(24), vcy - UI.lh("small") / 2, C.on_accent, sl)
            else
                desc = "No known name"
                local nl2 = "Name this chord..."
                local nw2 = UI.tw("small", nl2) + s(18)
                right = right - nw2
                if UI.pill("##my_name", right, vy + s(1), nw2, s(24), nl2, "fill", "small", "Give this grip a name of your own") then
                    UI.NameOpen(input_chord)
                end
            end
        end
        -- the description, cut to the room that is left
        local room = right - s(6) - vx
        if UI.tw("small", desc) > room then
            while #desc > 1 and UI.tw("small", desc .. "...") > room do desc = desc:sub(1, -2) end
            desc = desc .. "..."
        end
        UI.text("small", vx, vcy - UI.lh("small") / 2, C.dim, desc)
        if ImGui.BeginPopup(ctx, "##var_popup") then
            for i, v in ipairs(gen_voicings) do
                local text = string.format("%2d   %s%s", i, v.grip, (v.default and "   (my default)") or (v.own and "   (mine)")
                    or (v.best and "   (best)") or "")
                if v.best then ImGui.PushStyleColor(ctx, ImGui.Col_Text, C.green) end
                if ImGui.Selectable(ctx, text .. "##v" .. i, gen_selected_idx == i) then ApplyGeneratedVoicing(i) end
                if v.best then ImGui.PopStyleColor(ctx) end
            end
            ImGui.EndPopup(ctx)
        end
    else
        UI.MyChordsPanel(cx, row, cw)
    end
    return y + h
end

-- My chords tab: my grips of this tuning, filtered and searched
UI.chord_tab = (r.GetExtState("TK_GTR2MIDI", "chord_tab") == "mine") and "mine" or "build"
UI.my_filter, UI.my_query = 1, ""
UI.my_cols, UI.my_rows = 2, 7
function UI.MyFiltered()
    local tk, q = UI.TuningKey(), (UI.my_query or ""):lower()
    local list = {}
    for _, e in ipairs(UI.my) do
        if e.tk == tk then
            local f = UI.my_filter or 1
            local ok = (f == 1) or (f == 2 and e.default) or (f == 3 and e.own) or (f == 4 and e.name ~= nil)
            if ok and q ~= "" then
                ok = UI.MyLabel(e):lower():find(q, 1, true) ~= nil or e.grip:lower():find(q, 1, true) ~= nil
            end
            if ok then list[#list + 1] = e end
        end
    end
    table.sort(list, function(a, b)
        local la, lb = UI.MyLabel(a), UI.MyLabel(b)
        if la ~= lb then return la < lb end
        return a.grip < b.grip
    end)
    return list
end
function UI.MyPanelH()
    local s = UI.s
    local n = #UI.MyFiltered()
    local rows = math.max(1, math.min(UI.my_rows, math.ceil(n / UI.my_cols)))
    return s(10) + s(26) + s(8) + s(24) + s(8) + rows * s(26) + (rows - 1) * s(4) + s(10)
end
function UI.MyChordsPanel(x, y, w)
    local s, C = UI.s, UI.C
    -- right-click menu of an entry
    if ImGui.BeginPopup(ctx, "##my_menu") then
        local e = UI.my_menu
        if e then
            if e.root and e.type then
                if ImGui.MenuItem(ctx, e.default and "Remove default" or "Make default") then UI.MySetDefault(e.grip, e.root, e.type, not e.default) end
            end
            if ImGui.MenuItem(ctx, e.name and "Rename..." or "Name this chord...") then UI.NameOpen(e.grip) end
            if ImGui.MenuItem(ctx, "Edit fingers...") then UI.FingersOpen(e.grip) end
            ImGui.Separator(ctx)
            if ImGui.MenuItem(ctx, "Remove from my grips") then UI.MyRemove(e.grip) end
        end
        ImGui.EndPopup(ctx)
    end
    local c, other = UI.MyCounts()
    local items = {
        { label = "All " .. c.all, tip = "All your grips in this tuning" },
        { label = "Defaults " .. c.def, tip = "Grips a chord starts on (the star)" },
        { label = "Own " .. c.own, tip = "Grips you saved as extra voicings of a chord" },
        { label = "Named " .. c.named, tip = "Grips you gave a name of your own" } }
    for _, it in ipairs(items) do it.w = UI.tw("small", it.label) + s(14) end
    local fp, fw = UI.seg("##myfilter", x, y, s(24), items, UI.my_filter or 1, "small")
    if fp then UI.my_filter = fp end
    local parts = {}
    for n, k in pairs(other) do parts[#parts + 1] = n .. " " .. k end
    table.sort(parts)
    local note = UI.TuningShort(selected_tuning) .. ((#parts > 0) and ("  -  also " .. table.concat(parts, ", ")) or "")
    local room = w - fw - s(10)
    if UI.tw("small", note) > room then
        while #note > 1 and UI.tw("small", note .. "...") > room do note = note:sub(1, -2) end
        note = note .. "..."
    end
    UI.text("small", x + w - UI.tw("small", note), y + (s(24) - UI.lh("small")) / 2, C.faint, note)
    y = y + s(24) + s(8)
    local list = UI.MyFiltered()
    if #list == 0 then
        UI.text("small", x, y + s(5), C.faint, (c.all == 0)
            and "Nothing yet: star a voicing, save a grip you made on the neck, or name an unknown one"
            or "Nothing here matches")
        return
    end
    local cols, gap, eh = UI.my_cols, s(4), s(26)
    local ew = (w - (cols - 1) * gap) / cols
    local maxn = cols * UI.my_rows
    for i, e in ipairs(list) do
        local col, rw = (i - 1) % cols, (i - 1) // cols
        local ex, ey = x + col * (ew + gap), y + rw * (eh + gap)
        if i == maxn and #list > maxn then
            UI.centered("small", ex, ey, ew, eh, C.faint, string.format("%d more: type to narrow", #list - maxn + 1))
            break
        end
        local clicked, hov = UI.hit("##my_" .. i, ex, ey, ew, eh, ImGui.ButtonFlags_MouseButtonLeft | ImGui.ButtonFlags_MouseButtonRight)
        local on = (e.grip == input_chord)
        UI.rect(ex, ey, ex + ew, ey + eh, on and UI.accent_soft or C.pill, s(5))
        UI.frame(ex + 0.5, ey + 0.5, ex + ew - 0.5, ey + eh - 0.5, on and UI.accent or (hov and C.pill_hov or C.pill_bd), s(5))
        if e.default then UI.icon("star", ex + s(7), ey + s(7), s(12), UI.accent)
        elseif e.own then UI.icon("plus", ex + s(7), ey + s(7), s(12), C.text2)
        else UI.icon("pencil", ex + s(7), ey + s(7), s(12), C.dim) end
        local label = UI.MyLabel(e)
        local gw = UI.tw("monoS", e.grip)
        local lroom = ew - s(24) - gw - s(14)
        if UI.tw("bodyB", label) > lroom then
            while #label > 1 and UI.tw("bodyB", label .. "...") > lroom do label = label:sub(1, -2) end
            label = label .. "..."
        end
        UI.text("bodyB", ex + s(24), ey + (eh - UI.lh("bodyB")) / 2, on and UI.accent or C.text, label)
        UI.text("monoS", ex + ew - s(7) - gw, ey + (eh - UI.lh("monoS")) / 2, C.faint, e.grip)
        UI.tip(UI.MyLabel(e) .. "   " .. e.grip .. (e.fingers and ("\nFingers " .. e.fingers) or "")
            .. ((e.default and "\nYour default for this chord") or (e.own and "\nOne of your own voicings") or "")
            .. "\nClick: load it  -  right-click: more")
        if ImGui.IsItemClicked(ctx, 1) then
            UI.my_menu = e
            ImGui.OpenPopup(ctx, "##my_menu")
        elseif clicked then
            UI.MyLoadEntry(e)
        end
    end
end

-- The name and fingers popups (opened from the card, the voicing row, My chords, a slot)
function UI.GripNotes(grip)
    local notes, i = {}, 1
    for f in (grip or ""):gmatch("%S+") do
        local n, base = tonumber(f), base_notes[num_strings + 1 - i]
        if n and base then notes[#notes + 1] = base + n end
        i = i + 1
    end
    return notes
end
function UI.NameOpen(grip)
    if not grip or grip == "" then return end
    local e = UI.MyFind(grip)
    local notes = UI.GripNotes(grip)
    local root = e and e.root
    if root == nil and #notes > 0 then root = notes[1] % 12 end -- the bass note is a good guess
    UI.nm = { grip = grip, name = e and e.name or "", root = root, had = e and e.name ~= nil, focus = true }
    UI.nm_req = true
end
function UI.MyName(grip, name, root)
    name = (name or ""):gsub("[\t\r\n]", " "):gsub("^%s+", ""):gsub("%s+$", "")
    local e = UI.MyEntry(grip)
    if name == "" then
        e.name = nil
        if not e.type then e.root = nil end
    else
        e.name = name
        if not e.type then e.root = root end
    end
    UI.MySave()
    UI.SetStatus(name == "" and "Name removed" or ("Named " .. grip .. ": " .. name), UI.C.green)
end
function UI.FingersOpen(grip)
    if not grip or grip == "" then return end
    UI.fg = { grip = grip, text = UI.FingerStr(chord_fingers[grip]) or "", focus = true }
    UI.fg_req = true
end
function UI.MyFingers(grip, str)
    local e = UI.MyEntry(grip)
    e.fingers = str
    UI.MySave()
    UI.MyRefresh(input_chord)
    chord_fingers[grip] = nil
    if str then
        chord_fingers[grip] = UI.FingerArr(str)
    else
        for _, v in ipairs(gen_voicings) do
            if v.grip == grip and v.fingers then chord_fingers[grip] = UI.FingerArr(v.fingers) end
        end
    end
    UI.SetStatus(str and "Fingers saved" or "Back to the engine's fingers", UI.C.green)
end
function UI.MyShowFile()
    if not r.file_exists(UI.my_file) then UI.SetStatus("Nothing saved yet: the file is made on your first save", UI.C.dim) return end
    if r.CF_LocateInExplorer then r.CF_LocateInExplorer(UI.my_file)
    elseif r.CF_ShellExecute then r.CF_ShellExecute(script_path)
    else UI.SetStatus(UI.my_file, UI.C.dim, 8) end
end
function UI.MyPopups()
    local s, C = UI.s, UI.C
    if UI.nm_req then UI.nm_req = nil; ImGui.OpenPopup(ctx, "##myname_popup") end
    if UI.fg_req then UI.fg_req = nil; ImGui.OpenPopup(ctx, "##fingers_popup") end
    if ImGui.BeginPopup(ctx, "##myname_popup") then
        local nm = UI.nm
        if nm then
            ImGui.Text(ctx, "Name this chord:   " .. nm.grip .. "   (" .. UI.TuningShort(selected_tuning) .. ")")
            ImGui.SetNextItemWidth(ctx, s(240))
            if nm.focus then ImGui.SetKeyboardFocusHere(ctx); nm.focus = nil end
            local ch, v = ImGui.InputText(ctx, "Name##myname", nm.name)
            if ch then nm.name = v end
            ImGui.SetNextItemWidth(ctx, s(90))
            if ImGui.BeginCombo(ctx, "Root##myroot", nm.root and UI.PcName(nm.root) or "None") then
                if ImGui.Selectable(ctx, "None##myroot_none", nm.root == nil) then nm.root = nil end
                for k = 0, 11 do
                    if ImGui.Selectable(ctx, UI.PcName(k) .. " ##myroot" .. k, nm.root == k) then nm.root = k end
                end
                ImGui.EndCombo(ctx)
            end
            ImGui.SameLine(ctx)
            ImGui.TextDisabled(ctx, "for key hints and roman numerals")
            ImGui.TextDisabled(ctx, "The name shows wherever this grip turns up: chord card,\nprogression slots, take names and chord-name text events.")
            local enter = ImGui.IsKeyPressed(ctx, ImGui.Key_Enter) or ImGui.IsKeyPressed(ctx, ImGui.Key_KeypadEnter)
            if ImGui.Button(ctx, "Save##myname_save") or enter then
                UI.MyName(nm.grip, nm.name, nm.root)
                UI.nm = nil
                ImGui.CloseCurrentPopup(ctx)
            end
            ImGui.SameLine(ctx)
            if ImGui.Button(ctx, "Cancel##myname_cancel") then UI.nm = nil; ImGui.CloseCurrentPopup(ctx) end
            if nm.had then
                ImGui.SameLine(ctx)
                if ImGui.Button(ctx, "Remove the name##myname_remove") then
                    UI.MyName(nm.grip, "", nil)
                    UI.nm = nil
                    ImGui.CloseCurrentPopup(ctx)
                end
            end
        end
        ImGui.EndPopup(ctx)
    end
    if ImGui.BeginPopup(ctx, "##fingers_popup") then
        local fg = UI.fg
        if fg then
            ImGui.Text(ctx, "Fingers for   " .. fg.grip)
            ImGui.TextDisabled(ctx, "One number per string, as in the grip: 0 = none, 1 index, 2 middle, 3 ring, 4 pinky")
            ImGui.SetNextItemWidth(ctx, s(200))
            if fg.focus then ImGui.SetKeyboardFocusHere(ctx); fg.focus = nil end
            local ch, v = ImGui.InputText(ctx, "##fingers_text", fg.text)
            if ch then fg.text = v end
            local toks = {}
            for t in fg.text:gmatch("%S+") do toks[#toks + 1] = t end
            local ok = (#toks == num_strings)
            for _, t in ipairs(toks) do if not t:match("^[0-4]$") then ok = false end end
            if not ok then ImGui.TextColored(ctx, C.warn, string.format("Needs %d numbers from 0 to 4", num_strings)) end
            if ImGui.Button(ctx, "Save##fingers_save") and ok then
                UI.MyFingers(fg.grip, table.concat(toks, " "))
                UI.fg = nil
                ImGui.CloseCurrentPopup(ctx)
            end
            ImGui.SameLine(ctx)
            if ImGui.Button(ctx, "Cancel##fingers_cancel") then UI.fg = nil; ImGui.CloseCurrentPopup(ctx) end
            local e = UI.MyFind(fg.grip)
            if e and e.fingers then
                ImGui.SameLine(ctx)
                if ImGui.Button(ctx, "Engine's fingers##fingers_reset") then
                    UI.MyFingers(fg.grip, nil)
                    UI.fg = nil
                    ImGui.CloseCurrentPopup(ctx)
                end
            end
        end
        ImGui.EndPopup(ctx)
    end
end

function UI.SeqPanel(x, y, w)
    local s, C = UI.s, UI.C
    local steps = UI.Steps()
    local cw = w - s(24)
    local chip_w, chip_h, chip_gap = s(56), s(52), s(4)
    local per_row = math.max(1, math.floor((cw + chip_gap) / (chip_w + chip_gap)))
    local rows = math.max(1, math.ceil(#steps / per_row))
    local h = s(10) + s(26) + s(9) + rows * chip_h + (rows - 1) * chip_gap + s(9) + s(24) + s(10)
    UI.Card(x, y, x + w, y + h)
    local cx = x + s(12)
    local row = y + s(10)
    local cy = row + s(13)
    local px = UI.cap(cx, cy - UI.lh("cap") / 2, "SEQUENCE") + s(8)
    -- right side first so the field can take what is left
    local rx = x + w - s(12)
    rx = rx - s(24)
    if UI.pill("##seq_up", rx, row + 1, s(24), s(24), "", nil, nil, "Transpose up") then UI.Transpose(1) end
    UI.icon("plus", rx + s(5), row + s(6), s(14), C.icon)
    rx = rx - s(4) - s(24)
    if UI.pill("##seq_dn", rx, row + 1, s(24), s(24), "", nil, nil, "Transpose down") then UI.Transpose(-1) end
    UI.icon("minus", rx + s(5), row + s(6), s(14), C.icon)
    local items = { { label = "Semi", w = s(44), tip = "Transpose by a semitone" }, { label = "Whole", w = s(48), tip = "Transpose by a whole tone" } }
    rx = rx - s(6) - (s(92) + 2)
    local pick = UI.seg("##tmode", rx, row + 1, s(24), items, selected_transpose_mode == "Semi" and 1 or 2, "body")
    if pick then selected_transpose_mode = (pick == 1) and "Semi" or "Whole" end
    local tcap = UI.capw("TRANSPOSE")
    rx = rx - s(8) - tcap
    UI.cap(rx, cy - UI.lh("cap") / 2, "TRANSPOSE")
    local rw = UI.tw("body", "Rest") + s(30)
    local fw = rx - s(16) - px - s(28) - rw - s(4)
    local skey = (UI.tw("mono", input_sequence or "") > fw - s(16)) and "monoS" or "mono" -- long riffs: smaller
    local changed, nv = UI.input("##sequence", px, row, fw, s(26), input_sequence, "string:fret, R = rest - e.g. 6:3-5:2-R-4:0", skey)
    if changed then input_sequence = nv; UI.seq_sel = nil end
    if UI.pill("##clearseq", px + fw + s(4), row + 1, s(24), s(24), "", nil, nil, "Clear the sequence") then
        input_sequence = ""; UI.seq_sel = nil; UI.seq_name = nil
    end
    UI.icon("close", px + fw + s(9), row + s(6), s(14), C.icon)
    local rbx = px + fw + s(4) + s(24) + s(4)
    if UI.pill("##rest", rbx, row + 1, rw, s(24), "", nil, nil,
        "Add a rest (one step of silence) - after the selected step, or at the end") then
        local at = (UI.seq_sel and UI.seq_sel < #steps) and UI.seq_sel + 1 or #steps + 1
        table.insert(steps, at, { tok = "R", rest = true })
        UI.SetSteps(steps)
        UI.seq_sel = at
    end
    UI.icon("rest", rbx + s(6), row + s(5), s(16), C.icon)
    UI.text("body", rbx + s(24), row + 1 + s(12) - UI.lh("body") / 2, C.text2, "Rest")
    -- step chips
    local top = row + s(26) + s(9)
    if #steps == 0 then
        local x1, y1 = cx, top
        UI.frame(x1 + 0.5, y1 + 0.5, x1 + cw - 0.5, y1 + chip_h - 0.5, C.pill_bd, s(6))
        UI.centered("small", x1, y1, cw, chip_h, C.faint, "Click the neck to add notes")
    end
    local move_from, move_to
    local playing = Preview.CurrentStep()
    for i, st in ipairs(steps) do
        local col = (i - 1) % per_row
        local rw = (i - 1) // per_row
        local x1 = cx + col * (chip_w + chip_gap)
        local y1 = top + rw * (chip_h + chip_gap)
        local clicked, hov = UI.hit("##step" .. i, x1, y1, chip_w, chip_h, ImGui.ButtonFlags_MouseButtonLeft | ImGui.ButtonFlags_MouseButtonRight)
        if ImGui.BeginDragDropSource(ctx) then
            ImGui.SetDragDropPayload(ctx, "GTR2MIDI_STEP", tostring(i))
            ImGui.Text(ctx, "Step " .. i .. "  " .. st.tok)
            ImGui.EndDragDropSource(ctx)
        end
        if ImGui.BeginDragDropTarget(ctx) then
            local ok, payload = ImGui.AcceptDragDropPayload(ctx, "GTR2MIDI_STEP")
            if ok then move_from, move_to = tonumber(payload), i end
            ImGui.EndDragDropTarget(ctx)
        end
        if ImGui.IsItemClicked(ctx, 1) then
            table.remove(steps, i)
            UI.SetSteps(steps)
            UI.seq_sel = nil
            break
        end
        if clicked then
            UI.seq_sel = i
            Preview.Play(Preview.SequenceNotes(st.tok), "Off", 0.8, nil, true)
        end
        local sel = (i == UI.seq_sel)
        if i == playing then -- sounding now: the chip lights up in the accent colour
            UI.rect(x1, y1, x1 + chip_w, y1 + chip_h, UI.accent, s(6))
            UI.centered("small", x1, y1 + s(3), chip_w, s(13), C.on_accent, tostring(i))
            if st.rest then
                UI.icon("rest", x1 + (chip_w - s(16)) / 2, y1 + s(17), s(16), C.on_accent)
                UI.centered("small", x1, y1 + s(34), chip_w, s(14), C.on_accent, "rest")
            else
                UI.centered("mono", x1, y1 + s(17), chip_w, s(16), C.on_accent, st.tok)
                local note = (st.s and st.f and base_notes[st.s]) and UI.PcName(base_notes[st.s] + st.f) or "?"
                UI.centered("small", x1, y1 + s(34), chip_w, s(14), C.on_accent, note)
            end
        elseif st.rest then -- a rest: sunk into the card, no note
            UI.rect(x1, y1, x1 + chip_w, y1 + chip_h, sel and UI.accent_soft or C.field, s(6))
            UI.frame(x1 + 0.5, y1 + 0.5, x1 + chip_w - 0.5, y1 + chip_h - 0.5, sel and UI.accent or (hov and C.pill_hov or C.line), s(6))
            UI.centered("small", x1, y1 + s(3), chip_w, s(13), C.faint, tostring(i))
            UI.icon("rest", x1 + (chip_w - s(16)) / 2, y1 + s(17), s(16), sel and UI.accent or C.dim)
            UI.centered("small", x1, y1 + s(34), chip_w, s(14), C.faint, "rest")
        else
        UI.rect(x1, y1, x1 + chip_w, y1 + chip_h, sel and UI.accent_soft or C.pill, s(6))
        UI.frame(x1 + 0.5, y1 + 0.5, x1 + chip_w - 0.5, y1 + chip_h - 0.5, sel and UI.accent or (hov and C.pill_hov or C.pill_bd), s(6))
        UI.centered("small", x1, y1 + s(3), chip_w, s(13), C.faint, tostring(i))
        UI.centered("mono", x1, y1 + s(17), chip_w, s(16), sel and UI.accent or C.text, st.tok)
        local note = (st.s and st.f and base_notes[st.s]) and UI.PcName(base_notes[st.s] + st.f) or "?"
        local nink = C.icon
        if UI.KeyOn() and st.s and st.f and base_notes[st.s] and not UI.ScaleSet()[(base_notes[st.s] + st.f) % 12] then nink = C.warn end
        UI.centered("small", x1, y1 + s(34), chip_w, s(14), nink, note)
        end
        UI.tip("Click: select and hear it  -  drag: move  -  right-click: remove")
    end
    if move_from and move_to and move_from ~= move_to and steps[move_from] then
        local st = table.remove(steps, move_from)
        table.insert(steps, move_to, st)
        UI.SetSteps(steps)
        UI.seq_sel = move_to
    end
    -- bottom row: hint on the left, saved sequences on the right
    local by = y + h - s(10) - s(24)
    local bcy = by + s(12)
    local right = x + w - s(12)
    local sw = UI.tw("body", "Save") + s(20)
    local sx = right - sw
    if UI.pill("##seq_save", sx, by, sw, s(24), "Save", #steps > 0 and nil or "dim", "body",
        "Save this sequence under a name (with its step length)") and #steps > 0 then
        UI.save_name = UI.seq_name or ("Riff " .. (#UI.seqs + 1))
        UI.save_focus = true
        ImGui.OpenPopup(ctx, "##seq_save_popup")
    end
    local lw = s(150)
    local lx = sx - s(4) - lw
    local label = (#UI.seqs == 0) and "No saved riffs" or (UI.seq_name or ("Saved riffs (" .. #UI.seqs .. ")"))
    if UI.dropbtn("##seq_list", lx, by, lw, s(24), function(bx, bby, bw, bh, hov)
        local t = label
        while #t > 1 and UI.tw("body", t) > bw - s(30) do t = t:sub(1, -2) end
        if t ~= label then t = t .. "..." end
        UI.text("body", bx + s(9), bby + (bh - UI.lh("body")) / 2, (#UI.seqs == 0) and C.faint or (hov and C.white or C.text2), t)
    end, "Saved sequences: click one to load it") then
        UI.del_pending = nil
        ImGui.OpenPopup(ctx, "##seq_list_popup")
    end
    local kx = UI.cap(cx, bcy - UI.lh("cap") / 2, "KEY") + s(8)
    local kbw = s(104)
    UI.KeyButton("##skey", kx, by, kbw, s(24))
    local hx = kx + kbw + s(12)
    local hint = "Click the neck to add a step  -  right-click a step to remove it"
    if hx + UI.tw("small", hint) > lx - s(10) then hint = "Right-click a step to remove it" end
    if hx + UI.tw("small", hint) <= lx - s(10) then UI.text("small", hx, bcy - UI.lh("small") / 2, C.faint, hint) end

    UI.KeyMenu("##skey", kx, by + s(26))
    -- list of saved sequences
    ImGui.SetNextWindowPos(ctx, lx, by + s(26))
    if ImGui.BeginPopup(ctx, "##seq_list_popup") then
        if #UI.seqs == 0 then
            ImGui.TextDisabled(ctx, "Nothing saved yet - use Save")
        end
        local del
        for i, e in ipairs(UI.seqs) do
            if ImGui.Selectable(ctx, e.name .. " ##seqpick" .. i, e.name == UI.seq_name, 0, s(170), 0) then UI.RecallSeq(i) end
            ImGui.SameLine(ctx, s(186))
            local n = 0
            for _ in e.seq:gmatch("[^-]+") do n = n + 1 end
            local d = e.dur and (e.dur == "1" and "1" or ("1/" .. e.dur)) or ""
            ImGui.TextDisabled(ctx, string.format("%d steps  %s%s", n, d, (e.tuning and e.tuning ~= selected_tuning) and ("  " .. e.tuning) or ""))
            ImGui.SameLine(ctx, s(330))
            if UI.del_pending == i then
                if ImGui.SmallButton(ctx, "Delete?##seqdel" .. i) then del = i end
            elseif ImGui.SmallButton(ctx, " x ##seqdel" .. i) then
                UI.del_pending = i
            end
        end
        if del then UI.DeleteSeq(del); UI.del_pending = nil end
        ImGui.EndPopup(ctx)
    end
    -- name for Save
    if ImGui.BeginPopup(ctx, "##seq_save_popup") then
        ImGui.Text(ctx, "Save sequence as")
        if UI.save_focus then ImGui.SetKeyboardFocusHere(ctx); UI.save_focus = false end
        ImGui.SetNextItemWidth(ctx, s(220))
        local entered
        entered, UI.save_name = UI.NameInput("##seq_save_name", UI.save_name)
        local exists = UI.FindSeq((UI.save_name or ""):match("^%s*(.-)%s*$")) ~= nil
        if exists then ImGui.TextColored(ctx, C.warn, "A riff with this name exists: it will be replaced") end
        if ImGui.Button(ctx, exists and "Replace" or "Save", s(100), 0) or entered then
            if UI.StoreSeq(UI.save_name) then ImGui.CloseCurrentPopup(ctx) end
        end
        ImGui.SameLine(ctx)
        if ImGui.Button(ctx, "Cancel", s(100), 0) then ImGui.CloseCurrentPopup(ctx) end
        ImGui.EndPopup(ctx)
    end
    return y + h
end

function UI.NeckPanel(x, y, w)
    local s, C = UI.s, UI.C
    local vertical = show_chord and not chord_board_horizontal
    Neck.Follow(show_chord and "chord" or "seq")
    local G = Neck.Geometry(x + s(10), y + s(8) + s(24) + s(4), w - s(20), vertical)
    local h = s(8) + s(24) + s(4) + G.h + s(6)
    UI.Card(x, y, x + w, y + h)
    -- legend
    local lx, ly = x + s(12), y + s(8)
    local lcy = ly + s(12)
    local function legend(draw, label)
        draw(lx + s(5), lcy)
        UI.text("small", lx + s(14), lcy - UI.lh("small") / 2, C.text2, label)
        lx = lx + s(14) + UI.tw("small", label) + s(14)
    end
    if show_chord then
        local names = { "Index", "Middle", "Ring", "Pinky" }
        for i = 1, 4 do legend(function(px, py) UI.circle(px, py, s(5), finger_colors[i]) end, i .. " " .. names[i]) end
        legend(function(px, py) UI.frame(px - s(5), py - s(5), px + s(5), py + s(5), C.white, s(2), 1.5) end, "Root")
    else
        legend(function(px, py) UI.circle(px, py, s(5), UI.accent) end, "Step order")
        legend(function(px, py) UI.ring(px, py, s(4), UI.accent, 2) end, "Open string")
        legend(function(px, py) UI.circle(px, py, s(5), UI.accent); UI.ring(px, py, s(6), C.white, 1.5) end, "Selected step")
    end
    if show_chord and Neck.shown and UI.prog.slots[Neck.shown.slot] then
        local inf = UI.SlotInfo(UI.prog.slots[Neck.shown.slot])
        UI.icon("play", lx, lcy - s(5), s(10), UI.accent)
        UI.text("small", lx + s(14), lcy - UI.lh("small") / 2, UI.accent, "Slot " .. Neck.shown.slot .. ": " .. (inf.name_root or "?") .. (inf.name_rest or ""))
    elseif UI.KeyOn() and UI.neck_scale then
        legend(function(px, py) UI.circle(px - s(3), py, s(2.2), C.scale_dot); UI.circle(px + s(3), py, s(2.6), UI.accent) end,
            "In " .. UI.PcName(UI.prog.key_root, UI.prog.key_root) .. " " .. UI.Mode().name:lower())
    end
    -- view buttons
    local ib = s(24)
    local views = {
        { id = "##v_xl", icon = "XL", on = is_xl_mode, tip = "Larger window and neck",
          fn = function() is_xl_mode = not is_xl_mode; r.SetExtState("TK_GTR2MIDI", "is_xl_mode", tostring(is_xl_mode), true); UI.cache, UI.cache_n = {}, 0 end },
        { id = "##v_mirror", icon = "mirror", on = is_mirror_mode, tip = "Mirror: frets run from right to left",
          fn = function() is_mirror_mode = not is_mirror_mode; r.SetExtState("TK_GTR2MIDI", "is_mirror_mode", tostring(is_mirror_mode), true) end },
        { id = "##v_lefty", icon = "lefty", on = is_left_handed, tip = "Left-handed: flip the string order",
          fn = function() is_left_handed = not is_left_handed; r.SetExtState("TK_GTR2MIDI", "is_left_handed", tostring(is_left_handed), true) end },
    }
    if UI.KeyOn() then
        views[#views + 1] = { id = "##v_scale", icon = "scale", on = UI.neck_scale, tip = "Show the notes of the key on the neck",
            fn = function() UI.neck_scale = not UI.neck_scale; r.SetExtState("TK_GTR2MIDI", "neck_scale", tostring(UI.neck_scale), true) end }
    end
    if show_chord then
        views[#views + 1] = { id = "##v_vert", icon = "neckV", on = not chord_board_horizontal, tip = "Vertical neck (chord chart view)",
            fn = function() chord_board_horizontal = false; r.SetExtState("TK_GTR2MIDI", "chord_board_horizontal", "false", true) end }
        views[#views + 1] = { id = "##v_horz", icon = "neckH", on = chord_board_horizontal, tip = "Horizontal neck",
            fn = function() chord_board_horizontal = true; r.SetExtState("TK_GTR2MIDI", "chord_board_horizontal", "true", true) end }
    end
    local gw = #views * ib + 2
    local gx = x + w - s(10) - gw
    UI.rect(gx, ly, gx + gw, ly + ib, C.field, s(6))
    UI.frame(gx + 0.5, ly + 0.5, gx + gw - 0.5, ly + ib - 0.5, C.line, s(6))
    for i, v in ipairs(views) do
        local bx = gx + 1 + (#views - i) * ib
        if UI.iconbtn(v.id, bx, ly + 1, ib - 2, v.icon, v.on, v.tip) then v.fn() end
    end
    Neck.Draw(G, show_chord and "chord" or "seq")
    return y + h
end

function UI.OutputBar(x, y, W)
    local s, C = UI.s, UI.C
    local h1, h2 = s(54), s(24)
    UI.rect(x + 1, y, x + W - 1, y + h1 + h2, C.bar)
    UI.line(x, y + 0.5, x + W, y + 0.5, C.line2)
    local cy = y + h1 / 2
    local capy = cy - UI.lh("cap") / 2
    local px = x + s(14)
    -- length
    local tw
    if UI.ChordPattern() then -- the pattern sets the length: its own bars
        px = UI.cap(px, capy, "RHYTHM") + s(8)
        tw = s(136)
        if UI.dropbtn("##rhythm_chord", px, cy - s(12), tw, s(24), function(bx, by, bw, bh, hov) UI.RhFace(UI.chord_rh, bx, by, bw, bh, hov) end,
            UI.chord_rh.name .. "\nInsert chord plays this pattern for " .. UI.chord_rh.bars .. " bar" .. (UI.chord_rh.bars == 1 and "" or "s")
            .. " (edit it in the RHYTHM panel above)") then
            ImGui.OpenPopup(ctx, "##rh_pick_chord")
        end
        if ImGui.BeginPopup(ctx, "##rh_pick_chord") then
            UI.RhMenuItems("chord", UI.chord_rh, function(p) if p then UI.RhSetChord(p) end ImGui.CloseCurrentPopup(ctx) end)
            ImGui.EndPopup(ctx)
        end
    elseif not UI.prog_mode then -- (a progression sets its lengths per slot, in its own panel)
        px = UI.cap(px, capy, show_chord and "LENGTH" or "STEP") + s(8)
        local items, sel = {}, 3
        for i, d in ipairs(UI.durations) do
            items[i] = { label = d[2], w = (d[2] == "1/16") and s(36) or s(32), tip = "Note length " .. d[2] }
            if d[1] == selected_duration then sel = i end
        end
        local pick
        pick, tw = UI.seg("##len", px, cy - s(12), s(24), items, sel, "monoS")
        if pick then selected_duration = UI.durations[pick][1] end
    end
    if tw then px = px + tw + s(UI.ChordPattern() and 16 or 11) end
    if show_chord then
        px = UI.cap(px, capy, "STRUM") + s(UI.prog_mode and 8 or 6)
        local siw = s(UI.prog_mode and 28 or 25) -- Chord mode has LENGTH and a 4th choice in the same bar
        local strum_items = { { label = "Off", w = s(UI.prog_mode and 32 or 30), tip = "All strings at once" },
                              { icon = "down", w = siw, tip = "Strum down: lowest string first" },
                              { icon = "up", w = siw, tip = "Strum up: highest string first" } }
        local cur = (Preview.strum == "Down" and 2) or (Preview.strum == "Up" and 3) or 1
        if not UI.prog_mode then
            strum_items[4] = { icon = "rhythm", w = siw, tip = "Pattern: Insert chord plays a strum or picking pattern\nfor the pattern's bars; pick the pattern on the left" }
            if UI.chord_pat then cur = 4 end
        end
        local sp, stw = UI.seg("##strum", px, cy - s(12), s(24), strum_items, cur, "body")
        if sp then
            UI.chord_pat = (sp == 4)
            r.SetExtState("TK_GTR2MIDI", "chord_pattern", tostring(UI.chord_pat), true)
            if sp < 4 then
                Preview.strum = ({ "Off", "Down", "Up" })[sp]
                r.SetExtState("TK_GTR2MIDI", "strum_mode", Preview.strum, true)
            end
        end
        px = px + stw + s(UI.prog_mode and 6 or 5)
        local nv = UI.dragval("##strum_ms", px, cy - s(12), s(UI.prog_mode and 52 or 48), s(24), Preview.strum_ms, 1, 60, "%d ms",
            "Strum time per string - drag sideways or scroll", 0.2)
        if nv then
            Preview.strum_ms = nv
            r.SetExtState("TK_GTR2MIDI", "strum_ms", tostring(nv), true)
        end
        if UI.prog_mode then
            px = UI.cap(px + s(52) + s(16), capy, "RHYTHM") + s(8)
            if UI.dropbtn("##rhythm", px, cy - s(12), s(170), s(24), function(bx, by, bw, bh, hov) UI.RhFace(UI.prog_rh, bx, by, bw, bh, hov) end,
                "The strum or picking pattern of the progression (a slot can have its own: right-click it)") then
                ImGui.OpenPopup(ctx, "##rh_pick")
            end
            if ImGui.BeginPopup(ctx, "##rh_pick") then
                UI.RhMenuItems("prog", UI.prog_rh, function(p) if p then UI.RhSetProg(p) end ImGui.CloseCurrentPopup(ctx) end)
                ImGui.EndPopup(ctx)
            end
        end
    else
        local list = UI.Steps()
        local steps, rests = #list, 0
        for _, st in ipairs(list) do if st.rest then rests = rests + 1 end end
        local num, denom = GetCurrentTimeSig()
        local qn = steps * 4 / (tonumber(selected_duration) or 4)
        local bars = qn / (num * 4 / denom)
        local txt = string.format("%d step%s%s  -  %s bar%s", steps, steps == 1 and "" or "s",
            rests > 0 and string.format(" (%d rest%s)", rests, rests == 1 and "" or "s") or "",
            (bars == math.floor(bars)) and string.format("%d", bars) or string.format("%.2f", bars), bars == 1 and "" or "s")
        UI.text("small", px, cy - UI.lh("small") / 2, C.dim, txt)
    end
    -- insert + play (in Progression mode Insert lives in the progression panel)
    local ix = x + W - s(14) + s(8)
    if not UI.prog_mode then
        local label = show_chord and "Insert chord" or "Insert sequence"
        local iw = UI.tw("btn", label) + s(42)
        ix = x + W - s(14) - iw
        if UI.pill("##insert", ix, cy - s(15), iw, s(30), "", "fill", nil,
            (show_chord and "Insert the chord" or "Insert the sequence") .. " at the edit cursor on the selected track") then
            if show_chord then UI.InsertChord() else UI.InsertSequence() end
        end
        UI.icon("insert", ix + s(12), cy - s(7), s(14), C.on_accent)
        UI.text("btn", ix + s(32), cy - UI.lh("btn") / 2, C.on_accent, label)
    end
    local pw = UI.tw("body", "Play") + s(36)
    local plx = ix - s(8) - pw
    local playing = Preview.looping
    if UI.pill("##play", plx, cy - s(15), pw, s(30), "", playing and "on" or nil, nil,
        Preview.loop and "Play it over and over on the selected track, until Stop" or "Hear it on the selected track") then
        UI.PlayCurrent()
    end
    local pc = playing and UI.accent or C.text
    UI.icon("play", plx + s(11), cy - s(6), s(12), pc)
    UI.text("body", plx + s(28), cy - UI.lh("body") / 2, pc, "Play")
    local sq = s(30)
    local stx = plx - s(6) - sq
    if UI.pill("##stop", stx, cy - s(15), sq, sq, "", nil, nil, "Stop playing") then Preview.Stop() end
    UI.icon("stop", stx + s(8), cy - s(7), s(14), C.text)
    local rpx = stx - s(6) - sq
    if UI.pill("##repeat", rpx, cy - s(15), sq, sq, "", Preview.loop and "on" or nil, nil,
        Preview.loop and "Repeat is on: Play keeps going until Stop" or "Repeat: Play keeps going until Stop") then
        Preview.loop = not Preview.loop
        r.SetExtState("TK_GTR2MIDI", "preview_loop", tostring(Preview.loop), true)
    end
    UI.icon("loop", rpx + s(7), cy - s(8), s(16), Preview.loop and UI.accent or C.text)

    -- status line
    local sy = y + h1
    local scy = sy + h2 / 2 - s(2)
    px = x + s(14)
    local changed, nv, cw = UI.check("##into", px, scy - s(8), "Into selected item", insert_in_existing,
        "Add the notes to the selected MIDI item instead of making a new one")
    if changed then insert_in_existing = nv end
    px = px + (cw or (UI.s(18) + UI.tw("small", "Into selected item"))) + s(10)
    if show_chord then -- Chord and Progression mode
        UI.text("small", px, scy - UI.lh("small") / 2, C.line, "|")
        px = px + s(10)
        local nc, nn, nw = UI.check("##prog_names", px, scy - s(8), "Chord names", UI.prog_names,
            (UI.prog_mode and "Write each chord name" or "Write the chord name") .. " as a Cue text event in the MIDI item\n(MIDI editor: text events lane; ReaTab Hero shows it above the tab)")
        if nc then
            UI.prog_names = nn
            r.SetExtState("TK_GTR2MIDI", "prog_names", tostring(nn), true)
        end
        px = px + (nw or (UI.s(18) + UI.tw("small", "Chord names"))) + s(10)
    end
    UI.text("small", px, scy - UI.lh("small") / 2, C.line, "|")
    px = px + s(10)
    UI.text("small", px, scy - UI.lh("small") / 2, C.faint, "Velocity")
    px = px + UI.tw("small", "Velocity") + s(6)
    local vel = UI.minislider("##vel", px, scy - s(7), s(56), Preview.velocity, 1, 127, "Velocity for Play and Insert")
    if vel then
        Preview.velocity = vel
        r.SetExtState("TK_GTR2MIDI", "note_velocity", tostring(vel), true)
    end
    px = px + s(62)
    UI.text("monoS", px, scy - UI.lh("monoS") / 2, C.text2, tostring(Preview.velocity))
    px = px + s(30)
    UI.text("small", px, scy - UI.lh("small") / 2, C.line, "|")
    px = px + s(10)
    local ch_label = per_string_channels and string.format("Channel per string, 1-%d", num_strings) or "All on channel 1"
    local chw = UI.tw("small", ch_label)
    local chc, chh = UI.hit("##chmode", px, scy - s(8), chw, s(16))
    UI.text("small", px, scy - UI.lh("small") / 2, chh and C.white or C.faint, ch_label)
    UI.tip("Click to switch: one MIDI channel per string (1 = highest string) or everything on channel 1")
    if chc then
        per_string_channels = not per_string_channels
        r.SetExtState("TK_GTR2MIDI", "per_string_channels", tostring(per_string_channels), true)
    end
    -- right: message, or the track we play on
    local msg, mcol
    if status_message ~= "" then
        msg, mcol = status_message:gsub("\n", " "), status_color
    else
        local tr = r.GetSelectedTrack(0, 0)
        if tr then
            local _, tname = r.GetTrackName(tr)
            msg, mcol = "Track: " .. (tname or ""), C.faint
        else
            msg, mcol = "No track selected", C.warn
        end
    end
    local mw = UI.tw("small", msg)
    local mx = math.max(px + chw + s(16), x + W - s(14) - mw)
    UI.text("small", mx, scy - UI.lh("small") / 2, mcol, msg)
    return y + h1 + h2
end

------------------------------------------------------------------------
-- Progression mode: a row of slots, each one chord for a length in bars. The chord card and
-- the neck edit the selected slot (UI.ProgSync writes it back every frame).
-- GTR2MIDI_Progressions.txt keeps saved ones (not in the ReaPack package, like the riffs).
------------------------------------------------------------------------
UI.prog = { slots = {}, sel = nil, name = nil, new_len = 1, last_seen = nil, enc = nil }
UI.prog_lens = { 0.25, 0.5, 0.75, 1, 2, 4 }
UI.prog_file = script_path .. separator .. "GTR2MIDI_Progressions.txt"

function UI.ProgLenLabel(len)
    if len == 0.25 then return "1/4" elseif len == 0.5 then return "1/2" elseif len == 0.75 then return "3/4"
    elseif len == 1 then return "1 bar" end
    return string.format("%g bars", len)
end
function UI.FingerStr(arr)
    if type(arr) ~= "table" then return nil end
    local t = {}
    for i, v in ipairs(arr) do t[i] = tostring(v) end
    return table.concat(t, " ")
end
function UI.FingerArr(str)
    local t = {}
    for v in (str or ""):gmatch("%d+") do t[#t + 1] = tonumber(v) end
    return #t > 0 and t or nil
end
-- slot = grip | fingers | length in bars | engine root | engine type [| own strum pattern] ;
-- slots joined by ";"
function UI.ProgEncode(slots)
    local out = {}
    for i, sl in ipairs(slots) do
        local f = { sl.grip or "", sl.fingers or "", tostring(sl.len or 1), tostring(sl.gr or ""), tostring(sl.gt or "") }
        if sl.rh then f[6] = UI.RhEncode(sl.rh) end
        out[i] = table.concat(f, "|")
    end
    return table.concat(out, ";")
end
function UI.ProgDecode(str)
    local slots = {}
    for part in (str or ""):gmatch("[^;]+") do
        local g, f, l, gr, gt, rest = part:match("^([^|]*)|([^|]*)|([^|]*)|([^|]*)|([^|]*)(.*)$")
        if g then
            local rh = rest:match("^|(.+)$")
            slots[#slots + 1] = { grip = g, fingers = (f ~= "") and f or nil, len = tonumber(l) or 1, gr = tonumber(gr), gt = tonumber(gt),
                                  rh = rh and UI.RhDecode and UI.RhDecode(rh) or nil }
        end
    end
    return slots
end
UI.prog.slots = UI.ProgDecode(r.GetExtState("TK_GTR2MIDI", "prog_current"))
if r.GetExtState("TK_GTR2MIDI", "prog_name") ~= "" then UI.prog.name = r.GetExtState("TK_GTR2MIDI", "prog_name") end

-- The sequence (with the name of the riff it came from) and the note length stay over a
-- restart, until you clear or change them yourself
do
    local sq = r.GetExtState("TK_GTR2MIDI", "seq_current")
    if sq ~= "" then input_sequence = sq end
    local nm = r.GetExtState("TK_GTR2MIDI", "seq_name")
    if nm ~= "" then UI.seq_name = nm end
    local d = r.GetExtState("TK_GTR2MIDI", "note_length")
    for _, dd in ipairs(UI.durations) do if dd[1] == d then selected_duration = d end end
end
function UI.SaveSession()
    if ImGui.IsAnyItemActive(ctx) then return end -- typing or dragging: save when done
    local now = table.concat({ input_sequence or "", UI.seq_name or "", selected_duration or "" }, "\n")
    if now == UI.saved_session then return end
    UI.saved_session = now
    r.SetExtState("TK_GTR2MIDI", "seq_current", input_sequence or "", true)
    r.SetExtState("TK_GTR2MIDI", "seq_name", UI.seq_name or "", true)
    r.SetExtState("TK_GTR2MIDI", "note_length", selected_duration or "4", true)
end

-- Name, root and frets of a slot; cached until its chord or the tuning changes
function UI.SlotInfo(sl)
    local key = (sl.grip or "") .. "|" .. tostring(sl.gr) .. "|" .. tostring(sl.gt) .. "|" .. num_strings .. "|" .. table.concat(base_notes, ",")
        .. "|" .. UI.prog.key_root .. ":" .. UI.prog.key_mode .. "|" .. UI.my_gen .. "|" .. tostring(UI.solfege)
    if sl.ikey == key then return sl.info end
    local frets, notes = {}, {}
    for f in (sl.grip or ""):gmatch("%S+") do frets[#frets + 1] = f end
    for c = 1, math.min(#frets, num_strings) do
        local f, base = tonumber(frets[c]), base_notes[num_strings + 1 - c]
        if f and base then notes[#notes + 1] = base + f end
    end
    local mine = (sl.grip or "") ~= "" and UI.MyFind(sl.grip) or nil
    local info = { frets = frets, notes = notes }
    if mine and mine.name then
        info.root, info.mine = mine.root, mine
        info.name_root, info.name_rest = UI.SplitName(mine.name)
    else
        local root, typ = sl.gr, sl.gt
        if not (root and typ and ChordEngine.Formulas[typ]) then root, typ = UI.Identify(notes) end
        info.root, info.type = root, typ
        if root and typ then
            info.name_root, info.name_rest = UI.PcName(root), UI.TypeLabel(typ)
        elseif #notes > 0 then
            info.name_root, info.name_rest = "?", ""
        end
    end
    sl.ikey, sl.info = key, info
    return info
end

-- Select a slot: its chord goes into the chord card, the engine is set to its root + type
function UI.SelectSlot(i, quiet)
    local P = UI.prog
    local sl = P.slots[i]
    if not sl then P.sel = nil return end
    P.sel = i
    input_chord = sl.grip or ""
    quick_chord_input, status_message = "", ""
    local fa = UI.FingerArr(sl.fingers)
    if fa and input_chord ~= "" then chord_fingers[input_chord] = fa end
    if use_chord_generator and input_chord ~= "" then
        local info = UI.SlotInfo(sl)
        if info.root and info.type then
            gen_root_note, gen_chord_type_idx = info.root, info.type
            gen_voicings = UI.Solve(gen_root_note, gen_chord_type_idx)
            gen_selected_idx = 0
            for k, v in ipairs(gen_voicings) do if v.grip == input_chord then gen_selected_idx = k break end end
        end
    end
    P.last_seen = input_chord
    if not quiet and input_chord ~= "" then Preview.Chord(input_chord) end
end

-- Every frame in Progression mode: what the chord card / neck made goes into the selected
-- slot; a chord picked with no slot selected becomes a new slot at the end.
function UI.ProgSync()
    local P = UI.prog
    if P.last_seen == nil then P.last_seen = input_chord end
    local sl = P.sel and P.slots[P.sel]
    if not sl and input_chord ~= "" and input_chord ~= P.last_seen then
        sl = { grip = "", len = P.new_len }
        P.slots[#P.slots + 1] = sl
        P.sel = #P.slots
    end
    if sl then
        if sl.grip ~= input_chord then
            sl.grip = input_chord
            local v = gen_voicings[gen_selected_idx]
            if use_chord_generator and v and v.grip == input_chord then sl.gr, sl.gt = gen_root_note, gen_chord_type_idx
            else sl.gr, sl.gt = nil, nil end
        end
        sl.fingers = (input_chord ~= "") and UI.FingerStr(chord_fingers[input_chord]) or nil
    end
    P.last_seen = input_chord
    UI.ProgKeep()
end

-- Write the slots down when they changed, so they survive a restart
function UI.ProgKeep()
    local P = UI.prog
    local enc = UI.ProgEncode(P.slots)
    if enc ~= P.enc then
        P.enc = enc
        r.SetExtState("TK_GTR2MIDI", "prog_current", enc, true)
        r.SetExtState("TK_GTR2MIDI", "prog_name", P.name or "", true)
    end
end

-- Chord mode: the chord on the neck becomes a new slot at the end of the progression.
-- It is the selected slot when you go to Progression mode, so you see what you added.
function UI.AddChordToProg()
    local P = UI.prog
    local n = 0
    for _ in input_chord:gmatch("%S+") do n = n + 1 end
    if n ~= num_strings then
        UI.SetStatus(string.format("Chord has %d positions, tuning has %d strings", n, num_strings))
        return
    end
    UI.HistTrack("prog") -- each added chord is its own undo step in Progression mode
    local sl = { grip = input_chord, len = P.new_len, fingers = UI.FingerStr(chord_fingers[input_chord]) or nil }
    local v = gen_voicings[gen_selected_idx]
    if use_chord_generator and v and v.grip == input_chord then sl.gr, sl.gt = gen_root_note, gen_chord_type_idx end
    P.slots[#P.slots + 1] = sl
    P.sel = #P.slots
    UI.HistTrack("prog")
    UI.ProgKeep()
    local info = UI.SlotInfo(sl)
    UI.SetStatus(string.format("Added %s%s to the progression, slot %d", info.name_root or "?", info.name_rest or "", P.sel), UI.C.green)
end

-- Remove a slot (menu, Alt+click, Delete)
function UI.RemoveSlot(i)
    local P = UI.prog
    if not P.slots[i] then return end
    table.remove(P.slots, i)
    if P.sel == i then P.sel = nil; P.last_seen = input_chord
    elseif P.sel and P.sel > i then P.sel = P.sel - 1 end
end

function UI.ProgBars()
    local bars, chords = 0, 0
    for _, sl in ipairs(UI.prog.slots) do
        bars = bars + (sl.len or 1)
        if (sl.grip or "") ~= "" then chords = chords + 1 end
    end
    return bars, chords
end

-- "4 chords  -  4 bars  -  0:08"
function UI.ProgSum()
    local bars, chords = UI.ProgBars()
    local num, denom = GetCurrentTimeSig()
    local bpm = r.Master_GetTempo()
    if not bpm or bpm <= 0 then bpm = 120 end
    local secs = math.floor(bars * (num * 4 / denom) * 60 / bpm + 0.5)
    return string.format("%d chord%s  -  %g bar%s  -  %d:%02d", chords, chords == 1 and "" or "s", bars, bars == 1 and "" or "s", secs // 60, secs % 60), chords
end

-- The slots as chords in time for Preview.PlayChords (an empty slot is a rest)
function UI.ProgChords()
    local num, denom = GetCurrentTimeSig()
    local bpm = r.Master_GetTempo()
    if not bpm or bpm <= 0 then bpm = 120 end
    local list = {}
    local qn_bar, spq = num * 4 / denom, 60 / bpm
    for i, sl in ipairs(UI.prog.slots) do
        local notes = ((sl.grip or "") ~= "") and Preview.ChordNotes(sl.grip) or {}
        local hits = UI.ProgHits((sl.len or 1) * qn_bar, qn_bar, sl, true)
        for _, hit in ipairs(hits) do hit.at, hit.len = hit.at * spq, hit.len * spq end
        list[i] = { notes = notes, dur = (sl.len or 1) * qn_bar * spq, step = i, hits = hits }
    end
    return list
end

-- only = a slot index: insert just that slot's chord (double-click on a slot, or its menu)
function UI.InsertProgression(only)
    local P = UI.prog
    local list = only and { P.slots[only] } or P.slots
    local bars, chords = 0, 0
    for _, sl in ipairs(list) do
        bars = bars + (sl.len or 1)
        if (sl.grip or "") ~= "" then chords = chords + 1 end
    end
    if chords == 0 then UI.SetStatus(only and "This slot has no chord yet" or "The progression has no chords yet") return end
    if not r.GetSelectedTrack(0, 0) then UI.SetStatus("Select a track first") return end
    local num, denom = GetCurrentTimeSig()
    local qn_bar = num * 4 / denom
    UI.prog_qn = bars * qn_bar
    r.Undo_BeginBlock()
    r.PreventUIRefresh(1)
    local cursor_pos = r.GetCursorPosition()
    local _, take = CreateMIDIItem("progression")
    local skipped = 0
    if take then
        local ppq_qn = GetTakePPQ(take)
        local pos = insert_in_existing and r.MIDI_GetPPQPosFromProjTime(take, cursor_pos) or 0
        local names = {}
        local art_st = {}
        for _, sl in ipairs(list) do
            local len_ppq = math.floor((sl.len or 1) * qn_bar * ppq_qn + 0.5)
            local frets = {}
            for f in (sl.grip or ""):gmatch("%S+") do frets[#frets + 1] = f end
            if #frets == num_strings then
                local fa = UI.FingerArr(sl.fingers)
                if fa then chord_fingers[sl.grip] = fa end
                for _, hit in ipairs(UI.ProgHits((sl.len or 1) * qn_bar, qn_bar, sl, true)) do
                    local at = pos + math.floor(hit.at * ppq_qn + 0.5)
                    local hl = math.floor((hit.at + hit.len) * ppq_qn + 0.5) - math.floor(hit.at * ppq_qn + 0.5)
                    local nl = math.max(1, math.min(hl, pos + len_ppq - at))
                    UI.ArtInsert(take, UI.ArtPlan(hit, r.MIDI_GetProjTimeFromPPQPos(take, at), r.MIDI_GetProjTimeFromPPQPos(take, at + nl), art_st))
                    InsertChord(take, frets, nl, at, hit.up,
                        UI.ArtVel(hit, math.max(1, math.min(127, math.floor(Preview.velocity * hit.vel + 0.5)))), hit)
                end
                local info = UI.SlotInfo(sl)
                names[#names + 1] = (info.name_root or "?") .. (info.name_rest or "")
                -- type 7 = Cue: ReaTab Hero shows cues above the tab, while a plain Text event (type 1)
                -- would be glued to the name of the note under it
                if UI.prog_names then r.MIDI_InsertTextSysexEvt(take, false, false, pos, 7, names[#names]) end
            elseif #frets > 0 then
                skipped = skipped + 1
            else
                names[#names + 1] = "-"
            end
            pos = pos + len_ppq
        end
        UI.ArtInsert(take, UI.ArtEnd(r.MIDI_GetProjTimeFromPPQPos(take, pos), art_st))
        r.MIDI_Sort(take)
        r.GetSetMediaItemTakeInfo_String(take, "P_NAME", ((P.name and not only) and (P.name .. ": ") or "") .. table.concat(names, " - "), true)
        r.SetEditCurPos(r.MIDI_GetProjTimeFromPPQPos(take, pos), true, true)
    end
    r.PreventUIRefresh(-1)
    r.UpdateArrange()
    r.Undo_EndBlock(only and "TK GTR2MIDI: Insert chord from progression" or "TK GTR2MIDI: Insert progression", -1)
    if skipped > 0 then UI.SetStatus(string.format("%d chord%s skipped: not %d strings", skipped, skipped == 1 and "" or "s", num_strings)) end
end

-- Saved progressions: name TAB slots TAB tuning TAB key ("9|minor")
function UI.LoadProgs()
    UI.progs = {}
    local f = io.open(UI.prog_file, "r")
    if not f then return end
    for line in f:lines() do
        local name, data, tun, key, rh = line:match("^([^\t]+)\t([^\t]*)\t?([^\t]*)\t?([^\t]*)\t?([^\t]*)")
        if name and data and data ~= "" then
            local e = { name = name, data = data, tuning = (tun ~= "") and tun or nil, rh = (rh and rh ~= "") and rh or nil }
            local kr, km = (key or ""):match("^(%d+)|(%a+)$")
            if kr then e.key, e.key_root, e.key_mode = key, math.floor(tonumber(kr)) % 12, km end
            UI.progs[#UI.progs + 1] = e
        end
    end
    f:close()
end
function UI.WriteProgs()
    local f = io.open(UI.prog_file, "w")
    if not f then UI.SetStatus("Could not write " .. UI.prog_file) return false end
    for _, e in ipairs(UI.progs) do f:write(e.name, "\t", e.data, "\t", e.tuning or "", "\t", e.key or "", "\t", e.rh or "", "\n") end
    f:close()
    return true
end
function UI.FindProg(name)
    for i, e in ipairs(UI.progs) do if e.name:lower() == name:lower() then return i end end
end
function UI.StoreProg(name)
    name = (name or ""):gsub("[\t\r\n]", " "):match("^%s*(.-)%s*$")
    if name == "" or #UI.prog.slots == 0 then return false end
    local P = UI.prog
    local e = { name = name, data = UI.ProgEncode(P.slots), tuning = selected_tuning,
                key = P.key_root .. "|" .. P.key_mode, key_root = P.key_root, key_mode = P.key_mode,
                rh = UI.RhEncode(UI.prog_rh) }
    local i = UI.FindProg(name)
    if i then UI.progs[i] = e else UI.progs[#UI.progs + 1] = e end
    table.sort(UI.progs, function(a, b) return a.name:lower() < b.name:lower() end)
    if UI.WriteProgs() then
        UI.prog.name = name
        UI.prog.enc = nil -- write the name to ExtState too
        UI.SetStatus("Saved \"" .. name .. "\"", UI.C.green)
    end
    return true
end
function UI.RecallProg(i)
    local e = UI.progs[i]
    if not e then return end
    if Preview.looping then Preview.Stop() end
    local P = UI.prog
    P.slots, P.name, P.enc = UI.ProgDecode(e.data), e.name, nil
    if e.key then P.key_root, P.key_mode = e.key_root, UI.Mode(e.key_mode).id; UI.SaveKey() end
    if e.rh then local p = UI.RhDecode(e.rh); if p then UI.RhSetProg(p) end end
    if #P.slots > 0 then UI.SelectSlot(1, true) else P.sel = nil end
    local note = (e.tuning and e.tuning ~= selected_tuning) and (" - saved in " .. e.tuning .. " tuning") or ""
    UI.SetStatus("Loaded \"" .. e.name .. "\"" .. note, note ~= "" and UI.C.warn or UI.C.green)
end
function UI.DeleteProg(i)
    local e = table.remove(UI.progs, i)
    if e and UI.WriteProgs() then UI.SetStatus("Deleted \"" .. e.name .. "\"", UI.C.dim) end
end
UI.LoadProgs()

------------------------------------------------------------------------
-- Progression, phase 2 and 3: a key with roman numerals, the key's own chords as buttons,
-- ready-made progressions, smooth voicings, a strum rhythm ("Every") and chord names as text
-- events in the MIDI item.
------------------------------------------------------------------------
-- Scales a key can have. steps = the seven notes; parent = how far the tonic sits above the
-- major scale with the same notes (C Dorian has the notes of B-flat major: parent 2).
UI.modes = {
    { id = "major",      name = "Major",       full = "major",          parent = 0,  steps = { 0, 2, 4, 5, 7, 9, 11 }, desc = "Ionian: the everyday major scale" },
    { id = "dorian",     name = "Dorian",      full = "Dorian",         parent = 2,  steps = { 0, 2, 3, 5, 7, 9, 10 }, desc = "minor with a major 6th: soul, funk, Santana" },
    { id = "phrygian",   name = "Phrygian",    full = "Phrygian",       parent = 4,  steps = { 0, 1, 3, 5, 7, 8, 10 }, desc = "minor with a b2: Spanish, flamenco, metal" },
    { id = "lydian",     name = "Lydian",      full = "Lydian",         parent = 5,  steps = { 0, 2, 4, 6, 7, 9, 11 }, desc = "major with a #4: dreamy, film music" },
    { id = "mixolydian", name = "Mixolydian",  full = "Mixolydian",     parent = 7,  steps = { 0, 2, 4, 5, 7, 9, 10 }, desc = "major with a b7: rock, blues, folk" },
    { id = "minor",      name = "Minor",       full = "minor",          parent = 9,  steps = { 0, 2, 3, 5, 7, 8, 10 }, desc = "Aeolian: the natural minor scale (+ the borrowed V)", borrow_v = true },
    { id = "locrian",    name = "Locrian",     full = "Locrian",        parent = 11, steps = { 0, 1, 3, 5, 6, 8, 10 }, desc = "b2 and b5: dark and unstable" },
    { id = "harmonic",   name = "Harm. minor", full = "harmonic minor", parent = 9,  steps = { 0, 2, 3, 5, 7, 8, 11 }, desc = "minor with a major 7th: classical, gypsy" },
    { id = "melodic",    name = "Mel. minor",  full = "melodic minor",  parent = 9,  steps = { 0, 2, 3, 5, 7, 9, 11 }, desc = "minor with a major 6th and 7th: jazz" },
}
function UI.Mode(id)
    id = id or UI.prog.key_mode
    for _, m in ipairs(UI.modes) do if m.id == id then return m end end
    return UI.modes[1]
end
do
    local kr, km = r.GetExtState("TK_GTR2MIDI", "prog_key"):match("^(%d+)|(%a+)$")
    UI.prog.key_root = math.floor(tonumber(kr) or 0) % 12
    UI.prog.key_mode = UI.Mode(km).id
end
UI.prog_follow   = r.GetExtState("TK_GTR2MIDI", "prog_follow") ~= "false"   -- chords move along with the key
UI.key_hints     = r.GetExtState("TK_GTR2MIDI", "key_hints") == "true"      -- the key also in Chord / Sequence
UI.neck_scale    = r.GetExtState("TK_GTR2MIDI", "neck_scale") ~= "false"    -- the key's notes on the neck
-- Is there a key to show? Progression always has one; Chord and Sequence only when chosen
function UI.KeyOn() return UI.prog_mode or UI.key_hints end
UI.prog_sevenths = r.GetExtState("TK_GTR2MIDI", "prog_sevenths") == "true"  -- the key's chords as 7th chords
UI.prog_names    = r.GetExtState("TK_GTR2MIDI", "prog_names") ~= "false"    -- chord names as text events

------------------------------------------------------------------------
-- Rhythm (strum patterns). A pattern is one or two bars of cells on a 1/8 or 1/16 grid:
-- D down, U up, X chuck (a short muted hit that also stops the ringing), M palm mute,
-- H natural harmonic (both down strokes; see the Articulations window), . let ring.
-- Each cell can be accented, and can play all strings, the low half or the high half.
-- The first five are the old EVERY choices: like EVERY they follow the STRUM arrow.
-- Text form (ExtState, saved progressions, GTR2MIDI_Rhythms.txt):
--   name ~ grid (8|16) ~ bars ~ cells ~ accents (0/1) ~ strings (a/l/h) ~ swing % ~ flags (o once, s simple)
-- A picking pattern has "pick" instead of strokes: five rows of cells, highest string first
-- (a ring, m middle, i index, q alternate bass, p bass), . nothing, x pluck, X accented pluck.
-- In the text form the five rows stand in the place of the cells, with / between them.
------------------------------------------------------------------------
UI.rh_builtin = {
    { name = "Once (let ring)",  group = "Simple (one strum per slot ... every 1/8)", once = true, simple = true, g = 8, bars = 1, cells = "D.......",
      tip = "One strum per slot, held for its length" },
    { name = "Every bar",        group = "Simple (one strum per slot ... every 1/8)", simple = true, g = 8, bars = 1, cells = "D......." },
    { name = "Every 1/2",        group = "Simple (one strum per slot ... every 1/8)", simple = true, g = 8, bars = 1, cells = "D...D..." },
    { name = "Every 1/4",        group = "Simple (one strum per slot ... every 1/8)", simple = true, g = 8, bars = 1, cells = "D.D.D.D." },
    { name = "Every 1/8",        group = "Simple (one strum per slot ... every 1/8)", simple = true, g = 8, bars = 1, cells = "DUDUDUDU" },
    { name = "Folk",             group = "Pop & folk", g = 8,  bars = 1, cells = "D.DU.UDU", acc = "10100010" },
    { name = "Pop 8ths",         group = "Pop & folk", g = 8,  bars = 1, cells = "D.DUDUDU", acc = "10001000" },
    { name = "Push",             group = "Pop & folk", g = 8,  bars = 1, cells = "D.D.D.DU", acc = "10000001" },
    { name = "Boom-chick",       group = "Pop & folk", g = 8,  bars = 1, cells = "D.DUD.DU", str = "lahhlahh" },
    { name = "Rock 8ths",        group = "Rock",       g = 8,  bars = 1, cells = "DDDDDDDD", acc = "10101010" },
    { name = "Power downs",      group = "Rock",       g = 8,  bars = 1, cells = "D.DD.DD.", acc = "10010010" },
    { name = "Offbeat chops",    group = "Reggae & ska", g = 8, bars = 1, cells = ".X.X.X.X" },
    { name = "Ska ups",          group = "Reggae & ska", g = 8, bars = 1, cells = ".U.U.U.U" },
    { name = "Funk 16ths",       group = "Funk",       g = 16, bars = 1, cells = "DXUXDUXUDXUD.UXU", acc = "1000000010000001" },
    { name = "Waltz boom-chick", group = "3/4 and 6/8", g = 8, bars = 1, cells = "D.D.D.", str = "lahaha" },
    { name = "Ballad 6/8",       group = "3/4 and 6/8", g = 8, bars = 1, cells = "D.DUDU", acc = "100100" },
    { name = "Shuffle",          group = "Shuffle",    g = 8,  bars = 1, cells = "D.DUD.DU", acc = "10001000", swing = 60 },
    -- picking:                                                              ring      middle    index     alt bass  bass
    { name = "Rising",            group = "Broken chords", g = 8,  bars = 1, pick = "....x.../...x..../..x...../.x....../X......." },
    { name = "Falling",           group = "Broken chords", g = 8,  bars = 1, pick = ".x...x../..x...x./...x...x/....x.../X......." },
    { name = "Up and down",       group = "Broken chords", g = 8,  bars = 1, pick = "....x.../...x.x../..x...x./.x.....x/X......." },
    { name = "P-I-M-A",           group = "Fingerstyle",   g = 8,  bars = 1, pick = "...x...x/..x...x./.x...x../....x.../X......." },
    { name = "P-I-M-A-M-I",       group = "Fingerstyle",   g = 16, bars = 1,
      pick = "...x.......x..../..x.x.x...x.x.x./.x...x.x.x...x.x/........x......./X..............." },
    { name = "Bass and pinch",    group = "Fingerstyle",   g = 8,  bars = 1, pick = "..x...x./..x...x./..x...x./....x.../X......." },
    { name = "Travis",            group = "Travis",        g = 8,  bars = 1, pick = "......../...x...x/.....x../..x...x./X...X..." },
    { name = "Travis + melody",   group = "Travis",        g = 8,  bars = 1, pick = "X..x..../.......x/.....x../..x...x./X...X..." },
    { name = "Waltz picking",     group = "3/4 and 6/8",   g = 8,  bars = 1, pick = "..x.x./..x.x./..x.x./....../X....." },
    { name = "Ballad 6/8 picking", group = "3/4 and 6/8",  g = 8,  bars = 1, pick = "...x../..x.x./.x...x/....../X....." },
}
UI.pk_rows = { "a", "m", "i", "q", "p" }
UI.pk_names = { a = "Ring", m = "Middle", i = "Index", q = "Alt bass", p = "Bass" }
UI.pk_tips = {
    a = "Ring finger (a): the highest string of the chord",
    m = "Middle finger (m): the second highest string of the chord",
    i = "Index finger (i): the third highest string of the chord",
    q = "Thumb (p) on its second string: the fourth string from the top, or the one next to the bass\nTravis picking goes back and forth between this one and the bass",
    p = "Thumb (p): the lowest string of the chord",
}
-- "row/row/row/row/row" -> the rows by finger, or nil when it is no picking pattern
function UI.PkParse(str)
    local rows, n = {}, nil
    for row in ((str or "") .. "/"):gmatch("([^/]*)/") do
        if not row:match("^[%.xX]+$") or (n and #row ~= n) then return nil end
        n = #row
        rows[#rows + 1] = row
    end
    if #rows ~= #UI.pk_rows then return nil end
    local pk = {}
    for i, id in ipairs(UI.pk_rows) do pk[id] = rows[i] end
    return pk
end
function UI.PkText(pk)
    local t = {}
    for i, id in ipairs(UI.pk_rows) do t[i] = pk[id] end
    return table.concat(t, "/")
end
-- Every row of a picking pattern through fn (used by Grid and Bars)
function UI.PkEach(p, fn)
    for _, id in ipairs(UI.pk_rows) do p.pick[id] = fn(p.pick[id]) end
end
-- Which string each finger plays when n strings sound, 1 = the lowest. The fingers take the top
-- three and the thumb the lowest; with few strings two of them share one, so no cell falls silent.
function UI.PkMap(n)
    local function at(k) return math.max(1, math.min(n, k)) end
    return { a = at(n), m = at(n - 1), i = at(n - 2), q = at(math.max(2, n - 3)), p = 1 }
end
UI.rh_file = script_path .. separator .. "GTR2MIDI_Rhythms.txt"
-- accents and strings filled out to the number of cells
function UI.RhNorm(p)
    if type(p.pick) == "string" then p.pick = UI.PkParse(p.pick) end
    if p.pick then -- the cells of a picking pattern only say where something happens
        local c = {}
        for k = 1, #p.pick.p do
            c[k] = "."
            for _, id in ipairs(UI.pk_rows) do if p.pick[id]:sub(k, k) ~= "." then c[k] = "D" end end
        end
        p.cells, p.acc, p.str = table.concat(c), "", ""
        p.once, p.simple = false, false
    end
    local n = #(p.cells or "")
    p.acc = ((p.acc or "") .. string.rep("0", n)):sub(1, n)
    p.str = ((p.str or "") .. string.rep("a", n)):sub(1, n)
    p.g = (p.g == 16) and 16 or 8
    p.bars = (p.bars == 2) and 2 or 1
    p.swing = math.max(0, math.min(100, math.floor(p.swing or 0)))
    return p
end
function UI.RhCopy(p)
    local c = {}
    for k, v in pairs(p or {}) do c[k] = v end
    if type(c.pick) == "table" then c.pick = UI.PkText(c.pick) end -- its own rows, not shared ones
    return UI.RhNorm(c)
end
function UI.RhEncode(p)
    if not p then return "" end
    UI.RhNorm(p)
    local name = (p.name or "Pattern"):gsub("[~|;\t\r\n]", " ")
    if p.pick then return table.concat({ name, tostring(p.g), tostring(p.bars), UI.PkText(p.pick), "", "", tostring(p.swing), "" }, "~") end
    return table.concat({ name, tostring(p.g), tostring(p.bars), p.cells or "", p.acc, p.str, tostring(p.swing),
        (p.once and "o" or "") .. (p.simple and "s" or "") }, "~")
end
function UI.RhDecode(str)
    local f = {}
    for v in ((str or "") .. "~"):gmatch("([^~]*)~") do f[#f + 1] = v end
    if #f >= 4 and f[4]:find("/", 1, true) then
        local pk = UI.PkParse(f[4])
        return pk and UI.RhNorm({ name = f[1], g = tonumber(f[2]), bars = tonumber(f[3]), pick = pk, swing = tonumber(f[7]) }) or nil
    end
    if #f < 4 or not f[4]:match("^[DUXMH%.]+$") then return nil end
    return UI.RhNorm({ name = f[1], g = tonumber(f[2]), bars = tonumber(f[3]), cells = f[4], acc = f[5], str = f[6],
        swing = tonumber(f[7]), once = (f[8] or ""):find("o", 1, true) ~= nil, simple = (f[8] or ""):find("s", 1, true) ~= nil })
end
for _, p in ipairs(UI.rh_builtin) do UI.RhNorm(p); p.builtin = true end
-- my own patterns
function UI.RhLoadMine()
    UI.rh_mine = {}
    local f = io.open(UI.rh_file, "r")
    if not f then return end
    for line in f:lines() do
        if not line:match("^#") then
            local p = UI.RhDecode(line)
            if p then p.group = "My patterns"; UI.rh_mine[#UI.rh_mine + 1] = p end
        end
    end
    f:close()
end
function UI.RhWriteMine()
    local f = io.open(UI.rh_file, "w")
    if not f then UI.SetStatus("Could not write " .. UI.rh_file) return false end
    f:write("# TK GTR2MIDI - my strum and picking patterns. Written by the script: make them in the RHYTHM panel.\n")
    for _, p in ipairs(UI.rh_mine) do f:write(UI.RhEncode(p), "\n") end
    f:close()
    return true
end
function UI.RhFindMine(name)
    for i, p in ipairs(UI.rh_mine) do if p.name:lower() == (name or ""):lower() then return i end end
end
UI.RhLoadMine()
-- the progression's pattern (the EVERY choice of 1.1 and before carries over)
function UI.RhSetProg(p)
    UI.prog_rh = UI.RhCopy(p)
    UI.prog_rh.group = nil
    r.SetExtState("TK_GTR2MIDI", "prog_rhythm", UI.RhEncode(UI.prog_rh), true)
end
do
    local p = UI.RhDecode(r.GetExtState("TK_GTR2MIDI", "prog_rhythm"))
    if not p then
        local old = math.floor(tonumber(r.GetExtState("TK_GTR2MIDI", "prog_every")) or 1)
        p = UI.rh_builtin[(old >= 1 and old <= 5) and old or 1]
    end
    UI.prog_rh = UI.RhCopy(p)
end
-- the slots were read before the patterns could be: read them again, with their own patterns
UI.prog.slots = UI.ProgDecode(r.GetExtState("TK_GTR2MIDI", "prog_current"))
-- Chord mode: STRUM = Pattern strums this pattern over its own bars
UI.chord_pat = r.GetExtState("TK_GTR2MIDI", "chord_pattern") == "true"
do
    local p = UI.RhDecode(r.GetExtState("TK_GTR2MIDI", "chord_rhythm"))
    if not p then for _, b in ipairs(UI.rh_builtin) do if b.name == "Folk" then p = b end end end
    UI.chord_rh = UI.RhCopy(p)
    UI.chord_rh.group = nil
end
function UI.RhSetChord(p)
    UI.chord_rh = UI.RhCopy(p)
    UI.chord_rh.group = nil
    r.SetExtState("TK_GTR2MIDI", "chord_rhythm", UI.RhEncode(UI.chord_rh), true)
end
function UI.ChordPattern() return show_chord and not UI.prog_mode and UI.chord_pat end
-- humanize: timing +-ms, velocity +-%, strum speed +-%
do
    local a, b, c = r.GetExtState("TK_GTR2MIDI", "rh_humanize"):match("^(%d+)|(%d+)|(%d+)$")
    UI.hum = { ms = tonumber(a) or 0, vel = tonumber(b) or 0, spd = tonumber(c) or 0 }
end
function UI.HumSave()
    r.SetExtState("TK_GTR2MIDI", "rh_humanize", UI.hum.ms .. "|" .. UI.hum.vel .. "|" .. UI.hum.spd, true)
end
-- The low or the high half of a chord (notes or string numbers, lowest first)
function UI.PartOf(list, part)
    local n = #list
    local k = math.max(1, math.ceil(n / 2))
    local out = {}
    if part == "low" then for i = 1, math.min(k, n) do out[#out + 1] = list[i] end
    else for i = math.max(1, n - k + 1), n do out[#out + 1] = list[i] end end
    return out
end
-- Grid labels of one bar: 1 & 2 & ... or 1 e & a 2 ...
function UI.RhLabel(p, c)
    if p.g == 16 then return (c % 4 == 0) and tostring(c // 4 + 1) or ({ "e", "&", "a" })[c % 4] end
    return (c % 2 == 0) and tostring(c // 2 + 1) or "&"
end

-- The strokes of a pattern over a slot: { at = quarter notes from the slot start, len, up, vel,
-- part, mute, strum (ms) }. A bar of the project's meter plays the pattern's bar from its start:
-- a 4/4 pattern in 3/4 loses its last beat, a 3/4 pattern in 4/4 lets the last beat ring.
-- notes = the chord's notes, lowest string first: only a picking pattern needs them.
function UI.RhHits(p, len_qn, qn_bar, humanize, force, notes)
    if p and p.pick then return UI.PkHits(p, len_qn, qn_bar, humanize, notes) end
    local first_up = (Preview.strum == "Up")
    if not p or p.once or (p.cells or "") == "" then return { { at = 0, len = len_qn, up = first_up, vel = 1, force = force } } end
    local gq = 4 / p.g
    local bars = p.bars
    local n_bar = math.max(1, #p.cells // bars)
    local sw = p.swing / 100 * gq / 3 -- 100 % = triplet feel
    local inv = p.simple and first_up
    local hits, k = {}, 0
    while k * gq < len_qn - 1e-9 do
        local t = k * gq
        local b = math.floor((t + 1e-9) / qn_bar)
        local c = math.floor((t - b * qn_bar) / gq + 0.5)
        if c < n_bar then
            local idx = (b % bars) * n_bar + c + 1
            local ch = p.cells:sub(idx, idx)
            if ch == "D" or ch == "U" or ch == "X" or ch == "M" or ch == "H" then
                local up = (ch == "U")
                if inv then up = not up end
                local vel = (ch == "X" and 0.7) or (ch == "U" and 0.85) or (ch == "M" and 0.9) or 1
                if p.acc:sub(idx, idx) == "1" then vel = vel * 1.25 end
                local st = p.str:sub(idx, idx)
                hits[#hits + 1] = { at = t + ((c % 2 == 1) and sw or 0), up = up, vel = vel, mute = (ch == "X"), force = force,
                                    art = ({ X = "x", M = "m", H = "h" })[ch],
                                    part = (st == "l" and "low") or (st == "h" and "high") or nil }
            end
        end
        k = k + 1
    end
    for i, h in ipairs(hits) do
        h.len = (hits[i + 1] and hits[i + 1].at or len_qn) - h.at
        if h.mute then h.len = math.min(h.len, gq * 0.35)
        elseif h.art == "m" and UI.art.m.mode == "short" then h.len = math.min(h.len, gq * 0.6) end -- plain palm mute: short
    end
    if humanize and (UI.hum.ms > 0 or UI.hum.vel > 0 or UI.hum.spd > 0) then
        local bpm = r.Master_GetTempo()
        if not bpm or bpm <= 0 then bpm = 120 end
        for _, h in ipairs(hits) do
            local function wob(range) return (math.random() * 2 - 1) * range end
            if UI.hum.ms > 0 then
                local at = math.max(0, h.at + wob(UI.hum.ms) / 1000 * bpm / 60)
                h.len, h.at = math.max(0.02, h.len - (at - h.at)), at
            end
            if UI.hum.vel > 0 then h.vel = h.vel * (1 + wob(UI.hum.vel) / 100) end
            if UI.hum.spd > 0 then h.strum = math.max(1, Preview.strum_ms * (1 + wob(UI.hum.spd) / 100)) end
        end
    end
    return hits
end

-- The plucks of a picking pattern: one hit per string ("only" = which of the sounding strings, 1 = the lowest).
-- A pluck rings until the same string is plucked again, or to the end of the slot.
function UI.PkHits(p, len_qn, qn_bar, humanize, notes)
    local hits = {}
    if not notes or #notes == 0 then return hits end
    local map = UI.PkMap(#notes)
    local gq = 4 / p.g
    local n_bar = math.max(1, #p.cells // p.bars)
    local sw = p.swing / 100 * gq / 3
    local function wob(range) return (math.random() * 2 - 1) * range end
    local bpm = r.Master_GetTempo()
    if not bpm or bpm <= 0 then bpm = 120 end
    local k = 0
    while k * gq < len_qn - 1e-9 do
        local t = k * gq
        local b = math.floor((t + 1e-9) / qn_bar)
        local c = math.floor((t - b * qn_bar) / gq + 0.5)
        local idx = (b % p.bars) * n_bar + c + 1
        if c < n_bar and p.cells:sub(idx, idx) == "D" then
            local at = t + ((c % 2 == 1) and sw or 0)
            if humanize and UI.hum.ms > 0 then at = math.max(0, at + wob(UI.hum.ms) / 1000 * bpm / 60) end
            at = math.min(at, len_qn - 0.02)
            local here = {} -- two fingers on one string: one pluck, the loudest
            for _, id in ipairs(UI.pk_rows) do
                local ch = p.pick[id]:sub(idx, idx)
                if ch ~= "." then
                    local s1 = map[id]
                    local vel = (ch == "X") and 1.1 or 0.85
                    if here[s1] then here[s1].vel = math.max(here[s1].vel, vel)
                    else
                        here[s1] = { at = at, up = false, vel = vel, only = s1 }
                        hits[#hits + 1] = here[s1]
                    end
                end
            end
        end
        k = k + 1
    end
    -- lengths, from the back: the same note on the same channel (a unison without a channel per
    -- string) counts as the same string, or its note-off would cut the other one
    local nxt = {}
    for i = #hits, 1, -1 do
        local h = hits[i]
        local nt = notes[h.only]
        local key = (nt.ch or 0) * 128 + nt.pitch
        h.len = math.max(0.02, (nxt[key] or len_qn) - h.at)
        if not nxt[key] or nxt[key] > h.at then nxt[key] = h.at end
        if humanize and UI.hum.vel > 0 then h.vel = h.vel * (1 + wob(UI.hum.vel) / 100) end
    end
    return hits
end

------------------------------------------------------------------------
-- Articulations for guitar VSTs. Three strokes of a strum pattern can ask the VST for its own sound:
-- X chuck (dead strings), M palm mute, H natural harmonic. Every library switches differently, so
-- each has its own way: Plain (no articulation: X short and softer, M short, H a normal stroke),
-- a keyswitch note (held while the stroke sounds, or latched, with a key back to the normal sound),
-- a CC value, or a fixed velocity. Channel and Send early are shared by all three.
-- Text form (ExtState chuck_art, a preset line in GTR2MIDI_Articulations.txt):
--   x=<art>;m=<art>;h=<art>;ch=<0-16>;lead=<ms>   <art> = mode|key|hold|back|cc|on|off|velocity
-- Test builds of 1.3.0 wrote the chuck alone: mode|key|hold|back|cc|on|off|velocity|channel|lead
------------------------------------------------------------------------
UI.art_modes = { "short", "key", "cc", "vel" }
UI.art_kinds = {
    { id = "x", cell = "X", name = "Chuck", what = "chuck / dead-string", plain = "a short, softer chord" },
    { id = "m", cell = "M", name = "Palm mute", what = "palm mute", plain = "a short chord" },
    { id = "h", cell = "H", name = "Harmonic", what = "natural harmonic", plain = "a normal chord" },
}
UI.art_file = script_path .. separator .. "GTR2MIDI_Articulations.txt"
function UI.ArtDefault(id)
    return { mode = "short", key = ({ x = 24, m = 25, h = 27 })[id] or 24, hold = true, back = 26, cc = 20, cc_on = 127, cc_off = 0, vel = 20 }
end
function UI.ArtSplit(str)
    local f = {}
    for v in ((str or "") .. "|"):gmatch("([^|]*)|") do f[#f + 1] = v end
    return f
end
function UI.ArtNum(v, lo, hi, def)
    local n = math.floor(tonumber(v) or def)
    return math.max(lo, math.min(hi, n))
end
-- one stroke's way, from its fields (nil when the mode is unknown)
function UI.ArtDecodeOne(f, id)
    local ok = false
    for _, m in ipairs(UI.art_modes) do if f[1] == m then ok = true end end
    if not ok then return nil end
    local a, N = UI.ArtDefault(id), UI.ArtNum
    a.mode, a.key, a.hold, a.back = f[1], N(f[2], 0, 127, a.key), f[3] ~= "0", N(f[4], 0, 127, a.back)
    a.cc, a.cc_on, a.cc_off, a.vel = N(f[5], 0, 127, a.cc), N(f[6], 0, 127, a.cc_on), N(f[7], 0, 127, a.cc_off), N(f[8], 1, 127, a.vel)
    return a
end
function UI.ArtEncodeOne(a)
    return table.concat({ a.mode, a.key, a.hold and 1 or 0, a.back, a.cc, a.cc_on, a.cc_off, a.vel }, "|")
end
function UI.ArtEncode(set)
    return string.format("x=%s;m=%s;h=%s;ch=%d;lead=%d", UI.ArtEncodeOne(set.x), UI.ArtEncodeOne(set.m),
        UI.ArtEncodeOne(set.h), set.ch, set.lead)
end
function UI.ArtDecode(str)
    str = str or ""
    local set, N = { ch = 0, lead = 5 }, UI.ArtNum
    if str:find("=", 1, true) then
        local any = false
        for k, v in str:gmatch("(%a+)=([^;]*)") do
            if k == "x" or k == "m" or k == "h" then
                set[k] = UI.ArtDecodeOne(UI.ArtSplit(v), k)
                any = any or set[k] ~= nil
            elseif k == "ch" then set.ch = N(v, 0, 16, 0)
            elseif k == "lead" then set.lead = N(v, 0, 50, 5) end
        end
        if not any then return nil end
    else
        local f = UI.ArtSplit(str)
        set.x = UI.ArtDecodeOne(f, "x")
        if not set.x then return nil end
        set.ch, set.lead = N(f[9], 0, 16, 0), N(f[10], 0, 50, 5)
    end
    for _, k in ipairs(UI.art_kinds) do set[k.id] = set[k.id] or UI.ArtDefault(k.id) end
    return set
end
function UI.ArtDefaultSet()
    return { x = UI.ArtDefault("x"), m = UI.ArtDefault("m"), h = UI.ArtDefault("h"), ch = 0, lead = 5 }
end
UI.art = UI.ArtDecode(r.GetExtState("TK_GTR2MIDI", "chuck_art")) or UI.ArtDefaultSet()
function UI.ArtSave() r.SetExtState("TK_GTR2MIDI", "chuck_art", UI.ArtEncode(UI.art), true) end
-- MIDI note name, middle C (60) = C4
function UI.ArtNoteName(n)
    local names = { "C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B" }
    return names[n % 12 + 1] .. tostring(n // 12 - 1)
end
-- Channels for keyswitches and CCs (0-based)
function UI.ArtChans()
    if UI.art.ch > 0 then return { UI.art.ch - 1 } end
    if per_string_channels then
        local t = {}
        for i = 1, num_strings do t[i] = i - 1 end
        return t
    end
    return { 0 }
end
-- Velocity of a stroke: Velocity mode plays the stroke at its own fixed velocity
function UI.ArtVel(hit, vel)
    local a = hit.art and UI.art[hit.art]
    if a and a.mode == "vel" then return a.vel end
    return vel
end
-- back to the normal sound from a latched stroke
function UI.ArtLeave(id, t, out)
    local a = UI.art[id]
    if a.mode == "key" then out[#out + 1] = { t = t, note = a.back, t_end = t + 0.05 }
    elseif a.mode == "cc" then out[#out + 1] = { t = t, cc = a.cc, val = a.cc_off } end
end
-- The articulation messages around one stroke, in seconds: { t, note = n, t_end } or { t, cc = n, val }.
-- st.on = the latched stroke (x, m or h), carried from stroke to stroke and chord to chord.
function UI.ArtPlan(hit, t_on, t_off, st)
    local out = {}
    local t = t_on - UI.art.lead / 1000
    local id = hit.art
    local a = id and UI.art[id]
    if a and a.mode ~= "key" and a.mode ~= "cc" then id, a = nil, nil end -- plain or velocity: nothing to send
    if st.on and st.on ~= id then
        UI.ArtLeave(st.on, t - 0.002, out)
        st.on = nil
    end
    if a then
        if a.mode == "key" and a.hold then
            out[#out + 1] = { t = t, note = a.key, t_end = t_off }
        elseif st.on ~= id then
            if a.mode == "key" then out[#out + 1] = { t = t, note = a.key, t_end = t + 0.05 }
            else out[#out + 1] = { t = t, cc = a.cc, val = a.cc_on } end
            st.on = id
        end
    end
    return out
end
-- After the last stroke: back to the normal sound, so the VST is not left on a latched one
function UI.ArtEnd(t, st)
    local out = {}
    if st.on then UI.ArtLeave(st.on, t, out); st.on = nil end
    return out
end
-- Write articulation messages into a take (never before its start)
function UI.ArtInsert(take, msgs)
    for _, m in ipairs(msgs) do
        local p = math.max(0, math.floor(r.MIDI_GetPPQPosFromProjTime(take, m.t) + 0.5))
        for _, ch in ipairs(UI.ArtChans()) do
            if m.note then
                local pe = math.max(p + 1, math.floor(r.MIDI_GetPPQPosFromProjTime(take, m.t_end) + 0.5))
                r.MIDI_InsertNote(take, false, false, p, pe, ch, m.note, 100, false)
            else
                r.MIDI_InsertCC(take, false, false, p, 0xB0, ch, m.cc, m.val)
            end
        end
    end
end
-- Queue articulation messages for the preview (seconds, absolute)
function UI.ArtQueue(msgs, now)
    for _, m in ipairs(msgs) do
        local t = math.max(now, m.t)
        for _, ch in ipairs(UI.ArtChans()) do
            if m.note then
                Preview.events[#Preview.events + 1] = { t = t, status = 0x90 + ch, pitch = m.note, vel = 100 }
                Preview.events[#Preview.events + 1] = { t = math.max(t + 0.01, m.t_end), status = 0x80 + ch, pitch = m.note, vel = 0 }
            else
                Preview.events[#Preview.events + 1] = { t = t, status = 0xB0 + ch, pitch = m.cc, vel = m.val }
            end
        end
        Preview.art_dirty = true
    end
end
-- Stop in the middle of a latched stroke: put the VST back on its normal sound
function UI.ArtReset()
    if not Preview.art_dirty then return end
    Preview.art_dirty = false
    local sent = {}
    for _, k in ipairs(UI.art_kinds) do
        local a = UI.art[k.id]
        local msg
        if a.mode == "key" and not a.hold then msg = { 0x90, a.back, 100 }
        elseif a.mode == "cc" then msg = { 0xB0, a.cc, a.cc_off } end
        if msg and not sent[table.concat(msg, ",")] then
            sent[table.concat(msg, ",")] = true
            for _, ch in ipairs(UI.ArtChans()) do
                r.StuffMIDIMessage(0, msg[1] + ch, msg[2], msg[3])
                if msg[1] == 0x90 then r.StuffMIDIMessage(0, 0x80 + ch, msg[2], 0) end
            end
        end
    end
end
-- Saved articulation presets (one per guitar VST)
function UI.ArtLoadPresets()
    UI.art_presets = {}
    local f = io.open(UI.art_file, "r")
    if not f then return end
    for line in f:lines() do
        local name, code = line:match("^([^\t#][^\t]*)\t(.+)$")
        local a = code and UI.ArtDecode(code)
        if a then UI.art_presets[#UI.art_presets + 1] = { name = name, art = a } end
    end
    f:close()
end
function UI.ArtWritePresets()
    local f = io.open(UI.art_file, "w")
    if not f then UI.SetStatus("Could not write " .. UI.art_file) return false end
    f:write("# TK GTR2MIDI - articulation presets, one per guitar VST. Written by the script (Articulations window).\n")
    for _, p in ipairs(UI.art_presets) do f:write(p.name, "\t", UI.ArtEncode(p.art), "\n") end
    f:close()
    return true
end
UI.ArtLoadPresets()
UI.art_preset_name = r.GetExtState("TK_GTR2MIDI", "chuck_art_name")
if UI.art_preset_name == "" then UI.art_preset_name = nil end
UI.art_tab = "x"
-- Learn: the next key (or CC) from a MIDI keyboard. target = { id, field }
function UI.ArtLearnStart(id, field)
    if not r.MIDI_GetRecentInputEvent then UI.SetStatus("Learn needs a newer version of REAPER") return end
    UI.art_learn = { id = id, field = field }
    UI.art_learn_seq = r.MIDI_GetRecentInputEvent(0) or 0
end
function UI.ArtLearning(id, field)
    return UI.art_learn ~= nil and UI.art_learn.id == id and UI.art_learn.field == field
end
function UI.ArtLearnPoll()
    if not UI.art_learn or not r.MIDI_GetRecentInputEvent then return end
    -- Learn reads all of REAPER's MIDI input (also the virtual keyboard, which the preview plays
    -- through): skip whatever arrives while the preview is sounding, so its own notes are never learned
    if next(Preview.sounding) or #Preview.events > 0 then
        UI.art_learn_seq = r.MIDI_GetRecentInputEvent(0) or UI.art_learn_seq
        return
    end
    local L = UI.art_learn
    local i = 0
    while i < 64 do
        local seq, buf = r.MIDI_GetRecentInputEvent(i)
        if not seq or seq == 0 or seq <= UI.art_learn_seq then break end
        local st, d1, d2 = (buf or ""):byte(1, 3)
        if st and d1 then
            local kind = st & 0xF0
            if (L.field ~= "cc" and kind == 0x90 and (d2 or 0) > 0) or (L.field == "cc" and kind == 0xB0) then
                UI.art[L.id][L.field] = d1
                UI.art_learn = nil
                UI.art_preset_name = nil
                r.SetExtState("TK_GTR2MIDI", "chuck_art_name", "", true)
                UI.ArtSave()
                return
            end
        end
        i = i + 1
    end
end
-- One line for Settings: which strokes use the VST
function UI.ArtSummary()
    local parts = {}
    for _, k in ipairs(UI.art_kinds) do
        local m = UI.art[k.id].mode
        if m ~= "short" then parts[#parts + 1] = k.cell .. " " .. ({ key = "keyswitch", cc = "CC", vel = "velocity" })[m] end
    end
    local what = (#parts == 0) and "Plain strokes, no articulations" or table.concat(parts, ", ")
    return UI.art_preset_name and (UI.art_preset_name .. ": " .. what) or what
end

-- Mini picture of a pattern's first bar: small arrows, x for a chuck, M and H, dots for let ring
function UI.RhMini(x, cy, p, cw, col)
    local C = UI.C
    local n = math.max(1, #p.cells // p.bars)
    local sz = math.floor(cw * 0.95)
    if p.pick then -- five rows of dots, like the editor
        local small = cw <= UI.s(8)
        local rr = math.max(1, math.min(UI.s(1.6), cw * 0.3))
        for k, id in ipairs(UI.pk_rows) do
            local yy = cy + (k - 3) * UI.s(small and 2.6 or 3) - (small and UI.s(1) or 0)
            for c = 1, n do
                local ch = p.pick[id]:sub(c, c)
                if ch ~= "." then UI.circle(x + (c - 0.5) * cw, yy, rr, ch == "X" and UI.accent or col) end
            end
        end
        return n * cw
    end
    for c = 1, n do
        local ch = p.cells:sub(c, c)
        local cx = x + (c - 1) * cw
        if ch == "D" or ch == "U" then UI.icon(ch == "D" and "down" or "up", cx, cy - sz / 2, sz, p.acc:sub(c, c) == "1" and UI.accent or col)
        elseif ch == "X" then UI.icon("close", cx + 1, cy - sz / 2 + 1, sz - 2, C.mute)
        elseif ch == "M" or ch == "H" then UI.centered("cap", cx, cy - sz / 2, sz, sz, (p.acc:sub(c, c) == "1" and UI.accent) or (ch == "M" and col or C.green), ch)
        else UI.circle(cx + sz / 2, cy, math.max(1, UI.s(1)), C.faint) end
    end
    return n * cw
end
-- The list of patterns, for the RHYTHM button and the slot menu. target: "prog", "chord" or a slot.
function UI.RhMenuItems(tag, current, pick, same_as)
    local s, C = UI.s, UI.C
    local main_dl = UI.dl
    UI.dl = ImGui.GetWindowDrawList(ctx)
    local function row(p, i)
        local on = current and current.name == p.name
        local picked = ImGui.Selectable(ctx, p.name .. "##rh_" .. tag .. i, on, 0, s(250), 0)
        local x1, y1 = ImGui.GetItemRectMin(ctx)
        local x2, y2 = ImGui.GetItemRectMax(ctx)
        if x1 and x2 then
            local n = math.max(1, #p.cells // p.bars)
            local cw = (n > 8) and s(6) or s(10)
            UI.RhMini(x2 - n * cw - s(4), (y1 + y2) / 2, p, cw, C.dim)
        end
        if p.tip then UI.tip(p.tip) end
        if picked then pick(p) end
    end
    -- Strum or Picking: opens on the kind of the current pattern
    UI.rh_tab = UI.rh_tab or {}
    if ImGui.IsWindowAppearing(ctx) then UI.rh_tab[tag] = nil end
    local tab = UI.rh_tab[tag] or ((current or UI.prog_rh).pick and 2 or 1)
    local tx, ty = ImGui.GetCursorScreenPos(ctx)
    local half = s(124)
    local tp = UI.seg("##rh_tab_" .. tag, tx, ty, s(24), { { label = "Strum", w = half, tip = "The whole chord, down and up" },
        { label = "Picking", w = half, tip = "String by string: broken chords, fingerstyle, Travis" } }, tab, "body")
    if tp then tab = tp; UI.rh_tab[tag] = tp end
    ImGui.SetCursorScreenPos(ctx, tx, ty + s(28))
    ImGui.Dummy(ctx, s(250), 1)
    if same_as then
        if ImGui.Selectable(ctx, "Same as the progression (" .. UI.prog_rh.name .. ")##rh_" .. tag .. "0", current == nil, 0, s(250), 0) then pick(nil) end
    end
    local group
    for i, p in ipairs(UI.rh_builtin) do
        if (p.pick and 2 or 1) == tab then
            if p.group ~= group then
                if group or same_as then ImGui.Separator(ctx) end
                group = p.group
                ImGui.TextDisabled(ctx, group)
            end
            row(p, i)
        end
    end
    local head = false
    for i, p in ipairs(UI.rh_mine) do
        if (p.pick and 2 or 1) == tab then
            if not head then ImGui.Separator(ctx); ImGui.TextDisabled(ctx, "My patterns"); head = true end
            row(p, 100 + i)
        end
    end
    UI.dl = main_dl
end
-- The face of a RHYTHM button: name + mini pattern
function UI.RhFace(p, x, y, w, h, hov)
    local s, C = UI.s, UI.C
    local n = math.max(1, #p.cells // p.bars)
    local cw = (n > 8) and s(5) or s(9)
    local mw = p.once and 0 or n * cw
    local nw = UI.tw("bodyB", p.name)
    -- a narrow button: a smaller pattern picture, or none, so the name stays readable
    if mw > 0 and w - s(40) - mw < math.min(nw, s(70)) then cw = s(4); mw = n * cw end
    if mw > 0 and w - s(40) - mw < math.min(nw, s(70)) then mw = 0 end
    local room = w - s(34) - mw - s(6)
    local name = p.name
    if UI.tw("bodyB", name) > room then
        while #name > 1 and UI.tw("bodyB", name .. "...") > room do name = name:sub(1, -2) end
        name = name .. "..."
    end
    UI.text("bodyB", x + s(9), y + (h - UI.lh("bodyB")) / 2, hov and C.white or C.text, name)
    if mw > 0 then UI.RhMini(x + w - s(26) - mw, y + h / 2, p, cw, C.dim) end
end

function UI.SaveKey()
    r.SetExtState("TK_GTR2MIDI", "prog_key", UI.prog.key_root .. "|" .. UI.prog.key_mode, true)
end
function UI.KeyName(root, mode_id)
    if root == nil then root = UI.prog.key_root end
    return UI.PcName(root, root, mode_id) .. " " .. UI.Mode(mode_id).full
end
-- Note names in a key. A key whose major scale is F, Bb, Eb, Ab or Db is written with flats
-- (Eb major, C minor, G Dorian), the others with sharps. A note outside the key follows its
-- degree: bVII in C major is Bb, #IV is F#. Without a key (Chord / Sequence with No key): sharps.
-- Six sharps or six flats is a tie: a black-key tonic then keeps its flat name (Eb minor, not
-- D# minor), except F# major and B Lydian
UI.flat_names = { "C", "Db", "D", "Eb", "E", "F", "Gb", "G", "Ab", "A", "Bb", "B" }
UI.pc_names = {}
function UI.KeyFlats(root, mode_id)
    local parent = (root - UI.Mode(mode_id).parent) % 12
    if parent == 6 then return root % 12 ~= 6 and root % 12 ~= 11 end
    return parent == 5 or parent == 10 or parent == 3 or parent == 8 or parent == 1
end
function UI.PcLetter(pc, root, mode_id)
    if root == nil then
        if not UI.KeyOn() then return note_names_sharp[pc % 12 + 1] end
        root, mode_id = UI.prog.key_root, UI.prog.key_mode
    end
    root = root % 12
    local m = UI.Mode(mode_id)
    local ck = root .. "|" .. m.id
    local names = UI.pc_names[ck]
    if not names then
        names = {}
        local flats, inkey = UI.KeyFlats(root, m.id), {}
        for _, st in ipairs(m.steps) do inkey[(root + st) % 12] = true end
        for p = 0, 11 do
            local fl = flats
            if not inkey[p] then
                local dg = UI.deg_chromatic[(p - root) % 12]
                if dg:sub(1, 1) == "b" then fl = true elseif dg:sub(1, 1) == "#" then fl = false end
            end
            names[p] = (fl and UI.flat_names or note_names_sharp)[p + 1]
        end
        UI.pc_names[ck] = names
    end
    return names[pc % 12]
end
-- A chord note spelled from its root: the 3rd of E is G#, the 3rd of Ab is C (nil when that
-- would need a double sharp or flat, or give Fb, Cb, E# or B#)
UI.iv_degree = { [0] = 1, 2, 2, 3, 3, 4, 5, 5, 5, 6, 7, 7 }
function UI.SpellFrom(root_name, iv)
    local letters, nat = "CDEFGAB", { 0, 2, 4, 5, 7, 9, 11 }
    local li = letters:find(root_name:sub(1, 1), 1, true)
    if not li then return nil end
    local rpc = nat[li] + ((root_name:sub(2, 2) == "#") and 1 or ((root_name:sub(2, 2) == "b") and -1 or 0))
    local tl = (li - 1 + UI.iv_degree[iv % 12] - 1) % 7 + 1
    local d = ((rpc + iv) - nat[tl]) % 12
    local nm
    if d == 0 then nm = letters:sub(tl, tl) elseif d == 1 then nm = letters:sub(tl, tl) .. "#"
    elseif d == 11 then nm = letters:sub(tl, tl) .. "b" end
    if nm == "Fb" or nm == "Cb" or nm == "E#" or nm == "B#" then return nil end -- reads as a typo
    return nm
end
-- Name of a chord note: the key's spelling when it is in the key, else spelled from the root
function UI.ChordNoteName(pc, root)
    pc = pc % 12
    if root and UI.KeyOn() and not UI.ScaleSet()[pc] then
        return UI.Show(UI.SpellFrom(UI.PcLetter(root), (pc - root) % 12) or UI.PcLetter(pc))
    end
    return UI.PcName(pc)
end
-- Note names as the player wants them shown: C D E (inside the script always letters) or Do Re Mi
UI.solfege = (r.GetExtState("TK_GTR2MIDI", "note_names") == "solfege")
UI.sol_names = { C = "Do", D = "Re", E = "Mi", F = "Fa", G = "Sol", A = "La", B = "Si" }
function UI.Show(name)
    if not UI.solfege or not name then return name end
    return (name:gsub("^([A-G])", UI.sol_names))
end
function UI.PcName(pc, root, mode_id)
    return UI.Show(UI.PcLetter(pc, root, mode_id))
end
function UI.TypeIdx(short)
    for i, fo in ipairs(ChordEngine.Formulas) do if fo.short == short then return i end end
end
function UI.GripArr(grip)
    local t = {}
    for f in (grip or ""):gmatch("%S+") do t[#t + 1] = f end
    return t
end

-- Roman numeral of a chord in the key, counted against the major scale on the same tonic, as
-- modal music is written (Mixolydian I ... bVII, Dorian i ... bVII, minor i ... bVI bVII).
-- A root in the scale is named after its own degree (Lydian #IV, Locrian bV); others get the
-- usual b / # name. Lower case when the chord has a minor third and no major one.
UI.roman = { "I", "II", "III", "IV", "V", "VI", "VII" }
UI.major_steps = { 0, 2, 4, 5, 7, 9, 11 }
UI.deg_chromatic = { [0] = "I", "bII", "II", "bIII", "III", "IV", "#IV", "V", "bVI", "VI", "bVII", "VII" }
UI.roman_suffix = { Maj = "", m = "", ["5"] = "5", ["7"] = "7", M7 = "maj7", m7 = "7", sus4 = "sus4", sus2 = "sus2",
    add9 = "add9", dim = "\u{B0}", aug = "+", ["6"] = "6", m6 = "6", ["9"] = "9", m9 = "9", M9 = "maj9", ["11"] = "11", ["13"] = "13" }
function UI.RomanIv(iv, typ, mode_id)
    local fo = typ and ChordEngine.Formulas[typ]
    if not fo then return nil end
    iv = iv % 12
    local deg = UI.deg_chromatic[iv]
    for d, st in ipairs(UI.Mode(mode_id).steps) do
        if st == iv then
            local acc = st - UI.major_steps[d]
            deg = ((acc < 0) and "b" or (acc > 0) and "#" or "") .. UI.roman[d]
            break
        end
    end
    local maj3, min3 = false, false
    for _, i in ipairs(fo.intervals) do
        if i % 12 == 4 then maj3 = true elseif i % 12 == 3 then min3 = true end
    end
    if min3 and not maj3 then deg = deg:lower() end
    return deg .. (UI.roman_suffix[fo.short] or fo.short)
end
function UI.Roman(root, typ)
    if not root then return nil end
    return UI.RomanIv(root - UI.prog.key_root, typ)
end
-- The numeral of a chord read-out (ChordInfo / SlotInfo); a grip I named has a root but no
-- type: its degree, lower case when its notes hold a minor third and no major one
function UI.InfoRoman(info)
    if not info or not info.root then return nil end
    if info.type then return UI.Roman(info.root, info.type) end
    local iv = (info.root - UI.prog.key_root) % 12
    local deg = UI.deg_chromatic[iv]
    for d, st in ipairs(UI.Mode().steps) do
        if st == iv then
            local acc = st - UI.major_steps[d]
            deg = ((acc < 0) and "b" or (acc > 0) and "#" or "") .. UI.roman[d]
            break
        end
    end
    local has = {}
    for _, n in ipairs(info.notes or {}) do has[(n - info.root) % 12] = true end
    if has[3] and not has[4] then deg = deg:lower() end
    return deg
end

-- The chords of the key: a triad (or 7th chord) on every note of the scale, stacked in thirds
-- from the scale's own notes. Natural minor also offers the major V that minor songs borrow.
-- A 7th chord the engine has no formula for (m7b5, mMaj7) stays a triad.
function UI.KeyChords()
    local m = UI.Mode()
    local st = m.steps
    local list = {}
    local function push(iv, short, at)
        local typ = UI.TypeIdx(short)
        if typ then table.insert(list, at or (#list + 1), { root = (UI.prog.key_root + iv) % 12, type = typ }) end
    end
    for d = 1, 7 do
        local function up(k) return (st[(d - 1 + k) % 7 + 1] - st[d]) % 12 end
        local t3, t5, t7 = up(2), up(4), up(6)
        local tri = (t3 == 4 and t5 == 7 and "Maj") or (t3 == 3 and t5 == 7 and "m") or (t3 == 3 and t5 == 6 and "dim")
            or (t3 == 4 and t5 == 8 and "aug") or nil
        local short = tri
        if tri and UI.prog_sevenths then
            local sev = ({ Maj = { [11] = "M7", [10] = "7" }, m = { [10] = "m7" } })[tri]
            short = (sev and sev[t7]) or tri
        end
        if short then push(st[d], short) end
    end
    if m.borrow_v then push(7, UI.prog_sevenths and "7" or "Maj", 6) end
    return list
end

-- The key's notes as a set of pitch classes
function UI.ScaleSet()
    local P = UI.prog
    local k = P.key_root .. "|" .. P.key_mode
    if UI.scale_key ~= k then
        UI.scale_key, UI.scale_set = k, {}
        for _, st in ipairs(UI.Mode().steps) do UI.scale_set[(P.key_root + st) % 12] = true end
    end
    return UI.scale_set
end
-- Notes of a chord (root + type) outside the key, as names; empty when it fits
function UI.OutsideKey(root, typ)
    local fo = root and typ and ChordEngine.Formulas[typ]
    if not fo then return nil end
    local set, out, seen = UI.ScaleSet(), {}, {}
    for _, iv in ipairs(fo.intervals) do
        local pc = (root + iv) % 12
        if not set[pc] and not seen[pc] then seen[pc] = true; out[#out + 1] = UI.ChordNoteName(pc, root) end
    end
    return out
end

-- Voicings of a chord in the current tuning: the engine's, with my grips on top
function UI.Solve(root, typ)
    local tn = {}
    for k = 1, num_strings do tn[k] = base_notes[(num_strings + 1) - k] end
    return UI.MyMerge(ChordEngine.Solve(root, typ, tn, 4, gen_max_results, gen_complexity), root, typ)
end
-- How far the hand travels from grip a to grip b; a little extra for high positions
function UI.GripMove(a, b)
    local fa, fb = UI.GripArr(a), UI.GripArr(b)
    local cost, sum, cnt = 0, 0, 0
    for c = 1, num_strings do
        local x, y = tonumber(fa[c]), tonumber(fb[c])
        if x and y then cost = cost + math.abs(x - y) elseif x or y then cost = cost + 2 end
        if y and y > 0 then sum, cnt = sum + y, cnt + 1 end
    end
    return cost + 0.15 * (cnt > 0 and sum / cnt or 0)
end
-- The engine's best fit, or after another chord the voicing the hand reaches most easily
-- (an awkward grip still costs: the engine's own score counts along)
function UI.PickVoicing(list, prev_grip, smooth)
    if #list == 0 then return nil end
    if not smooth and list[1].default then return list[1] end -- my default wins, except for Smooth voicings
    if not prev_grip or prev_grip == "" then
        for _, v in ipairs(list) do if v.best then return v end end
        return list[1]
    end
    local best, bc
    for _, v in ipairs(list) do
        local c = UI.GripMove(prev_grip, v.grip) + 0.08 * (v.score or 0)
        if not bc or c < bc then best, bc = v, c end
    end
    return best
end
function UI.FillSlot(sl, root, typ, prev_grip, smooth)
    local v = typ and UI.PickVoicing(UI.Solve(root, typ), prev_grip, smooth)
    if not v then return false end
    sl.grip, sl.fingers, sl.gr, sl.gt = v.grip, v.fingers, root, typ
    return true
end
function UI.PrevGrip(i)
    for k = i - 1, 1, -1 do
        local g = UI.prog.slots[k] and UI.prog.slots[k].grip
        if g and g ~= "" then return g end
    end
end

-- A chord of the key clicked: it fills the selected slot when that one is empty (or with
-- Shift, replaces it), otherwise it goes in as a new slot after the selected one
function UI.AddKeyChord(root, typ, replace)
    local P = UI.prog
    local sl = P.sel and P.slots[P.sel]
    local i
    if sl and (replace or (sl.grip or "") == "") then
        i = P.sel
    else
        i = (sl and P.sel or #P.slots) + 1
        table.insert(P.slots, i, { grip = "", len = P.new_len })
    end
    if not UI.FillSlot(P.slots[i], root, typ, UI.PrevGrip(i)) then
        UI.SetStatus("No playable voicing for this chord in this tuning")
    end
    UI.SelectSlot(i)
end

-- Ready-made progressions: { semitones above the key, chord type, bars }
UI.prog_presets = {
    { name = "Pop",             desc = "I - V - vi - IV",          c = { { 0, "Maj" }, { 7, "Maj" }, { 9, "m" }, { 5, "Maj" } } },
    { name = "Fifties",         desc = "I - vi - IV - V",          c = { { 0, "Maj" }, { 9, "m" }, { 5, "Maj" }, { 7, "Maj" } } },
    { name = "Sad pop",         desc = "vi - IV - I - V",          c = { { 9, "m" }, { 5, "Maj" }, { 0, "Maj" }, { 7, "Maj" } } },
    { name = "Canon",           desc = "I V vi iii IV I IV V",
      c = { { 0, "Maj" }, { 7, "Maj" }, { 9, "m" }, { 4, "m" }, { 5, "Maj" }, { 0, "Maj" }, { 5, "Maj" }, { 7, "Maj" } } },
    { name = "Rock",            desc = "I - bVII - IV - I",        c = { { 0, "Maj" }, { 10, "Maj" }, { 5, "Maj" }, { 0, "Maj" } } },
    { name = "Jazz turnaround", desc = "ii7 - V7 - Imaj7",         c = { { 2, "m7" }, { 7, "7" }, { 0, "M7", 2 } } },
    { name = "Royal road",      desc = "IVmaj7 - V7 - iii7 - vi",  c = { { 5, "M7" }, { 7, "7" }, { 4, "m7" }, { 9, "m" } } },
    { name = "12-bar blues",    desc = "I7 x4, IV7 x2, I7 x2, V7 IV7 I7 V7",
      c = { { 0, "7" }, { 0, "7" }, { 0, "7" }, { 0, "7" }, { 5, "7" }, { 5, "7" }, { 0, "7" }, { 0, "7" },
            { 7, "7" }, { 5, "7" }, { 0, "7" }, { 7, "7" } } },
    { name = "Andalusian",      desc = "i - bVII - bVI - V",   mode = "minor", c = { { 0, "m" }, { 10, "Maj" }, { 8, "Maj" }, { 7, "Maj" } } },
    { name = "Minor pop",       desc = "i - bVI - bIII - bVII", mode = "minor", c = { { 0, "m" }, { 8, "Maj" }, { 3, "Maj" }, { 10, "Maj" } } },
    { name = "Harmonic minor",  desc = "i - iv - V7 - i",      mode = "harmonic", c = { { 0, "m" }, { 5, "m" }, { 7, "7" }, { 0, "m" } } },
    { name = "Dorian vamp",     desc = "i7 - IV  (x2)",         mode = "dorian", c = { { 0, "m7" }, { 5, "Maj" }, { 0, "m7" }, { 5, "Maj" } } },
    { name = "Phrygian",        desc = "i - bII - bvii - i",    mode = "phrygian", c = { { 0, "m" }, { 1, "Maj" }, { 10, "m" }, { 0, "m" } } },
    { name = "Lydian",          desc = "I - II  (x2)",          mode = "lydian", c = { { 0, "Maj" }, { 2, "Maj" }, { 0, "Maj" }, { 2, "Maj" } } },
    { name = "Mixolydian",      desc = "I - bVII - IV - I",     mode = "mixolydian", c = { { 0, "Maj" }, { 10, "Maj" }, { 5, "Maj" }, { 0, "Maj" } } },
}
-- Tonic for a preset: always the key's own tonic. The preset only sets the scale, so Pop in
-- C minor becomes Pop in C major, and Andalusian in G major becomes G minor
function UI.PresetKey(pr)
    return UI.prog.key_root
end
function UI.PresetNames(pr)
    local root, seen, out = UI.PresetKey(pr), {}, {}
    for _, c in ipairs(pr.c) do
        local typ = UI.TypeIdx(c[2])
        local nm = UI.PcName(root + c[1], root, pr.mode or "major") .. (typ and UI.TypeLabel(typ) or "")
        if not seen[nm] then seen[nm], out[#out + 1] = true, nm end
    end
    return table.concat(out, " ")
end
function UI.ApplyPreset(pr)
    local P = UI.prog
    if Preview.looping then Preview.Stop() end
    local root = UI.PresetKey(pr)
    P.key_root, P.key_mode = root, UI.Mode(pr.mode or "major").id
    UI.SaveKey()
    P.slots, P.name, P.enc = {}, nil, nil
    local prev, missing = nil, 0
    for i, c in ipairs(pr.c) do
        local sl = { grip = "", len = c[3] or 1 }
        P.slots[i] = sl
        if UI.FillSlot(sl, (root + c[1]) % 12, UI.TypeIdx(c[2]), prev) then prev = sl.grip else missing = missing + 1 end
    end
    UI.SelectSlot(1, true)
    if missing > 0 then UI.SetStatus(string.format("%d chord%s without a playable voicing", missing, missing == 1 and "" or "s"), UI.C.warn)
    else UI.SetStatus(pr.name .. " in " .. UI.KeyName(), UI.C.green) end
end

-- Same chords, less hand movement: every chord after the first gets the voicing closest to
-- the one before it. Chords the script cannot name stay as they are.
function UI.SmoothVoicings()
    local P = UI.prog
    local prev, changed = nil, 0
    for _, sl in ipairs(P.slots) do
        if (sl.grip or "") ~= "" then
            local info = UI.SlotInfo(sl)
            local root, typ = sl.gr or info.root, sl.gt or info.type
            if prev and root and typ then
                local old = sl.grip
                UI.FillSlot(sl, root, typ, prev, true)
                if sl.grip ~= old then changed = changed + 1 end
            end
            prev = sl.grip
        end
    end
    if P.sel and P.slots[P.sel] then UI.SelectSlot(P.sel, true) end
    if changed == 0 then UI.SetStatus("Already smooth: nothing changed", UI.C.dim)
    else UI.SetStatus(string.format("Smooth voicings: %d chord%s changed", changed, changed == 1 and "" or "s"), UI.C.green) end
end

-- New key. With "move the chords" on, every chord goes along: the engine picks voicings
-- again (smoothly); a grip of your own is shifted fret by fret.
function UI.SetKey(root)
    local P = UI.prog
    local d = (root - P.key_root) % 12
    local move = UI.prog_follow and d ~= 0 and #P.slots > 0
    P.key_root = root
    UI.SaveKey()
    if not move then return end
    if Preview.looping then Preview.Stop() end
    local prev, skipped = nil, 0
    local tries = (d > 6) and { d - 12, d } or { d, d - 12 }
    for _, sl in ipairs(P.slots) do
        if (sl.grip or "") ~= "" then
            if sl.gr and sl.gt then
                if not UI.FillSlot(sl, (sl.gr + d) % 12, sl.gt, prev) then skipped = skipped + 1 end
            else
                local fr, done = UI.GripArr(sl.grip), false
                for _, dd in ipairs(tries) do
                    local out, fits = {}, true
                    for c, f in ipairs(fr) do
                        local n = tonumber(f)
                        if n then
                            n = n + dd
                            if n < 0 or n > 24 then fits = false break end
                            out[c] = tostring(n)
                        else
                            out[c] = f
                        end
                    end
                    if fits then sl.grip, sl.fingers, done = table.concat(out, " "), nil, true break end
                end
                if not done then skipped = skipped + 1 end
            end
            prev = sl.grip
        end
    end
    if P.sel and P.slots[P.sel] then UI.SelectSlot(P.sel, true) end
    if skipped > 0 then UI.SetStatus(string.format("%d chord%s could not move to %s", skipped, skipped == 1 and "" or "s", UI.KeyName()), UI.C.warn)
    else UI.SetStatus("Moved to " .. UI.KeyName(), UI.C.green) end
end

------------------------------------------------------------------------
-- Undo / redo. Each mode keeps its own history: Chord = the grip (+ fingers, engine root and
-- type), Sequence = the steps, Progression = the slots with their key. A change is written down
-- at the end of the frame, once nothing is being typed or dragged, so a word typed in a field
-- is one step. Buttons only: a Ctrl+Z would also reach REAPER and undo its last action too.
------------------------------------------------------------------------
UI.hist = { chord = { list = {}, pos = 0 }, seq = { list = {}, pos = 0 }, prog = { list = {}, pos = 0 } }
UI.hist_max = 100
function UI.HistMode() return (UI.prog_mode and "prog") or (show_chord and "chord") or "seq" end
function UI.HistState(m)
    if m == "prog" then
        local P = UI.prog
        local st = { prog = UI.ProgEncode(P.slots), kr = P.key_root, km = P.key_mode, name = P.name, sel = P.sel, rh = UI.RhEncode(UI.prog_rh) }
        st.sig = table.concat({ st.prog, st.kr, st.km, st.name or "", st.rh }, "|")
        return st
    elseif m == "chord" then
        local st = { grip = input_chord or "", fingers = UI.FingerStr(chord_fingers[input_chord or ""]) or "" }
        if use_chord_generator then st.gr, st.gt = gen_root_note, gen_chord_type_idx end
        st.sig = table.concat({ st.grip, st.fingers, tostring(st.gr), tostring(st.gt) }, "|")
        return st
    end
    local st = { seq = input_sequence or "" }
    st.sig = st.seq
    return st
end
-- End of every frame: write the state down when it changed
function UI.HistTrack(mode)
    local m = mode or UI.HistMode()
    local H = UI.hist[m]
    local st = UI.HistState(m)
    if H.pos == 0 then H.list, H.pos = { st }, 1 return end
    if st.sig == H.list[H.pos].sig then return end
    if not mode and ImGui.IsAnyItemActive(ctx) then return end -- still typing / dragging: wait
    for i = #H.list, H.pos + 1, -1 do H.list[i] = nil end -- a new change drops what Redo had
    H.list[#H.list + 1] = st
    if #H.list > UI.hist_max then table.remove(H.list, 1) end
    H.pos = #H.list
end
function UI.HistCan(d)
    local H = UI.hist[UI.HistMode()]
    local np = H.pos + d
    return np >= 1 and np <= #H.list
end
function UI.HistApply(m, st)
    if Preview.looping then Preview.Stop() end
    if m == "prog" then
        local P = UI.prog
        P.slots, P.key_root, P.key_mode, P.name, P.enc = UI.ProgDecode(st.prog), st.kr, st.km, st.name, nil
        local rp = st.rh and UI.RhDecode(st.rh)
        if rp then UI.RhSetProg(rp) end
        UI.SaveKey()
        local sel = st.sel and math.min(st.sel, #P.slots) or nil
        if sel and sel >= 1 then UI.SelectSlot(sel, true) else P.sel = nil; P.last_seen = input_chord end
    elseif m == "chord" then
        input_chord, quick_chord_input = st.grip, ""
        local fa = UI.FingerArr(st.fingers)
        if fa and st.grip ~= "" then chord_fingers[st.grip] = fa end
        if use_chord_generator and st.gr and st.gt then
            gen_root_note, gen_chord_type_idx = st.gr, st.gt
            gen_voicings = UI.Solve(st.gr, st.gt)
            gen_selected_idx = 0
            for k, v in ipairs(gen_voicings) do if v.grip == st.grip then gen_selected_idx = k break end end
        end
    else
        input_sequence, UI.seq_sel = st.seq, nil
    end
end
function UI.HistGo(d)
    UI.HistTrack() -- a change not written down yet (a field still active) counts first
    local m = UI.HistMode()
    local H = UI.hist[m]
    local np = H.pos + d
    if np < 1 or np > #H.list then return end
    H.pos = np
    UI.HistApply(m, H.list[np])
    UI.SetStatus(d < 0 and "Undo" or "Redo", UI.C.dim)
end

-- The key button of Chord and Sequence mode, and its menu: off, a tonic, a mode
function UI.KeyButton(id, x, y, w, h)
    local C = UI.C
    local label = UI.key_hints and (UI.PcName(UI.prog.key_root, UI.prog.key_root) .. " " .. UI.Mode().name) or "No key"
    if UI.dropbtn(id, x, y, w, h, function(bx, by, bw, bh, hov)
        UI.text("small", bx + UI.s(8), by + (bh - UI.lh("small")) / 2, UI.key_hints and (hov and C.white or C.text2) or C.faint, label)
    end, "Key: shows which notes and chords belong to it (the same key as in Progression)") then
        ImGui.OpenPopup(ctx, id .. "_popup")
    end
end
function UI.KeyMenu(id, x, y)
    local s = UI.s
    ImGui.SetNextWindowPos(ctx, x, y)
    if not ImGui.BeginPopup(ctx, id .. "_popup") then return end
    if ImGui.Selectable(ctx, "No key##hkeyoff", not UI.key_hints) then
        UI.key_hints = false
        r.SetExtState("TK_GTR2MIDI", "key_hints", "false", true)
    end
    ImGui.Separator(ctx)
    for k = 0, 11 do
        if k % 6 ~= 0 then ImGui.SameLine(ctx) end
        if ImGui.Selectable(ctx, UI.PcName(k, k) .. " ##hkey" .. k, UI.key_hints and k == UI.prog.key_root, 0, s(26), 0) then
            UI.prog.key_root, UI.key_hints = k, true
            UI.SaveKey()
            r.SetExtState("TK_GTR2MIDI", "key_hints", "true", true)
        end
    end
    ImGui.Separator(ctx)
    for i, m in ipairs(UI.modes) do
        if i == 8 then ImGui.Separator(ctx) end
        if ImGui.Selectable(ctx, m.name .. "##hmode" .. i, UI.key_hints and m.id == UI.prog.key_mode, 0, s(90), 0) then
            UI.prog.key_mode, UI.key_hints = m.id, true
            UI.SaveKey()
            r.SetExtState("TK_GTR2MIDI", "key_hints", "true", true)
        end
        ImGui.SameLine(ctx, s(104))
        ImGui.TextDisabled(ctx, m.desc)
    end
    ImGui.EndPopup(ctx)
end

-- When the chord of a slot sounds: its own pattern, else the progression's (see UI.RhHits)
function UI.ProgHits(len_qn, qn_bar, sl, humanize)
    return UI.RhHits((sl and sl.rh) or UI.prog_rh, len_qn, qn_bar, humanize, nil, Preview.ChordNotes(sl and sl.grip))
end

-- Dashed outline (ImGui has none): short segments along each edge
function UI.dashed(x1, y1, x2, y2, c)
    local d, g = UI.s(4), UI.s(3)
    local function run(ax, ay, bx, by)
        local len = math.sqrt((bx - ax) ^ 2 + (by - ay) ^ 2)
        local t = 0
        while t < len do
            local t2 = math.min(len, t + d)
            UI.line(ax + (bx - ax) * t / len, ay + (by - ay) * t / len, ax + (bx - ax) * t2 / len, ay + (by - ay) * t2 / len, c, 1.5)
            t = t2 + g
        end
    end
    run(x1, y1, x2, y1); run(x2, y1, x2, y2); run(x2, y2, x1, y2); run(x1, y2, x1, y1)
end

-- A chord chart in a box: nut on top, lowest string left (flipped when left-handed)
function UI.ChordBox(x, y, w, h, sl)
    local s, C = UI.s, UI.C
    local info = UI.SlotInfo(sl)
    local frets = info.frets
    local n = num_strings
    local fing = UI.FingerArr(sl.fingers)
    local hi, lo = 0, 99
    for c = 1, n do
        local f = tonumber(frets[c])
        if f and f > 0 then hi = math.max(hi, f); lo = math.min(lo, f) end
    end
    local start = (hi <= 4) and 1 or lo
    local rows = math.max(4, hi - start + 1) -- a wide grip gets extra rows
    local gx0, gx1 = x + s(7), x + w - s(17) -- room on the right for the "5fr" label
    local gy0, gy1 = y + s(13), y + h - s(2)
    local rh = (gy1 - gy0) / rows
    local spc = (gx1 - gx0) / math.max(1, n - 1)
    local function sx(c) return gx0 + (is_left_handed and (n - c) or (c - 1)) * spc end
    for rw = 0, rows do
        local yy = gy0 + rw * rh
        if rw == 0 and start == 1 then UI.rect(gx0 - 1, yy - s(3), gx1 + 1, yy + 0.5, C.dia_nut, 1)
        else UI.line(gx0, yy, gx1, yy, C.dia_grid, 1) end
    end
    for c = 1, n do
        local th = 1.6 - 0.8 * (c - 1) / math.max(1, n - 1)
        UI.line(sx(c), gy0, sx(c), gy1, (c <= n / 2) and 0xA88A5CFF or 0x9FA2A7FF, th)
    end
    if start > 1 then UI.text("cap", gx1 + s(3), gy0 + rh / 2 - UI.lh("cap") / 2, C.text2, start .. "fr") end
    local R = math.min(spc * 0.46, rh * 0.36)
    -- barre: finger 1 on two or more strings at one fret
    local bf, b1, b2
    if fing then
        for c = 1, n do
            local f = tonumber(frets[c])
            if fing[c] == 1 and f and f > 0 then
                if not bf then bf, b1, b2 = f, c, c elseif f == bf then b2 = c end
            end
        end
    end
    local barre = bf and b2 ~= b1
    if barre then
        local yy = gy0 + (bf - start + 0.5) * rh
        local xa, xb = math.min(sx(b1), sx(b2)), math.max(sx(b1), sx(b2))
        UI.rect(xa - R, yy - R, xb + R, yy + R, finger_colors[1], R)
    end
    for c = 1, n do
        local fr = frets[c]
        local xx = sx(c)
        if not fr or fr == "X" or fr == "x" then
            local m = math.min(s(3), spc * 0.28)
            UI.line(xx - m, gy0 - s(10) - m, xx + m, gy0 - s(10) + m, C.mute, 1.5)
            UI.line(xx + m, gy0 - s(10) - m, xx - m, gy0 - s(10) + m, C.mute, 1.5)
        else
            local f = tonumber(fr) or 0
            local pc = (base_notes[n + 1 - c] or 40) + f
            local is_root = info.root and (pc % 12 == info.root)
            if f == 0 then
                UI.ring(xx, gy0 - s(10), math.min(s(3), spc * 0.3), is_root and C.dia_nut or C.icon, is_root and 1.6 or 1.2)
            else
                local yy = gy0 + (f - start + 0.5) * rh
                local col = (fing and finger_colors[fing[c]]) or C.dia_dot
                if is_root then
                    UI.rect(xx - R, yy - R, xx + R, yy + R, col, s(2))
                    UI.frame(xx - R, yy - R, xx + R, yy + R, C.white, s(2), 1.2)
                elseif not (barre and f == bf and fing and fing[c] == 1) then
                    UI.circle(xx, yy, R, col)
                end
            end
        end
    end
end

-- Delete (on a Mac also Backspace, its delete key) for the selected slot: only in this
-- window, and not while typing in a field or with a menu open
function UI.SlotDeleteKey()
    if not (UI.prog.sel and UI.prog.slots[UI.prog.sel]) then return false end
    if not ImGui.IsWindowFocused(ctx) or ImGui.IsAnyItemActive(ctx)
        or ImGui.IsPopupOpen(ctx, "", ImGui.PopupFlags_AnyPopupId | ImGui.PopupFlags_AnyPopupLevel) then return false end
    if ImGui.IsKeyPressed(ctx, ImGui.Key_Delete, false) then return true end
    return UI.is_mac and ImGui.IsKeyPressed(ctx, ImGui.Key_Backspace, false) or false
end
UI.is_mac = (r.GetOS() or ""):match("OSX") ~= nil or (r.GetOS() or ""):match("mac") ~= nil

function UI.ProgPanel(x, y, w)
    local s, C = UI.s, UI.C
    local P = UI.prog
    local cw = w - s(24)
    local gap = s(6)
    local per_row = 8
    local sw = math.floor((cw - (per_row - 1) * gap) / per_row)
    local sh = s(116) + s(16) -- chord + the strip with its strum pattern
    local chh = s(38) -- the row with the key's chords
    local rows = math.ceil((#P.slots + 1) / per_row)
    local h = s(10) + s(24) + s(8) + chh + s(8) + rows * sh + (rows - 1) * gap + s(8) + s(24) + s(10)
    UI.Card(x, y, x + w, y + h)
    -- clicks above the slots change the slot list: they run once everything is drawn
    local later = {}
    if UI.SlotDeleteKey() then UI.RemoveSlot(P.sel) end
    local cx = x + s(12)
    local row = y + s(10)
    local cy = row + s(12)
    local px = UI.cap(cx, cy - UI.lh("cap") / 2, "PROGRESSION") + s(10)
    -- saved progressions + Save + New
    local lw = s(150)
    local label = (#UI.progs == 0) and "Nothing saved yet" or (P.name or ("Saved (" .. #UI.progs .. ")"))
    if UI.dropbtn("##prog_list", px, row, lw, s(24), function(bx, by, bw, bh, hov)
        local t = label
        if UI.tw("body", t) > bw - s(30) then
            while #t > 1 and UI.tw("body", t .. "...") > bw - s(30) do t = t:sub(1, -2) end
            t = t .. "..."
        end
        UI.text("body", bx + s(9), by + (bh - UI.lh("body")) / 2, (#UI.progs == 0) and C.faint or (hov and C.white or C.text2), t)
    end, "Saved progressions: click one to load it") then
        UI.del_pending = nil
        ImGui.OpenPopup(ctx, "##prog_list_popup")
    end
    local list_x = px
    px = px + lw + s(4)
    local svw = UI.tw("body", "Save") + s(20)
    if UI.pill("##prog_save", px, row, svw, s(24), "Save", #P.slots > 0 and nil or "dim", "body", "Save this progression under a name")
        and #P.slots > 0 then
        UI.save_name = P.name or ("Progression " .. (#UI.progs + 1))
        UI.save_focus = true
        ImGui.OpenPopup(ctx, "##prog_save_popup")
    end
    px = px + svw + s(4)
    local nww = UI.tw("body", "New") + s(20)
    if UI.pill("##prog_new", px, row, nww, s(24), "New", #P.slots > 0 and nil or "dim", "body", "Start an empty progression") then
        later[#later + 1] = function()
            if Preview.looping then Preview.Stop() end
            P.slots, P.sel, P.name, P.enc = {}, nil, nil, nil
            P.last_seen = input_chord
        end
    end
    -- right side: key, major / minor, presets
    local rx = x + w - s(12)
    local prw = UI.tw("body", "Presets") + s(34)
    rx = rx - prw
    if UI.dropbtn("##presets", rx, row, prw, s(24), function(bx, by, bw, bh, hov)
        UI.text("body", bx + s(9), by + (bh - UI.lh("body")) / 2, hov and C.white or C.text2, "Presets")
    end, "Ready-made progressions in this key") then
        ImGui.OpenPopup(ctx, "##preset_popup")
    end
    local preset_r = rx + prw
    local mw = s(100)
    rx = rx - s(6) - mw
    if UI.dropbtn("##kmode", rx, row, mw, s(24), function(bx, by, bw, bh, hov)
        UI.text("body", bx + s(9), by + (bh - UI.lh("body")) / 2, hov and C.white or C.text2, UI.Mode().name)
    end, "Scale of the key: major, minor or one of the other modes") then
        ImGui.OpenPopup(ctx, "##mode_popup")
    end
    local mode_x = rx
    local kw = s(52)
    rx = rx - s(6) - kw
    if UI.dropbtn("##key", rx, row, kw, s(24), function(bx, by, bw, bh, hov)
        UI.text("bodyB", bx + s(9), by + (bh - UI.lh("bodyB")) / 2, hov and C.white or C.text, UI.PcName(P.key_root, P.key_root))
    end, "Key: names the chords as I, ii, V ... and sets the chords offered below") then
        ImGui.OpenPopup(ctx, "##key_popup")
    end
    local key_x = rx
    UI.cap(rx - s(8) - UI.capw("KEY"), cy - UI.lh("cap") / 2, "KEY")

    -- the key's chords
    local r2 = row + s(24) + s(8)
    local chw = s(52)
    local used = {}
    for _, sl in ipairs(P.slots) do
        if (sl.grip or "") ~= "" then
            local inf = UI.SlotInfo(sl)
            if inf.root and inf.type then used[inf.root * 100 + inf.type] = true end
        end
    end
    local cur = P.sel and P.slots[P.sel]
    local cur_inf = cur and (cur.grip or "") ~= "" and UI.SlotInfo(cur) or nil
    local mods = ImGui.GetKeyMods(ctx) or 0
    local shift = (mods & ImGui.Mod_Shift) ~= 0
    local alt = (mods & ImGui.Mod_Alt) ~= 0
    local kcs = UI.KeyChords()
    for i, kc in ipairs(kcs) do
        local bx = cx + (i - 1) * (chw + s(4))
        local clicked, hov = UI.hit("##deg" .. i, bx, r2, chw, chh)
        local on = cur_inf and cur_inf.root == kc.root and cur_inf.type == kc.type
        UI.rect(bx, r2, bx + chw, r2 + chh, on and UI.accent_soft or C.pill, s(6))
        UI.frame(bx + 0.5, r2 + 0.5, bx + chw - 0.5, r2 + chh - 0.5, on and UI.accent or (hov and C.pill_hov or C.pill_bd), s(6))
        local nm = UI.PcName(kc.root) .. UI.TypeLabel(kc.type)
        UI.centered("small", bx, r2 + s(2), chw, s(15), hov and C.text2 or C.dim, UI.Roman(kc.root, kc.type) or "")
        UI.centered("bodyB", bx, r2 + s(16), chw, s(17), on and UI.accent or (hov and C.white or C.text), nm)
        if used[kc.root * 100 + kc.type] then UI.circle(bx + chw / 2, r2 + chh - s(4), s(2), UI.accent) end
        UI.tip(nm .. " in " .. UI.KeyName() .. "\nClick: new slot after the selected one (or fill an empty one)\nShift+click: replace the selected slot")
        if clicked then
            local root, typ = kc.root, kc.type
            later[#later + 1] = function() UI.AddKeyChord(root, typ, shift) end
        end
    end
    local s7x = cx + #kcs * (chw + s(4)) + s(4)
    if UI.pill("##key7ths", s7x, r2 + (chh - s(24)) / 2, s(40), s(24), "7ths", UI.prog_sevenths and "on" or nil, "body",
        "Offer the key's chords as seventh chords") then
        UI.prog_sevenths = not UI.prog_sevenths
        r.SetExtState("TK_GTR2MIDI", "prog_sevenths", tostring(UI.prog_sevenths), true)
    end
    local smw = UI.tw("body", "Smooth voicings") + s(24)
    local smx, smy = x + w - s(12) - smw, r2 + (chh - s(30)) / 2
    local can_smooth = #P.slots > 1
    local smc, smh = UI.hit("##smooth", smx, smy, smw, s(30))
    UI.rect(smx, smy, smx + smw, smy + s(30), C.green_bg, s(6))
    UI.frame(smx + 0.5, smy + 0.5, smx + smw - 0.5, smy + s(30) - 0.5, (smh and can_smooth) and C.green or C.green_bd, s(6))
    UI.centered("body", smx, smy, smw, s(30), can_smooth and ((smh and C.white) or C.green) or C.faint, "Smooth voicings")
    UI.tip("Same chords, less hand movement: each chord gets the voicing closest to the one before it (the first stays)")
    if smc and can_smooth then later[#later + 1] = UI.SmoothVoicings end

    -- slots
    local top = r2 + chh + s(8)
    local count = #P.slots + 1 -- the last one is the "+" slot
    local playing, frac = Preview.CurrentStep()
    if not Preview.tl or not Preview.tl.prog then playing = nil end
    local move_from, move_to
    for i = 1, count do
        local col = (i - 1) % per_row
        local rw = (i - 1) // per_row
        local x1 = cx + col * (sw + gap)
        local y1 = top + rw * (sh + gap)
        if i == count then
            local clicked, hov = UI.hit("##slot_add", x1, y1, sw, sh)
            UI.dashed(x1 + 1, y1 + 1, x1 + sw - 1, y1 + sh - 1, hov and C.pill_hov or C.dashed)
            UI.icon("plus", x1 + (sw - s(18)) / 2, y1 + sh / 2 - s(16), s(18), hov and C.white or C.faint)
            UI.centered("small", x1, y1 + sh / 2 + s(4), sw, s(16), hov and C.white or C.faint, "Add chord")
            UI.tip("Add an empty slot and pick its chord below (or click one of the key's chords)")
            if clicked then
                P.slots[#P.slots + 1] = { grip = "", len = P.new_len }
                UI.SelectSlot(#P.slots, true)
            end
        else
            local sl = P.slots[i]
            local clicked, hov = UI.hit("##slot" .. i, x1, y1, sw, sh, ImGui.ButtonFlags_MouseButtonLeft | ImGui.ButtonFlags_MouseButtonRight)
            if ImGui.BeginDragDropSource(ctx) then
                ImGui.SetDragDropPayload(ctx, "GTR2MIDI_SLOT", tostring(i))
                local inf = UI.SlotInfo(sl)
                ImGui.Text(ctx, "Slot " .. i .. "  " .. (inf.name_root or "") .. (inf.name_rest or ""))
                ImGui.EndDragDropSource(ctx)
            end
            if ImGui.BeginDragDropTarget(ctx) then
                local ok, payload = ImGui.AcceptDragDropPayload(ctx, "GTR2MIDI_SLOT")
                if ok then move_from, move_to = tonumber(payload), i end
                ImGui.EndDragDropTarget(ctx)
            end
            if hov and not alt and ImGui.IsMouseDoubleClicked(ctx, 0) and (sl.grip or "") ~= "" then
                local idx = i
                later[#later + 1] = function() UI.InsertProgression(idx) end
            end
            if ImGui.IsItemClicked(ctx, 1) then
                UI.menu_slot = i
                ImGui.OpenPopup(ctx, "##slot_menu")
            elseif clicked and alt then
                local idx = i
                later[#later + 1] = function() UI.RemoveSlot(idx) end
            elseif clicked then
                UI.SelectSlot(i)
            end
            local sel = (i == P.sel)
            local empty = (sl.grip or "") == ""
            local bg = sel and UI.accent_soft or (empty and C.field or C.pill)
            local bd = (sel or i == playing) and UI.accent or (hov and C.pill_hov or (empty and C.line or C.pill_bd))
            UI.rect(x1, y1, x1 + sw, y1 + sh, bg, s(7))
            local hh = s(22)
            local info = UI.SlotInfo(sl)
            local ink = C.text
            if i == playing then
                ImGui.DrawList_AddRectFilled(UI.dl, x1, y1, x1 + sw, y1 + hh, UI.a(UI.accent), s(7), ImGui.DrawFlags_RoundCornersTop)
                ink = C.on_accent
            end
            UI.frame(x1 + 0.5, y1 + 0.5, x1 + sw - 0.5, y1 + sh - 0.5, bd, s(7))
            UI.text("monoS", x1 + s(6), y1 + hh / 2 - UI.lh("monoS") / 2, i == playing and C.on_accent or C.faint, tostring(i))
            if empty then
                UI.centered("small", x1, y1 + sh / 2 - s(10), sw, s(16), sel and UI.accent or C.faint, sel and "Pick a chord" or "Rest")
            else
                local nr, rest = info.name_root or "?", info.name_rest or ""
                local tw1, tw2 = UI.tw("bodyB", nr), UI.tw("small", rest)
                local nx = x1 + (sw - tw1 - tw2) / 2
                local base = y1 + hh / 2 + UI.lh("bodyB") / 2
                UI.text("bodyB", nx, UI.top_for_baseline("bodyB", base), ink, nr)
                UI.text("small", nx + tw1, UI.top_for_baseline("small", base), i == playing and C.on_accent or UI.accent, rest)
                UI.ChordBox(x1 + s(2), y1 + hh + s(4), sw - s(4), s(66), sl)
                local num = UI.InfoRoman(info)
                if num then
                    local outside = UI.OutsideKey(info.root, info.type)
                    local ncol = (outside and #outside > 0) and C.warn or (sel and UI.accent or C.dim)
                    UI.text("small", x1 + s(7), y1 + s(105) - UI.lh("small") / 2, ncol, num)
                end
            end
            UI.text("monoS", x1 + sw - s(7) - UI.tw("monoS", UI.ProgLenLabel(sl.len or 1)), y1 + s(105) - UI.lh("monoS") / 2,
                C.faint, UI.ProgLenLabel(sl.len or 1))
            -- strum pattern strip: the accent colour when the slot has its own pattern
            local rp = sl.rh or UI.prog_rh
            if not empty then
                UI.line(x1 + s(6), y1 + s(116), x1 + sw - s(6), y1 + s(116), C.line2, 1)
                local nb = math.max(1, #rp.cells // rp.bars)
                local mcw = math.max(2, math.min(s(8), math.floor((sw - s(12)) / nb)))
                UI.RhMini(x1 + (sw - nb * mcw) / 2, y1 + s(124), rp, mcw, sl.rh and UI.accent or C.faint)
            end
            if i == playing then
                local bx1, bx2, by = x1 + s(6), x1 + sw - s(6), y1 + sh - s(3)
                UI.line(bx1, by, bx2, by, C.pill_bd, s(2))
                UI.line(bx1, by, bx1 + (bx2 - bx1) * math.min(1, frac or 0), by, UI.accent, s(2))
            end
            local o = (not empty) and UI.OutsideKey(info.root, info.type) or nil
            UI.tip(((o and #o > 0) and (table.concat(o, ", ") .. " not in " .. UI.KeyName() .. "\n") or "")
                .. "Rhythm: " .. (sl.rh or UI.prog_rh).name .. (sl.rh and "  (own pattern)" or "  (the progression's)") .. "\n"
                .. "Click: edit this chord  -  double-click: insert only this chord\nDrag: move  -  Alt+click: remove (or select it and press Delete)  -  right-click: more")
        end
    end
    if move_from and move_to and move_from ~= move_to and P.slots[move_from] then
        local selobj = P.sel and P.slots[P.sel]
        local sl = table.remove(P.slots, move_from)
        table.insert(P.slots, move_to, sl)
        if selobj then for k, v in ipairs(P.slots) do if v == selobj then P.sel = k break end end end
    end

    -- bottom row: length of the selected slot, and the totals
    local by = y + h - s(10) - s(24)
    local bcy = by + s(12)
    local lx = UI.cap(cx, bcy - UI.lh("cap") / 2, "LENGTH") + s(8)
    local cur_sl = P.sel and P.slots[P.sel]
    local cur_len = cur_sl and cur_sl.len or P.new_len
    local items, lsel = {}, nil
    for i, l in ipairs(UI.prog_lens) do
        local lb = (l < 1) and UI.ProgLenLabel(l) or string.format("%g", l)
        items[i] = { label = lb, w = s(32), tip = (cur_sl and ("Length of slot " .. P.sel) or "Length of new slots") .. ": " .. UI.ProgLenLabel(l) }
        if l == cur_len then lsel = i end
    end
    local pick, ltw = UI.seg("##plen", lx, by, s(24), items, lsel or 4, "monoS")
    if pick then
        P.new_len = UI.prog_lens[pick]
        if cur_sl then cur_sl.len = P.new_len end
    end
    UI.text("small", lx + ltw + s(8), bcy - UI.lh("small") / 2, C.faint, cur_sl and ("bars, slot " .. P.sel) or "bars, new slots")
    local sum, chords = UI.ProgSum()
    local ipl = "Insert progression"
    local ipw = UI.tw("bodyB", ipl) + s(34)
    local ipx = x + w - s(12) - ipw
    local can_ins = chords > 0
    if UI.pill("##insert_prog", ipx, by, ipw, s(24), "", can_ins and "fill" or "dim", nil,
        "Insert the whole progression at the edit cursor on the selected track\n(double-click a slot to insert only that chord)") and can_ins then
        later[#later + 1] = function() UI.InsertProgression() end
    end
    local ipc = can_ins and C.on_accent or C.faint
    UI.icon("insert", ipx + s(10), bcy - s(6), s(12), ipc)
    UI.text("bodyB", ipx + s(27), bcy - UI.lh("bodyB") / 2, ipc, ipl)
    UI.text("small", ipx - s(12) - UI.tw("small", sum), bcy - UI.lh("small") / 2, C.dim, sum)

    -- right-click menu of a slot
    if ImGui.BeginPopup(ctx, "##slot_menu") then
        local i = UI.menu_slot
        local sl = i and P.slots[i]
        if sl then
            if ImGui.MenuItem(ctx, "Insert this chord", nil, false, (sl.grip or "") ~= "") then
                local idx = i
                later[#later + 1] = function() UI.InsertProgression(idx) end
            end
            ImGui.Separator(ctx)
            local sinf = UI.SlotInfo(sl)
            if ImGui.MenuItem(ctx, (sinf.mine and sinf.mine.name) and "Rename this chord..." or "Name this chord...", nil, false, (sl.grip or "") ~= "") then
                local g = sl.grip
                later[#later + 1] = function() UI.NameOpen(g) end
            end
            local can_save = (sl.grip or "") ~= "" and sinf.root and sinf.type and not sl.gr
            if ImGui.MenuItem(ctx, "Save as my grip", nil, false, can_save and true or false) then
                local g, rt, tp, fg = sl.grip, sinf.root, sinf.type, sl.fingers
                later[#later + 1] = function() UI.MyAddOwn(g, rt, tp, fg) end
            end
            ImGui.Separator(ctx)
            if ImGui.MenuItem(ctx, "Duplicate") then
                table.insert(P.slots, i + 1, { grip = sl.grip, fingers = sl.fingers, len = sl.len, gr = sl.gr, gt = sl.gt,
                                               rh = sl.rh and UI.RhCopy(sl.rh) or nil })
                UI.SelectSlot(i + 1, true)
            end
            if ImGui.MenuItem(ctx, "Insert empty slot before") then
                table.insert(P.slots, i, { grip = "", len = sl.len })
                UI.SelectSlot(i, true)
            end
            if ImGui.BeginMenu(ctx, "Rhythm") then
                UI.RhMenuItems("slot", sl.rh, function(p) sl.rh = p and UI.RhCopy(p) or nil end, true)
                ImGui.EndMenu(ctx)
            end
            if ImGui.BeginMenu(ctx, "Length") then
                for _, l in ipairs(UI.prog_lens) do
                    if ImGui.MenuItem(ctx, UI.ProgLenLabel(l), nil, sl.len == l) then sl.len = l; P.new_len = l end
                end
                ImGui.EndMenu(ctx)
            end
            ImGui.Separator(ctx)
            if ImGui.MenuItem(ctx, "Clear chord") then
                sl.grip, sl.fingers, sl.gr, sl.gt = "", nil, nil, nil
                if P.sel == i then input_chord = ""; P.last_seen = "" end
            end
            if ImGui.MenuItem(ctx, "Remove slot", "Alt+click") then UI.RemoveSlot(i) end
        end
        ImGui.EndPopup(ctx)
    end
    -- key
    ImGui.SetNextWindowPos(ctx, key_x, row + s(26))
    if ImGui.BeginPopup(ctx, "##key_popup") then
        for k = 0, 11 do
            if k % 6 ~= 0 then ImGui.SameLine(ctx) end
            if ImGui.Selectable(ctx, UI.PcName(k, k) .. " ##key" .. k, k == P.key_root, 0, s(26), 0) then
                local kr = k
                later[#later + 1] = function() UI.SetKey(kr) end
            end
        end
        ImGui.Separator(ctx)
        local ch, v = ImGui.Checkbox(ctx, "Move the chords to the new key##keyfollow", UI.prog_follow)
        if ch then
            UI.prog_follow = v
            r.SetExtState("TK_GTR2MIDI", "prog_follow", tostring(v), true)
        end
        ImGui.EndPopup(ctx)
    end
    -- mode
    ImGui.SetNextWindowPos(ctx, mode_x, row + s(26))
    if ImGui.BeginPopup(ctx, "##mode_popup") then
        for i, m in ipairs(UI.modes) do
            if i == 8 then ImGui.Separator(ctx) end
            if ImGui.Selectable(ctx, m.name .. "##mode" .. i, m.id == P.key_mode, 0, s(90), 0) then
                local id = m.id
                later[#later + 1] = function() P.key_mode = id; UI.SaveKey() end
            end
            ImGui.SameLine(ctx, s(104))
            ImGui.TextDisabled(ctx, m.desc)
        end
        ImGui.EndPopup(ctx)
    end
    -- presets
    ImGui.SetNextWindowPos(ctx, math.max(x, preset_r - s(500)), row + s(26))
    if ImGui.BeginPopup(ctx, "##preset_popup") then
        ImGui.TextDisabled(ctx, "Replaces the slots and the scale  -  the tonic stays " .. UI.PcName(P.key_root, P.key_root)
            .. "  -  Undo (top left) brings them back")
        ImGui.Separator(ctx)
        for i, pr in ipairs(UI.prog_presets) do
            if ImGui.Selectable(ctx, pr.name .. "##preset" .. i, false, 0, s(120), 0) then
                later[#later + 1] = function() UI.ApplyPreset(pr) end
            end
            ImGui.SameLine(ctx, s(136))
            ImGui.Text(ctx, pr.desc)
            ImGui.SameLine(ctx, s(340))
            ImGui.TextDisabled(ctx, UI.PresetNames(pr))
        end
        ImGui.EndPopup(ctx)
    end
    -- saved progressions list
    ImGui.SetNextWindowPos(ctx, list_x, row + s(26))
    if ImGui.BeginPopup(ctx, "##prog_list_popup") then
        if #UI.progs == 0 then ImGui.TextDisabled(ctx, "Nothing saved yet - use Save") end
        local del
        for i, e in ipairs(UI.progs) do
            if ImGui.Selectable(ctx, e.name .. " ##progpick" .. i, e.name == P.name, 0, s(170), 0) then UI.RecallProg(i) end
            ImGui.SameLine(ctx, s(186))
            local nslots = 0
            for _ in e.data:gmatch("[^;]+") do nslots = nslots + 1 end
            local extra = e.key and ("  " .. UI.KeyName(e.key_root, e.key_mode)) or ""
            if e.tuning and e.tuning ~= selected_tuning then extra = extra .. "  " .. e.tuning end
            ImGui.TextDisabled(ctx, string.format("%d slots%s", nslots, extra))
            ImGui.SameLine(ctx, s(400))
            if UI.del_pending == i then
                if ImGui.SmallButton(ctx, "Delete?##progdel" .. i) then del = i end
            elseif ImGui.SmallButton(ctx, " x ##progdel" .. i) then
                UI.del_pending = i
            end
        end
        if del then UI.DeleteProg(del); UI.del_pending = nil end
        ImGui.EndPopup(ctx)
    end
    -- name for Save
    if ImGui.BeginPopup(ctx, "##prog_save_popup") then
        ImGui.Text(ctx, "Save progression as")
        if UI.save_focus then ImGui.SetKeyboardFocusHere(ctx); UI.save_focus = false end
        ImGui.SetNextItemWidth(ctx, s(220))
        local entered
        entered, UI.save_name = UI.NameInput("##prog_save_name", UI.save_name)
        local exists = UI.FindProg((UI.save_name or ""):match("^%s*(.-)%s*$")) ~= nil
        if exists then ImGui.TextColored(ctx, C.warn, "A progression with this name exists: it will be replaced") end
        if ImGui.Button(ctx, exists and "Replace##prog" or "Save##prog", s(100), 0) or entered then
            if UI.StoreProg(UI.save_name) then ImGui.CloseCurrentPopup(ctx) end
        end
        ImGui.SameLine(ctx)
        if ImGui.Button(ctx, "Cancel##prog", s(100), 0) then ImGui.CloseCurrentPopup(ctx) end
        ImGui.EndPopup(ctx)
    end
    for _, fn in ipairs(later) do fn() end
    return y + h
end

------------------------------------------------------------------------
-- RHYTHM panel (Progression mode): edits the selected slot's own pattern, else the progression's
------------------------------------------------------------------------
UI.rh_open = r.GetExtState("TK_GTR2MIDI", "rh_open") == "true"
-- What the panel edits: pattern, kind ("prog", "slot" or "chord"), slot index
function UI.RhTarget()
    if not UI.prog_mode then return UI.chord_rh, "chord" end
    local P = UI.prog
    local sl = P.sel and P.slots[P.sel]
    if sl and sl.rh then return sl.rh, "slot", P.sel end
    return UI.prog_rh, "prog"
end
function UI.RhStore(p, kind, idx)
    if kind == "slot" then
        if UI.prog.slots[idx] then UI.prog.slots[idx].rh = p and UI.RhCopy(p) or nil end
    elseif kind == "chord" then UI.RhSetChord(p)
    else UI.RhSetProg(p) end
end
-- A pattern changed by hand is no longer a built-in one
function UI.RhTouch(p)
    p.once, p.simple = false, false
    if not UI.RhFindMine(p.name) and not p.name:find(" (edited)", 1, true) then p.name = p.name .. " (edited)" end
end
-- Grid 1/8 <-> 1/16: a 1/8 cell becomes two 1/16 cells (the second rings); back keeps the even cells
function UI.RhSetGrid(p, g)
    if p.g == g then return end
    if p.pick then
        UI.PkEach(p, function(row) return (g == 16) and row:gsub(".", "%0.") or row:gsub("(.).", "%1") end)
        p.g = g
        UI.RhNorm(p)
        return
    end
    local c, a, st = {}, {}, {}
    if g == 16 then
        for i = 1, #p.cells do
            c[#c + 1], a[#a + 1], st[#st + 1] = p.cells:sub(i, i), p.acc:sub(i, i), p.str:sub(i, i)
            c[#c + 1], a[#a + 1], st[#st + 1] = ".", "0", "a"
        end
    else
        for i = 1, #p.cells, 2 do c[#c + 1], a[#a + 1], st[#st + 1] = p.cells:sub(i, i), p.acc:sub(i, i), p.str:sub(i, i) end
    end
    p.cells, p.acc, p.str, p.g = table.concat(c), table.concat(a), table.concat(st), g
end
-- 1 <-> 2 bars: the second bar starts as a copy of the first
function UI.RhSetBars(p, bars)
    if p.bars == bars then return end
    if p.pick then
        UI.PkEach(p, function(row) return (bars == 2) and row .. row or row:sub(1, #row // 2) end)
        p.bars = bars
        UI.RhNorm(p)
        return
    end
    if bars == 2 then
        p.cells, p.acc, p.str = p.cells .. p.cells, p.acc .. p.acc, p.str .. p.str
    else
        local n = #p.cells // 2
        p.cells, p.acc, p.str = p.cells:sub(1, n), p.acc:sub(1, n), p.str:sub(1, n)
    end
    p.bars = bars
end
-- A new pattern: a down stroke, or the bass, on every beat of the project's meter
function UI.RhNew(pick)
    local num, denom = GetCurrentTimeSig()
    local n = math.max(1, math.floor(num * 4 / denom * 2 + 0.5))
    local cells = {}
    for c = 0, n - 1 do cells[#cells + 1] = (c % 2 == 0) and "D" or "." end
    if pick then
        local none, bass = ("."):rep(n), table.concat(cells):gsub("D", "x")
        return UI.RhNorm({ name = "New pattern", g = 8, bars = 1, pick = { a = none, m = none, i = none, q = none, p = bass } })
    end
    return UI.RhNorm({ name = "New pattern", g = 8, bars = 1, cells = table.concat(cells) })
end
-- Hear a pattern on the selected slot's chord (or the first chord); loops when Loop is on
function UI.RhPlay(start_at)
    local p = UI.RhTarget()
    local grip
    if UI.prog_mode then
        local P = UI.prog
        local sl = P.sel and P.slots[P.sel]
        grip = sl and (sl.grip or "") ~= "" and sl.grip
        if not grip then for _, s2 in ipairs(P.slots) do if (s2.grip or "") ~= "" then grip = s2.grip break end end end
    else
        grip = input_chord
    end
    if not grip or grip == "" then UI.SetStatus("Pick a chord first") return end
    local num, denom = GetCurrentTimeSig()
    local bpm = r.Master_GetTempo()
    if not bpm or bpm <= 0 then bpm = 120 end
    local qn_bar, spq = num * 4 / denom, 60 / bpm
    local len = p.bars * qn_bar
    local hits = UI.RhHits(p, len, qn_bar, true, not UI.prog_mode, Preview.ChordNotes(grip))
    for _, hit in ipairs(hits) do hit.at, hit.len = hit.at * spq, hit.len * spq end
    Preview.started = nil
    Preview.PlayChords({ { notes = Preview.ChordNotes(grip), dur = len * spq, step = 0, hits = hits } }, true, start_at)
    UI.rh_play = { t0 = Preview.started or r.time_precise(), spq = spq, len = len, qn_bar = qn_bar }
    if Preview.loop and Preview.started then
        Preview.looping, Preview.loop_at, Preview.loop_fn = true, Preview.started + len * spq, UI.RhPlay
    else
        Preview.looping = false
    end
end
-- The cell of pattern p sounding right now (1-based), or nil
function UI.RhNowCell(p, kind)
    local now = r.time_precise()
    local t_qn, qn_bar
    local rp = UI.rh_play
    if rp and Preview.loop_fn == UI.RhPlay and now >= rp.t0 and now < rp.t0 + rp.len * rp.spq then
        t_qn, qn_bar = (now - rp.t0) / rp.spq, rp.qn_bar
    elseif kind ~= "chord" and Preview.tl and Preview.tl.prog then
        local step, frac = Preview.CurrentStep()
        local sl = step and UI.prog.slots[step]
        if not sl or (sl.rh or UI.prog_rh) ~= p then return nil end
        local num, denom = GetCurrentTimeSig()
        qn_bar = num * 4 / denom
        t_qn = (frac or 0) * (sl.len or 1) * qn_bar
    else
        return nil
    end
    local gq = 4 / p.g
    local n_bar = math.max(1, #p.cells // p.bars)
    local b = math.floor(t_qn / qn_bar + 1e-9)
    local c = math.floor((t_qn - b * qn_bar) / gq + 1e-9)
    if c >= n_bar then return nil end
    return (b % p.bars) * n_bar + c + 1
end

-- Fold line above the panel
function UI.RhythmFold(x, y, w)
    local s, C = UI.s, UI.C
    local h = s(20)
    local clicked, hov = UI.hit("##rh_fold", x, y, w, h)
    local cy = y + h / 2
    local ink = hov and C.white or C.dim
    UI.icon(UI.rh_open and "caret_up" or "caret", x + s(2), cy - s(7), s(14), ink)
    local cx = UI.cap(x + s(20), cy - UI.lh("cap") / 2, "RHYTHM")
    local hint = "Hide"
    if not UI.rh_open then
        local p, kind, idx = UI.RhTarget()
        hint = "Show  -  " .. p.name .. ((kind == "slot") and ("  (slot " .. idx .. ")") or "")
    end
    local hw = UI.tw("small", hint)
    UI.line(cx + s(10), cy, x + w - hw - s(12), cy, hov and C.pill_hov or C.line)
    UI.text("small", x + w - hw, cy - UI.lh("small") / 2, ink, hint)
    UI.tip(UI.rh_open and "Fold the pattern editor away" or "Show the pattern editor: strokes, accents and strings per cell, or a row per finger, with swing and humanize")
    if clicked then
        UI.rh_open = not UI.rh_open
        r.SetExtState("TK_GTR2MIDI", "rh_open", tostring(UI.rh_open), true)
    end
    return y + h
end

-- The rows of a picking pattern in the RHYTHM panel. Returns true when a cell was changed.
function UI.PickLanes(p, n, n_bar, cx, gx, cw, y, h, now_cell)
    local s, C = UI.s, UI.C
    local rh = h / #UI.pk_rows
    local changed = false
    -- the string each finger plays in the chord at hand
    local grip = input_chord
    if UI.prog_mode then
        local P = UI.prog
        local sl = P.sel and P.slots[P.sel] or P.slots[1]
        grip = sl and sl.grip
    end
    local so, i = {}, 0
    for f in (grip or ""):gmatch("%S+") do
        i = i + 1
        if tonumber(f) and i <= num_strings then so[#so + 1] = i end
    end
    local map = (#so > 0) and UI.PkMap(#so)
    local step = (p.g == 16) and 4 or 2
    for c = 1, n do
        local bx = gx + (c - 1) * cw + s(1)
        local beat = ((c - 1) % n_bar) % step == 0
        UI.rect(bx, y, bx + cw - s(2), y + h, (c == now_cell) and UI.accent_soft or (beat and C.pill or C.field), s(4))
    end
    local ring_col = UI.mix(C.card, C.faint, 0.55)
    local both = ImGui.ButtonFlags_MouseButtonLeft | ImGui.ButtonFlags_MouseButtonRight
    local r1 = math.min(s(6), cw / 2 - 1)
    for k, id in ipairs(UI.pk_rows) do
        local cy = y + (k - 0.5) * rh
        local row = p.pick[id]
        UI.text("small", cx, cy - UI.lh("small") / 2, C.text2, UI.pk_names[id])
        local nm
        if map then
            nm = note_names_sharp[base_notes[num_strings + 1 - so[map[id]]] % 12 + 1]
            UI.text("monoS", gx - s(8) - UI.tw("monoS", nm), cy - UI.lh("monoS") / 2, C.faint, nm)
        end
        UI.hit("##pkn_" .. id, cx, cy - rh / 2, gx - s(4) - cx, rh)
        UI.tip(UI.pk_tips[id] .. (nm and ("\nIn this chord: the " .. nm .. " string") or ""))
        UI.line(gx + s(1), cy, gx + n * cw - s(1), cy, C.line, math.max(1, s(0.7 + k * 0.25)))
        for c = 1, n do -- how long it rings: to the next pluck in this row, or the end
            if row:sub(c, c) ~= "." then
                local e = c + 1
                while e <= n and row:sub(e, e) == "." do e = e + 1 end
                local x1 = gx + (c - 0.5) * cw
                local x2 = (e <= n) and (gx + (e - 0.5) * cw - r1 - s(3)) or (gx + n * cw - s(2))
                if x2 > x1 + r1 then UI.rect(x1, cy - s(2), x2, cy + s(2), ring_col, s(2)) end
            end
        end
        for c = 1, n do
            local ch = row:sub(c, c)
            local mx = gx + (c - 0.5) * cw
            local clicked, hov = UI.hit("##pk_" .. id .. c, gx + (c - 1) * cw, cy - rh / 2, cw, rh, both)
            local right = ImGui.IsItemClicked(ctx, 1)
            if ch == "X" then UI.circle(mx, cy, r1 + s(1), UI.accent)
            elseif ch == "x" then UI.circle(mx, cy, r1, C.text) end
            if hov then ImGui.DrawList_AddCircle(UI.dl, mx, cy, r1 + s(1), UI.a(ch == "." and C.pill_hov or C.white), 0, 1.5) end
            UI.tip(UI.pk_names[id] .. ", " .. UI.RhLabel(p, (c - 1) % n_bar) .. ": "
                .. ((ch == "x") and "pluck" or (ch == "X") and "accented pluck" or "nothing")
                .. "\nClick: pluck > accent > nothing  -  right-click: nothing")
            if clicked or right then
                local new = right and "." or (({ ["."] = "x", x = "X", X = "." })[ch])
                p.pick[id] = p.pick[id]:sub(1, c - 1) .. new .. p.pick[id]:sub(c + 1)
                changed = true
            end
        end
    end
    if changed then UI.RhNorm(p) end
    return changed
end

function UI.RhythmPanel(x, y, w)
    local s, C = UI.s, UI.C
    local P = UI.prog
    local p0, kind, idx = UI.RhTarget()
    local p = UI.RhCopy(p0) -- edits go to a copy, stored once at the end
    local changed = false
    local n = #p.cells
    local lw = s(62)
    local cw = math.max(s(14), math.min(s(64), math.floor((w - s(24) - lw) / n)))
    local stroke_h = (cw < s(30)) and s(30) or s(40)
    local h = s(10) + s(24) + s(10) + s(14) + s(6) + stroke_h + s(6) + s(14) + s(6) + s(30) + s(10) + s(8) + s(24) + s(10)
    UI.Card(x, y, x + w, y + h)
    local cx = x + s(12)
    local row = y + s(10)
    -- head: pattern list, Save, New, Delete ... Grid, Bars, Play
    if UI.dropbtn("##rh_list", cx, row, s(200), s(24), function(bx, by, bw, bh, hov) UI.RhFace(p, bx, by, bw, bh, hov) end,
        (kind == "slot") and ("Slot " .. idx .. " has its own pattern: pick another, or Same as the progression")
        or ((kind == "chord") and "The pattern Insert chord plays" or "The progression's pattern: every slot without its own pattern plays it")) then
        ImGui.OpenPopup(ctx, "##rh_pick_panel")
    end
    if ImGui.BeginPopup(ctx, "##rh_pick_panel") then
        UI.RhMenuItems("panel", p0, function(np)
            if np then UI.RhStore(np, kind, idx) elseif kind == "slot" then UI.RhStore(nil, kind, idx) end
            ImGui.CloseCurrentPopup(ctx)
        end, kind == "slot")
        ImGui.EndPopup(ctx)
    end
    local px = cx + s(200) + s(6)
    local svw = UI.tw("body", "Save") + s(20)
    if UI.pill("##rh_save", px, row, svw, s(24), "Save", nil, "body", "Save this pattern under a name: it is added to My patterns") then
        UI.rh_save_name = p.name:gsub(" %(edited%)$", "")
        if UI.rh_save_name == "New pattern" then UI.rh_save_name = "My pattern " .. (#UI.rh_mine + 1) end
        UI.rh_save_focus = true
        ImGui.OpenPopup(ctx, "##rh_save_popup")
    end
    px = px + svw + s(4)
    local nww = UI.tw("body", "New") + s(20)
    if UI.pill("##rh_new", px, row, nww, s(24), "New", nil, "body", p.pick and "Start a new picking pattern: the bass on every beat" or "Start a new pattern: a down stroke on every beat") then
        p, changed = UI.RhNew(p.pick), true
    end
    px = px + nww + s(4)
    local mine_i = UI.RhFindMine(p.name)
    if mine_i then
        local dlw = UI.tw("body", "Delete") + s(20)
        if UI.pill("##rh_del", px, row, dlw, s(24), "Delete", "dim", "body", "Remove '" .. p.name .. "' from My patterns (the slots that use it keep it)") then
            table.remove(UI.rh_mine, mine_i)
            UI.RhWriteMine()
            UI.SetStatus("Deleted from My patterns: " .. p.name)
        end
        px = px + dlw + s(4)
    end
    -- right side
    local rx = x + w - s(12) - s(26)
    local playing_me = Preview.looping and Preview.loop_fn == UI.RhPlay
    if UI.pill("##rh_play", rx, row, s(26), s(24), "", playing_me and "on" or nil, nil,
        playing_me and "Stop" or "Hear the pattern on the selected chord (Loop repeats it)") then
        if playing_me then Preview.Stop() else UI.RhPlay() end
    end
    UI.icon(playing_me and "stop" or "play", rx + s(6), row + s(5), s(14), UI.accent)
    local bitems = { { label = "1", w = s(28), tip = "One bar" }, { label = "2", w = s(28), tip = "Two bars: the second bar can differ" } }
    rx = rx - s(10) - (s(56) + 2)
    local bp = UI.seg("##rh_bars", rx, row, s(24), bitems, p.bars, "monoS")
    if bp then UI.RhSetBars(p, bp); changed = true end
    UI.text("small", rx - s(6) - UI.tw("small", "Bars"), row + (s(24) - UI.lh("small")) / 2, C.dim, "Bars")
    rx = rx - s(6) - UI.tw("small", "Bars") - s(14)
    local gitems = { { label = "1/8", w = s(36), tip = "Eighth notes: 1 & 2 & ..." }, { label = "1/16", w = s(40), tip = "Sixteenth notes: 1 e & a 2 e & a ..." } }
    rx = rx - (s(76) + 2)
    local gp = UI.seg("##rh_grid", rx, row, s(24), gitems, (p.g == 16) and 2 or 1, "monoS")
    if gp then UI.RhSetGrid(p, gp == 2 and 16 or 8); changed = true end
    UI.text("small", rx - s(6) - UI.tw("small", "Grid"), row + (s(24) - UI.lh("small")) / 2, C.dim, "Grid")

    -- lanes
    local gx = cx + lw
    local ly = row + s(24) + s(10)
    local n_bar = math.max(1, n // p.bars)
    local now_cell = UI.RhNowCell(p0, kind)
    for c = 1, n do
        local lab = UI.RhLabel(p, (c - 1) % n_bar)
        local beat = lab:match("%d") ~= nil
        UI.centered("small", gx + (c - 1) * cw, ly, cw, s(14), beat and C.text2 or C.faint, lab)
    end
    if p.bars == 2 then
        local bx = gx + n_bar * cw
        UI.line(bx, ly, bx, ly + s(14) + s(6) + stroke_h + s(6) + s(14) + s(6) + s(30), C.line, 1)
    end
    local function lane(name, yy, hh, tip)
        UI.cap(cx, yy + hh / 2 - UI.lh("cap") / 2, name)
    end
    if p.pick then
        if UI.PickLanes(p, math.min(n, #p.cells), n_bar, cx, gx, cw, ly + s(14) + s(6), stroke_h + s(56), now_cell) then changed = true end
    else
    -- strokes
    local sy = ly + s(14) + s(6)
    lane("STROKE", sy, stroke_h)
    local both = ImGui.ButtonFlags_MouseButtonLeft | ImGui.ButtonFlags_MouseButtonRight
    for c = 1, n do
        local ch = p.cells:sub(c, c)
        local acc = p.acc:sub(c, c) == "1"
        local bx = gx + (c - 1) * cw + s(2)
        local bw = cw - s(4)
        local clicked, hov = UI.hit("##rhc" .. c, bx, sy, bw, stroke_h, both)
        local right = ImGui.IsItemClicked(ctx, 1)
        local beat = ((c - 1) % n_bar) % ((p.g == 16) and 4 or 2) == 0
        local bg = (c == now_cell) and UI.accent_soft or ((ch ~= ".") and C.pill or C.field)
        local bd = (c == now_cell) and UI.accent or (hov and C.pill_hov or (beat and C.pill_bd or C.line2))
        UI.rect(bx, sy, bx + bw, sy + stroke_h, bg, s(5))
        UI.frame(bx + 0.5, sy + 0.5, bx + bw - 0.5, sy + stroke_h - 0.5, bd, s(5))
        local isz = math.min(bw - s(4), acc and s(22) or s(17))
        local col = acc and UI.accent or (hov and C.white or C.text)
        if ch == "D" or ch == "U" then
            UI.icon(ch == "D" and "down" or "up", bx + (bw - isz) / 2, sy + (stroke_h - isz) / 2, isz, col)
        elseif ch == "X" then
            UI.icon("close", bx + (bw - isz) / 2, sy + (stroke_h - isz) / 2, isz, C.mute)
        elseif ch == "M" or ch == "H" then
            UI.centered("bodyB", bx, sy, bw, stroke_h, acc and UI.accent or (ch == "M" and col or C.green), ch)
        else
            UI.circle(bx + bw / 2, sy + stroke_h / 2, math.max(1, s(1.5)), C.faint)
        end
        UI.tip(UI.RhLabel(p, (c - 1) % n_bar) .. ": " .. (({ D = "down stroke", U = "up stroke", X = "chuck (short muted hit)",
            M = "palm mute", H = "natural harmonic" })[ch] or "let ring")
            .. "\nClick: let ring > down > up > chuck > palm mute > harmonic  -  right-click: let ring"
            .. "\nX, M and H can use your guitar VST's own sounds: the plectrum button at the top")
        if right or clicked then
            local nxt = right and "." or (({ ["."] = "D", D = "U", U = "X", X = "M", M = "H", H = "." })[ch] or "D")
            p.cells = p.cells:sub(1, c - 1) .. nxt .. p.cells:sub(c + 1)
            changed = true
        end
    end
    -- accents
    local ay = sy + stroke_h + s(6)
    lane("ACCENT", ay, s(14))
    for c = 1, n do
        local on = p.acc:sub(c, c) == "1"
        local has = p.cells:sub(c, c) ~= "."
        local bx = gx + (c - 1) * cw
        local clicked, hov = UI.hit("##rha" .. c, bx, ay, cw, s(14))
        local ccx, ccy, rr = bx + cw / 2, ay + s(7), s(5)
        if on then UI.circle(ccx, ccy, rr, has and UI.accent or C.faint)
        else ImGui.DrawList_AddCircle(UI.dl, ccx, ccy, rr, UI.a(hov and C.pill_hov or (has and C.box_bd or C.line)), 0, 1.5) end
        UI.tip("Accent: this stroke louder")
        if clicked then
            p.acc = p.acc:sub(1, c - 1) .. (on and "0" or "1") .. p.acc:sub(c + 1)
            changed = true
        end
    end
    -- strings
    local ty = ay + s(14) + s(6)
    lane("STRINGS", ty, s(30))
    for c = 1, n do
        local ch = p.cells:sub(c, c)
        if ch ~= "." then
            local st = p.str:sub(c, c)
            local bx = gx + (c - 1) * cw
            local clicked, hov = UI.hit("##rhs" .. c, bx, ty, cw, s(30))
            local lx1 = bx + cw / 2 - math.min(s(11), cw / 2 - s(2))
            local lx2 = bx + cw / 2 + math.min(s(11), cw / 2 - s(2))
            for k = 1, 6 do -- k = 1 the highest string, drawn on top
                local lit = st == "a" or (st == "h" and k <= 3) or (st == "l" and k > 3)
                local yy = ty + s(1) + (k - 1) * s(3)
                UI.line(lx1, yy, lx2, yy, lit and (hov and C.white or C.text2) or C.line, math.max(1, s(1.2)))
            end
            if cw >= s(26) then
                UI.centered("small", bx, ty + s(18), cw, s(12), hov and C.white or C.faint, ({ a = "all", l = "low", h = "high" })[st] or "all")
            end
            UI.tip("Strings: all, the low half or the high half of the chord (click to change)\nLow on the beat and high in between gives the boom-chick of folk and country")
            if clicked then
                p.str = p.str:sub(1, c - 1) .. (({ a = "l", l = "h", h = "a" })[st] or "a") .. p.str:sub(c + 1)
                changed = true
            end
        end
    end
    end -- strokes, not picking
    -- foot: swing, humanize, slot only
    local fy = y + h - s(10) - s(24)
    UI.line(cx, fy - s(8), x + w - s(12), fy - s(8), C.line2, 1)
    local fcy = fy + s(12)
    local fx = UI.cap(cx, fcy - UI.lh("cap") / 2, "SWING") + s(8)
    local nsw = UI.dragval("##rh_swing", fx, fy, s(50), s(24), p.swing, 0, 100, "%d%%",
        "Swing: the off-beat cells come later (drag or scroll)\n0 = straight, 100 = triplet feel", 0.5)
    if nsw then p.swing = nsw; changed = true end
    fx = UI.cap(fx + s(50) + s(18), fcy - UI.lh("cap") / 2, "HUMANIZE") + s(8)
    local H = UI.hum
    local hum_changed = false
    for hi, it in ipairs({ { "Timing", "ms", "ms", 30, "Every stroke up to this much early or late" },
                          { "Velocity", "vel", "%%", 30, "Every stroke up to this much louder or softer" },
                          { "Strum", "spd", "%%", 50, "Every strum up to this much faster or slower than STRUM" } }) do
        if p.pick and hi == 3 then break end -- no strum in a pluck
        UI.text("small", fx, fcy - UI.lh("small") / 2, C.dim, it[1])
        fx = fx + UI.tw("small", it[1]) + s(5)
        local nv = UI.dragval("##rh_h" .. it[2], fx, fy, s(54), s(24), H[it[2]], 0, it[4], "\u{00B1}%d" .. it[3],
            it[5] .. " (drag or scroll; 0 = off)\nApplies to Insert and Play, for every pattern", 0.5)
        if nv then H[it[2]] = nv; hum_changed = true end
        fx = fx + s(54) + s(12)
    end
    if hum_changed then UI.HumSave() end
    if UI.prog_mode then
        local sl = P.sel and P.slots[P.sel]
        if sl and (sl.grip or "") ~= "" then
            local label = "Slot " .. P.sel .. " only"
            local cwid = s(12) + s(6) + UI.tw("small", label)
            local ck, nv = UI.check("##rh_slot_only", x + w - s(12) - cwid, fy + s(5), label, sl.rh ~= nil,
                "On: this slot gets its own pattern (shown in the accent colour on the slot)\nOff: it plays the progression's pattern again")
            if ck then
                sl.rh = nv and UI.RhCopy(UI.prog_rh) or nil
                return y + h
            end
        end
    end
    -- name for Save
    if ImGui.BeginPopup(ctx, "##rh_save_popup") then
        ImGui.Text(ctx, "Save pattern as")
        if UI.rh_save_focus then ImGui.SetKeyboardFocusHere(ctx); UI.rh_save_focus = false end
        ImGui.SetNextItemWidth(ctx, s(220))
        local entered
        entered, UI.rh_save_name = UI.NameInput("##rh_save_name", UI.rh_save_name)
        local nm = (UI.rh_save_name or ""):gsub("[~|;\t\r\n]", " "):match("^%s*(.-)%s*$")
        local builtin = false
        for _, b in ipairs(UI.rh_builtin) do if b.name:lower() == nm:lower() then builtin = true end end
        local exists = UI.RhFindMine(nm)
        if builtin then ImGui.TextColored(ctx, C.warn, "A built-in pattern has this name: choose another")
        elseif exists then ImGui.TextColored(ctx, C.warn, "One of your patterns has this name: it will be replaced") end
        local ok_name = nm ~= "" and not builtin
        if (ImGui.Button(ctx, exists and "Replace##rh" or "Save##rh", s(100), 0) or entered) and ok_name then
            p.name = nm
            p.once, p.simple = false, false
            local mine = UI.RhCopy(p)
            mine.group = "My patterns"
            if exists then UI.rh_mine[exists] = mine else UI.rh_mine[#UI.rh_mine + 1] = mine end
            if UI.RhWriteMine() then UI.SetStatus("Saved to My patterns: " .. nm, C.green) end
            changed = true
            ImGui.CloseCurrentPopup(ctx)
        end
        ImGui.SameLine(ctx)
        if ImGui.Button(ctx, "Cancel##rh", s(100), 0) then ImGui.CloseCurrentPopup(ctx) end
        ImGui.EndPopup(ctx)
    end
    if changed then
        if p.name ~= "New pattern" and not UI.RhFindMine(p.name) then UI.RhTouch(p)
        elseif p.name == "New pattern" then p.once, p.simple = false, false end
        UI.RhStore(p, kind, idx)
    end
    return y + h
end

-- Progression mode: a fold line between the progression and the chord editor below it
UI.prog_editor = r.GetExtState("TK_GTR2MIDI", "prog_editor") ~= "false"
-- Where the chord editor sits: "below" the progression, "beside" it, or "auto" (beside when
-- everything below each other is too high for the screen)
UI.side_mode = r.GetExtState("TK_GTR2MIDI", "editor_side")
if UI.side_mode ~= "below" and UI.side_mode ~= "beside" then UI.side_mode = "auto" end
UI.side_on = r.GetExtState("TK_GTR2MIDI", "editor_side_last") == "true" -- how Auto ended last time
UI.part_h = {} -- heights of the parts of the window (head, left, right, tail), at scale 1
function UI.SetSide(mode)
    UI.side_mode = mode
    r.SetExtState("TK_GTR2MIDI", "editor_side", mode, true)
end
-- The free part of the monitor a point is on (without the taskbar), in ImGui coordinates; nil when unknown
function UI.Screen(x, y)
    if not r.my_getViewport then return nil end
    local ok, l, t, rt, b = pcall(function()
        local nx, ny = ImGui.PointConvertNative(ctx, x, y, true)
        nx, ny = math.floor(nx), math.floor(ny)
        local a1, b1, a2, b2 = r.my_getViewport(nx, ny, nx + 1, ny + 1, nx, ny, nx + 1, ny + 1, true)
        local l1, t1 = ImGui.PointConvertNative(ctx, a1, b1, false)
        local l2, t2 = ImGui.PointConvertNative(ctx, a2, b2, false)
        return math.min(l1, l2), math.min(t1, t2), math.max(l1, l2), math.max(t1, t2)
    end)
    if not ok or not b or rt - l < 300 or b - t < 300 then return nil end
    return l, t, rt, b
end
-- Does the chord editor go beside the progression in this frame? w = the width that takes
function UI.SideBySide(wx, wy, w)
    if not (UI.prog_mode and UI.prog_editor) then return false end
    if UI.side_mode ~= "auto" then return UI.side_mode == "beside" end
    local p = UI.part_h
    -- nothing measured yet, or the window is being dragged: as it was
    if not (p.left and p.right) or ImGui.IsMouseDown(ctx, 0) then return UI.side_on end
    local l, t, rt, b = UI.Screen(wx + UI.s(360), wy + UI.s(20))
    local on = l ~= nil and (p.head + p.left + p.right + p.tail) * UI.S > b - t and w <= rt - l
    if on ~= UI.side_on then
        UI.side_on = on
        r.SetExtState("TK_GTR2MIDI", "editor_side_last", tostring(on), true)
    end
    return on
end
-- The window just became wider or narrower: a wide one stays on the screen, and a narrow one goes
-- back to where it was, unless it was moved in between
function UI.SideMoved(side, wx, wy, W)
    local was = UI.side_prev
    UI.side_prev = side
    if was == nil or was == side or ImGui.IsWindowDocked(ctx) then return end
    if side then
        local l, t, rt, b = UI.Screen(wx + UI.s(360), wy + UI.s(20))
        UI.side_back = nil
        if not l then return end
        local p = UI.part_h
        local H = p.left and p.right and (p.head + math.max(p.left, p.right) + p.tail) * UI.S or 0
        local nx = math.max(l, math.min(wx, rt - W))
        local ny = math.max(t, math.min(wy, b - H))
        if nx ~= wx or ny ~= wy then
            UI.main_next_pos = { nx, ny }
            UI.side_back = { wx, wy, nx, ny }
        end
    elseif UI.side_back then
        local bk = UI.side_back
        UI.side_back = nil
        if math.abs(bk[3] - wx) < 2 and math.abs(bk[4] - wy) < 2 then UI.main_next_pos = { bk[1], bk[2] } end
    end
end
function UI.EditorFold(x, y, w, side)
    local s, C = UI.s, UI.C
    local h = s(20)
    -- the button for below / beside sits on the line, so the line is clickable up to there
    local lab = side and "Move below" or "Move beside"
    local bw = UI.prog_editor and UI.tw("small", lab) + s(30) or 0
    local hide_w = UI.tw("small", "Hide")
    local bx = x + w - hide_w - s(12) - bw
    local clicked, hov = UI.hit("##editor_fold", x, y, UI.prog_editor and (bx - s(4) - x) or w, h)
    local tipped = ImGui.IsItemHovered(ctx)
    if UI.prog_editor then
        local c2, h2 = UI.hit("##editor_hide", x + w - hide_w - s(6), y, hide_w + s(6), h)
        clicked, hov, tipped = clicked or c2, hov or h2, tipped or h2
        local c3, h3 = UI.hit("##editor_side", bx, y + s(1), bw, h - s(2))
        UI.tip(side and "Put the chord editor below the progression: a narrow, high window"
            or "Put the chord editor beside the progression: a wide, low window")
        UI.rect(bx, y + s(1), bx + bw, y + h - s(1), C.pill, s(5))
        UI.frame(bx + 0.5, y + s(1) + 0.5, bx + bw - 0.5, y + h - s(1) - 0.5, h3 and C.pill_hov or C.pill_bd, s(5))
        local ic, ix, iy = h3 and C.white or C.text2, bx + s(8), y + h / 2 - s(5)
        if side then
            UI.frame(ix, iy, ix + s(11), iy + s(4), ic, 1); UI.frame(ix, iy + s(6), ix + s(11), iy + s(10), ic, 1)
        else
            UI.frame(ix, iy, ix + s(5), iy + s(10), ic, 1); UI.frame(ix + s(7), iy, ix + s(12), iy + s(10), ic, 1)
        end
        UI.text("small", ix + s(17), y + (h - UI.lh("small")) / 2, ic, lab)
        if c3 then UI.SetSide(side and "below" or "beside") end
    end
    local cy = y + h / 2
    local ink = hov and C.white or C.dim
    UI.icon(UI.prog_editor and "caret_up" or "caret", x + s(2), cy - s(7), s(14), ink)
    local cx = UI.cap(x + s(20), cy - UI.lh("cap") / 2, "CHORD EDITOR")
    local hint = UI.prog_editor and "Hide" or "Show"
    if not UI.prog_editor and UI.prog.sel and UI.prog.slots[UI.prog.sel] then
        local inf = UI.SlotInfo(UI.prog.slots[UI.prog.sel])
        if (UI.prog.slots[UI.prog.sel].grip or "") ~= "" then
            hint = "Show  -  slot " .. UI.prog.sel .. ": " .. (inf.name_root or "?") .. (inf.name_rest or "")
        end
    end
    local hw = UI.tw("small", hint)
    UI.line(cx + s(10), cy, UI.prog_editor and (bx - s(10)) or (x + w - hw - s(12)), cy, hov and C.pill_hov or C.line)
    UI.text("small", x + w - hw, cy - UI.lh("small") / 2, ink, hint)
    if tipped then ImGui.SetTooltip(ctx, UI.prog_editor and "Fold the chord editor away for a smaller window (the slots stay clickable)"
        or "Show the chord editor: the selected slot's chord, its voicings and the neck") end
    if clicked then
        UI.prog_editor = not UI.prog_editor
        r.SetExtState("TK_GTR2MIDI", "prog_editor", tostring(UI.prog_editor), true)
    end
    return y + h
end

------------------------------------------------------------------------
-- Compact view (Progression mode): only the chords, to play and insert. Nothing in it changes
-- the progression: no dragging, removing, lengths or chord editor. It is a window of its own,
-- so both views remember where they were on screen.
------------------------------------------------------------------------
UI.prog_compact = r.GetExtState("TK_GTR2MIDI", "prog_compact") == "true"
UI.compact_dia  = r.GetExtState("TK_GTR2MIDI", "compact_diagrams") ~= "false"
function UI.Compact() return UI.prog_mode and UI.prog_compact end
function UI.SetCompact(on)
    UI.compact_from = { ImGui.GetWindowPos(ctx) } -- the first time it opens where the full window was
    UI.prog_compact = on
    r.SetExtState("TK_GTR2MIDI", "prog_compact", tostring(on), true)
end
-- The name field of the Save popups; returns whether Enter was pressed, and the text. Not with
-- EnterReturnsTrue: that gives the typed text only on Enter, so a click on Save got the old name.
function UI.NameInput(id, text)
    local _, new = ImGui.InputText(ctx, id, text or "")
    local enter = ImGui.IsItemDeactivated(ctx)
        and (ImGui.IsKeyPressed(ctx, ImGui.Key_Enter, false) or ImGui.IsKeyPressed(ctx, ImGui.Key_KeypadEnter, false))
    return enter, new
end
-- A text cut to fit a width
function UI.Fit(key, t, w)
    if UI.tw(key, t) <= w then return t end
    while #t > 1 and UI.tw(key, t .. "...") > w do t = t:sub(1, (utf8.offset(t, -1) or #t) - 1) end
    return t .. "..."
end

-- One chord of the compact view; true, false = clicked, true, true = double-clicked
function UI.CompactCard(i, sl, x1, y1, w, h, frac)
    local s, C = UI.s, UI.C
    local empty = (sl.grip or "") == ""
    local clicked, hov = UI.hit("##ccard" .. i, x1, y1, w, h)
    local dbl = hov and not empty and ImGui.IsMouseDoubleClicked(ctx, 0)
    hov = hov and not empty
    local hh = UI.compact_dia and s(24) or s(34)
    UI.rect(x1, y1, x1 + w, y1 + h, empty and C.field or C.pill, s(7))
    if frac then
        ImGui.DrawList_AddRectFilled(UI.dl, x1, y1, x1 + w, y1 + hh, UI.a(UI.accent), s(7), ImGui.DrawFlags_RoundCornersTop)
    end
    UI.frame(x1 + 0.5, y1 + 0.5, x1 + w - 0.5, y1 + h - 0.5, frac and UI.accent or (hov and C.pill_hov or (empty and C.line or C.pill_bd)), s(7))
    UI.text("monoS", x1 + s(6), y1 + hh / 2 - UI.lh("monoS") / 2, frac and C.on_accent or C.faint, tostring(i))
    local fy = y1 + h - s(13) -- middle of the bottom line
    if empty then
        UI.centered("small", x1, y1 + (h - s(16)) / 2, w, s(16), C.faint, "Rest")
    else
        local info = UI.SlotInfo(sl)
        local nr, rest = info.name_root or "?", info.name_rest or ""
        -- the name in the middle of the card, as large as fits beside the number
        local rk, tk = "mid", "body"
        local room = w - s(26)
        if UI.compact_dia or UI.tw(rk, nr) + UI.tw(tk, rest) > room then rk, tk = "bodyB", "small" end
        if UI.tw(rk, nr) + UI.tw(tk, rest) > room then rest = ""; nr = UI.Fit(rk, nr, room) end
        local tw1, tw2 = UI.tw(rk, nr), UI.tw(tk, rest)
        local nx = math.max(x1 + s(18), x1 + (w - tw1 - tw2) / 2)
        local base = UI.compact_dia and (y1 + hh / 2 + UI.lh("bodyB") / 2) or (y1 + s(28))
        if rk == "bodyB" and not UI.compact_dia then base = y1 + hh / 2 + UI.lh("bodyB") / 2 end
        UI.text(rk, nx, UI.top_for_baseline(rk, base), frac and C.on_accent or C.text, nr)
        UI.text(tk, nx + tw1 + s(1), UI.top_for_baseline(tk, base), frac and C.on_accent or UI.accent, rest)
        if UI.compact_dia then UI.ChordBox(x1 + s(2), y1 + hh + s(4), w - s(4), s(66), sl) end
        local num = UI.InfoRoman(info)
        if num then
            local out = UI.OutsideKey(info.root, info.type)
            UI.text("small", x1 + s(7), fy - UI.lh("small") / 2, (out and #out > 0) and C.warn or C.dim, num)
        end
        UI.tip((info.name_root or "?") .. (info.name_rest or "") .. "   " .. sl.grip .. "\nClick: hear it  -  double-click: insert only this chord")
    end
    local len = UI.ProgLenLabel(sl.len or 1)
    UI.text("monoS", x1 + w - s(7) - UI.tw("monoS", len), fy - UI.lh("monoS") / 2, C.faint, len)
    if frac then
        local a, b, by = x1 + s(6), x1 + w - s(6), y1 + h - s(3)
        UI.line(a, by, b, by, C.pill_bd, s(2))
        UI.line(a, by, a + (b - a) * math.min(1, frac), by, UI.accent, s(2))
    end
    return clicked and not empty, dbl
end

function UI.DrawCompact()
    local s, C = UI.s, UI.C
    local P = UI.prog
    UI.dl = ImGui.GetWindowDrawList(ctx)
    local wx, wy = ImGui.GetWindowPos(ctx)
    if status_message ~= "" and r.time_precise() >= status_timer then status_message = "" end
    local per_row = math.max(4, math.min(8, #P.slots)) -- as wide as the progression
    local cw, gap, pad = s(82), s(6), s(12)
    local ch = UI.compact_dia and s(118) or s(58)
    local W = 2 * pad + per_row * cw + (per_row - 1) * gap
    ImGui.SetCursorScreenPos(ctx, wx, wy)
    ImGui.Dummy(ctx, W, 1)
    local keep, act = true, nil

    -- top: saved progressions, key ... repeat, stop, play | diagrams, full window, close
    local h = s(38)
    UI.line(wx, wy + h - 0.5, wx + W, wy + h - 0.5, C.line2)
    local ib = s(26)
    local by = wy + (h - ib) / 2
    local rx = wx + W - s(8) - ib
    if UI.iconbtn("##close", rx, by, ib, "close", false, "Close (Esc)") then keep = false end
    rx = rx - s(2) - ib
    if UI.iconbtn("##expand", rx, by, ib, "expand", false, "Back to the full window") then act = function() UI.SetCompact(false) end end
    rx = rx - s(2) - ib
    if UI.iconbtn("##compact_dia", rx, by, ib, "diagram", UI.compact_dia, UI.compact_dia and "Hide the chord diagrams" or "Show the chord diagrams") then
        UI.compact_dia = not UI.compact_dia
        r.SetExtState("TK_GTR2MIDI", "compact_diagrams", tostring(UI.compact_dia), true)
    end
    UI.line(rx - s(5), wy + s(11), rx - s(5), wy + h - s(11), C.pill_bd)
    local step, frac = Preview.CurrentStep()
    if not Preview.tl or not Preview.tl.prog then step = nil end
    local playing = Preview.looping or step ~= nil
    rx = rx - s(10) - ib
    if UI.iconbtn("##play", rx, by, ib, "play", false, Preview.loop and "Play it over and over on the selected track, until Stop"
        or "Hear it on the selected track", playing and UI.accent or nil) then UI.PlayCurrent() end
    rx = rx - s(2) - ib
    if UI.iconbtn("##stop", rx, by, ib, "stop", false, "Stop playing") then Preview.Stop() end
    rx = rx - s(2) - ib
    if UI.iconbtn("##repeat", rx, by, ib, "loop", Preview.loop, Preview.loop and "Repeat is on: Play keeps going until Stop"
        or "Repeat: Play keeps going until Stop", Preview.loop and UI.accent or nil) then
        Preview.loop = not Preview.loop
        r.SetExtState("TK_GTR2MIDI", "preview_loop", tostring(Preview.loop), true)
    end
    local lx, lw = wx + s(10), s(130)
    local ly = wy + (h - s(24)) / 2
    if UI.dropbtn("##prog_list", lx, ly, lw, s(24), function(bx, byy, bw, bh, hov)
        local t = P.name or (#UI.progs > 0 and "Saved (" .. #UI.progs .. ")" or "Nothing saved yet")
        UI.text("body", bx + s(9), byy + (bh - UI.lh("body")) / 2, (#UI.progs == 0) and C.faint or (hov and C.white or C.text2), UI.Fit("body", t, bw - s(30)))
    end, "Saved progressions: click one to load it") then ImGui.OpenPopup(ctx, "##cprog_popup") end
    local key = UI.KeyName()
    if lx + lw + s(10) + UI.tw("small", key) < rx - s(8) then
        UI.text("small", lx + lw + s(10), wy + (h - UI.lh("small")) / 2, C.dim, key)
    end
    ImGui.SetNextWindowPos(ctx, lx, ly + s(26))
    if ImGui.BeginPopup(ctx, "##cprog_popup") then
        if #UI.progs == 0 then ImGui.TextDisabled(ctx, "Nothing saved yet - save one in the full window") end
        for i, e in ipairs(UI.progs) do
            if ImGui.Selectable(ctx, e.name .. " ##cprogpick" .. i, e.name == P.name, 0, s(170), 0) then
                local k = i
                act = function() UI.RecallProg(k) end
            end
            ImGui.SameLine(ctx, s(186))
            ImGui.TextDisabled(ctx, e.key and UI.KeyName(e.key_root, e.key_mode) or " ")
        end
        ImGui.EndPopup(ctx)
    end

    -- the chords
    local y = wy + h + pad
    for i, sl in ipairs(P.slots) do
        local col, rw = (i - 1) % per_row, (i - 1) // per_row
        local clicked, dbl = UI.CompactCard(i, sl, wx + pad + col * (cw + gap), y + rw * (ch + gap), cw, ch, i == step and (frac or 0) or nil)
        if dbl then
            local k = i
            act = function() UI.InsertProgression(k) end
        elseif clicked then
            if playing then Preview.Stop() end
            Preview.Chord(sl.grip, true)
        end
    end
    local rows = math.max(1, math.ceil(#P.slots / per_row))
    if #P.slots == 0 then
        UI.centered("small", wx, y, W, ch, C.faint, "No chords yet: pick a saved progression or go to the full window")
    end
    y = y + rows * ch + (rows - 1) * gap

    -- bottom: a message, what plays, or the totals ... Insert progression
    local fh = s(44)
    local cy = y + fh / 2
    local sum, chords = UI.ProgSum()
    local il = "Insert progression"
    local iw = UI.tw("bodyB", il) + s(36)
    local ix = wx + W - pad - iw
    if UI.pill("##insert_prog", ix, cy - s(13), iw, s(26), "", chords > 0 and "fill" or "dim", nil,
        "Insert the whole progression at the edit cursor on the selected track") and chords > 0 then
        act = function() UI.InsertProgression() end
    end
    local ink = chords > 0 and C.on_accent or C.faint
    UI.icon("insert", ix + s(11), cy - s(6), s(12), ink)
    UI.text("bodyB", ix + s(28), cy - UI.lh("bodyB") / 2, ink, il)
    local msg, mcol = sum, C.dim
    if status_message ~= "" then msg, mcol = status_message:gsub("\n", " "), status_color
    elseif playing then
        local tr = r.GetSelectedTrack(0, 0)
        if tr then
            local _, tname = r.GetTrackName(tr)
            msg, mcol = "Playing on track: " .. (tname or ""), UI.accent
        end
    end
    UI.text("small", wx + pad, cy - UI.lh("small") / 2, mcol, UI.Fit("small", msg, ix - wx - pad - s(10)))
    y = y + fh

    if act then act() end
    UI.ProgSync() -- a progression loaded here is kept and can be undone in the full window
    UI.HistTrack()
    UI.SaveSession()
    ImGui.SetCursorScreenPos(ctx, wx, y - 1)
    ImGui.Dummy(ctx, W, 1)
    return keep
end

function UI.DrawMain()
    local s = UI.s
    UI.dl = ImGui.GetWindowDrawList(ctx)
    local wx, wy = ImGui.GetWindowPos(ctx)
    local W = s(720)
    local pad = s(14)
    local col = W - 2 * pad -- one column
    local side = UI.SideBySide(wx, wy, W + col + pad)
    if side then W = W + col + pad end
    UI.SideMoved(side, wx, wy, W)
    ImGui.SetCursorScreenPos(ctx, wx, wy)
    ImGui.Dummy(ctx, W, 1)
    if status_message ~= "" and r.time_precise() >= status_timer then status_message = "" end

    local y, keep = UI.TitleBar(wx, wy, W)
    y = UI.InstrumentBar(wx, y, W)
    y = y + s(12)
    local cx, top, left_end, right_top = wx + pad, y, nil, nil
    if UI.prog_mode then
        y = UI.ProgPanel(cx, y, col)
        y = y + s(6)
        y = UI.RhythmFold(cx, y, col)
        if UI.rh_open then y = UI.RhythmPanel(cx, y + s(6), col) end
        y = y + s(6)
        left_end = y
        if side then cx, y = cx + col + pad, top end
        right_top = y
        y = UI.EditorFold(cx, y, col, side)
        y = y + s(6)
    end
    if UI.prog_mode and not UI.prog_editor then
        y = y - s(10) -- folded: the progression panel sits right on the output bar
    else
        if show_chord then y = UI.ChordPanel(cx, y, col)
        else y = UI.SeqPanel(cx, y, col) end
        y = y + s(10)
        y = UI.NeckPanel(cx, y, col)
        if UI.ChordPattern() then
            y = UI.RhythmFold(cx, y + s(8), col)
            if UI.rh_open then y = UI.RhythmPanel(cx, y + s(6), col) end
            y = y - s(4)
        end
    end
    local ph = UI.part_h
    if UI.prog_mode and left_end then
        ph.head, ph.left = (top - wy) / UI.S, (left_end - top) / UI.S
        if UI.prog_editor then ph.right = (y - right_top) / UI.S end
    end
    if side and left_end then y = math.max(y, left_end - s(6)) end -- (no left_end: the mode was just changed)
    local tail = y
    if UI.prog_mode then UI.ProgSync() end
    UI.HistTrack()
    UI.SaveSession()
    y = y + s(12)
    y = UI.OutputBar(wx, y, W)
    ph.tail = (y - tail) / UI.S
    UI.MyPopups()
    ImGui.SetCursorScreenPos(ctx, wx, y - 1)
    ImGui.Dummy(ctx, W, 1)
    return keep
end

function UI.SectionLabel(text)
    ImGui.Dummy(ctx, 0, UI.s(4))
    ImGui.PushFont(ctx, UI.f("cap").font)
    ImGui.PushStyleColor(ctx, ImGui.Col_Text, UI.C.dim)
    ImGui.Text(ctx, text)
    ImGui.PopStyleColor(ctx)
    ImGui.PopFont(ctx)
end

-- A segmented control inside an ImGui-laid-out window
function UI.SegRow(id, items, sel)
    local x, y = ImGui.GetCursorScreenPos(ctx)
    local pick, w = UI.seg(id, x, y, UI.s(26), items, sel, "body")
    ImGui.SetCursorScreenPos(ctx, x, y)
    ImGui.Dummy(ctx, w, UI.s(26))
    return pick
end

-- The Articulations window: how X, M and H in a strum pattern reach the guitar VST
function UI.ArtChanged()
    UI.art_preset_name = nil
    r.SetExtState("TK_GTR2MIDI", "chuck_art_name", "", true)
    UI.ArtSave()
end
-- the settings of one stroke (x, m or h)
function UI.ArtKindSettings(k)
    local s = UI.s
    local A = UI.art[k.id]
    local id = k.id
    local mi = ({ short = 1, key = 2, cc = 3, vel = 4 })[A.mode] or 1
    local am = UI.SegRow("##art_mode_" .. id, {
        { label = "Plain", w = s(60), tip = "No articulation: " .. k.cell .. " plays " .. k.plain .. ". Works with any instrument." },
        { label = "Keyswitch", w = s(76), tip = "The VST switches to its " .. k.what .. " sound with a key outside the guitar's range" },
        { label = "CC", w = s(40), tip = "The VST switches to its " .. k.what .. " sound with a controller (CC) value" },
        { label = "Velocity", w = s(68), tip = "The VST plays its " .. k.what .. " sound at a certain velocity" } }, mi)
    if am then A.mode = UI.art_modes[am]; UI.ArtChanged() end
    local function learn_btn(field)
        ImGui.SameLine(ctx)
        local on = UI.ArtLearning(id, field)
        if ImGui.Button(ctx, (on and "Press a key..." or "Learn") .. "##art_learn_" .. id .. field) then
            if on then UI.art_learn = nil else UI.ArtLearnStart(id, field) end
        end
        UI.tip(on and "Press the key (or move the control) on your MIDI keyboard. Click again to cancel."
            or "Take it from your MIDI keyboard: no guessing whether your VST calls this note C0 or C1.\nWorks while the track listens to the virtual keyboard: Learn reads every MIDI input REAPER has.\nNo keyboard? Drag the slider and press Play on a pattern with " .. k.cell .. " to hear it.")
    end
    local function slider(label, field, lo, hi, fmt, tip)
        ImGui.SetNextItemWidth(ctx, s(150))
        local ch, v = ImGui.SliderInt(ctx, label .. "##art_" .. id .. field, A[field], lo, hi, fmt)
        if ch then A[field] = v; UI.ArtChanged() end
        UI.tip(tip)
    end
    local function note_slider(label, field, tip)
        slider(label, field, 0, 127, UI.ArtNoteName(A[field]) .. "  (%d)", tip .. "\nNote names: middle C (60) = C4. Some VSTs call it C3: the number counts.")
        learn_btn(field)
    end
    if A.mode == "short" then
        ImGui.TextDisabled(ctx, k.cell .. " plays " .. k.plain .. ".\nPick another way when your guitar VST has a " .. k.what .. " sound.")
    elseif A.mode == "key" then
        note_slider(k.name .. " key", "key", "The keyswitch of the VST's " .. k.what .. " articulation")
        local hp = UI.SegRow("##art_hold_" .. id, {
            { label = "Hold", w = s(60), tip = "The key is held while the stroke sounds" },
            { label = "Latch", w = s(60), tip = "The key is pressed once and the VST stays on it: the Back key switches to the normal sound again.\nPick Latch when the strokes after a " .. k.cell .. " keep its sound." } },
            A.hold and 1 or 2)
        if hp then A.hold = (hp == 1); UI.ArtChanged() end
        if not A.hold then
            note_slider("Back key", "back", "The keyswitch of the normal (sustain) sound: sent before the next other stroke and at the end")
        end
    elseif A.mode == "cc" then
        slider("CC number", "cc", 0, 127, "CC %d", "The controller that switches the articulation")
        learn_btn("cc")
        slider(k.name .. " value", "cc_on", 0, 127, "%d", "CC value for the " .. k.what .. " sound")
        slider("Normal value", "cc_off", 0, 127, "%d", "CC value for the normal sound: sent before the next other stroke and at the end")
    elseif A.mode == "vel" then
        slider(k.name .. " velocity", "vel", 1, 127, "%d", "Every " .. k.cell .. " is played at this velocity (accents included)")
    end
end
-- presets, one per guitar VST
function UI.ArtPresetRow()
    local s, C = UI.s, UI.C
    ImGui.SetNextItemWidth(ctx, s(170))
    if ImGui.BeginCombo(ctx, "##art_preset", UI.art_preset_name or "Presets") then
        if #UI.art_presets == 0 then ImGui.TextDisabled(ctx, "None saved yet") end
        for i, p in ipairs(UI.art_presets) do
            if ImGui.Selectable(ctx, p.name .. "##artp" .. i, p.name == UI.art_preset_name) then
                UI.art = UI.ArtDecode(UI.ArtEncode(p.art))
                UI.art_preset_name = p.name
                UI.ArtSave()
                r.SetExtState("TK_GTR2MIDI", "chuck_art_name", p.name, true)
            end
        end
        ImGui.EndCombo(ctx)
    end
    UI.tip("Your saved settings, one per guitar VST")
    ImGui.SameLine(ctx)
    if ImGui.Button(ctx, "Save as...##art_save") then
        UI.art_save_name = UI.art_preset_name or "My guitar VST"
        UI.art_save_focus = true
        ImGui.OpenPopup(ctx, "##art_save_popup")
    end
    if UI.art_preset_name then
        ImGui.SameLine(ctx)
        if ImGui.Button(ctx, "Delete##art_del") then
            for i, p in ipairs(UI.art_presets) do
                if p.name == UI.art_preset_name then table.remove(UI.art_presets, i) break end
            end
            UI.ArtWritePresets()
            UI.art_preset_name = nil
            r.SetExtState("TK_GTR2MIDI", "chuck_art_name", "", true)
        end
    end
    if ImGui.BeginPopup(ctx, "##art_save_popup") then
        ImGui.Text(ctx, "Save the articulations as")
        if UI.art_save_focus then ImGui.SetKeyboardFocusHere(ctx); UI.art_save_focus = false end
        ImGui.SetNextItemWidth(ctx, s(220))
        local entered
        entered, UI.art_save_name = UI.NameInput("##art_save_name", UI.art_save_name)
        local nm = (UI.art_save_name or ""):gsub("[%c#]", " "):match("^%s*(.-)%s*$")
        local idx
        for i, p in ipairs(UI.art_presets) do if p.name:lower() == nm:lower() then idx = i end end
        if idx then ImGui.TextColored(ctx, C.warn, "A preset with this name exists: it will be replaced") end
        if (ImGui.Button(ctx, idx and "Replace##art_ok" or "Save##art_ok", s(100), 0) or entered) and nm ~= "" then
            local e = { name = nm, art = UI.ArtDecode(UI.ArtEncode(UI.art)) }
            if idx then UI.art_presets[idx] = e else UI.art_presets[#UI.art_presets + 1] = e end
            if UI.ArtWritePresets() then
                UI.art_preset_name = nm
                r.SetExtState("TK_GTR2MIDI", "chuck_art_name", nm, true)
                UI.SetStatus("Articulation preset saved: " .. nm, C.green)
            end
            ImGui.CloseCurrentPopup(ctx)
        end
        ImGui.SameLine(ctx)
        if ImGui.Button(ctx, "Cancel##art_cancel", s(100), 0) then ImGui.CloseCurrentPopup(ctx) end
        ImGui.EndPopup(ctx)
    end
end
-- open (or close) the window; from Settings it opens beside it, elsewhere under the mouse
function UI.ArtToggle(x, y)
    UI.art_win = not UI.art_win
    if UI.art_win then
        if not x then
            local mx, my = ImGui.GetMousePos(ctx)
            mx, my = mx or 0, my or 0
            x, y = mx - UI.s(170), my + UI.s(16)
        end
        UI.art_next_pos = { x = x, y = y }
    end
end
function UI.DrawArtWindow()
    local s, C = UI.s, UI.C
    UI.ArtLearnPoll()
    if UI.art_next_pos then
        ImGui.SetNextWindowPos(ctx, UI.art_next_pos.x, UI.art_next_pos.y, ImGui.Cond_Always)
        UI.art_next_pos = nil
    end
    ImGui.PushStyleVar(ctx, ImGui.StyleVar_WindowPadding, s(16), s(14))
    local flags = ImGui.WindowFlags_AlwaysAutoResize | ImGui.WindowFlags_NoScrollbar | ImGui.WindowFlags_NoTitleBar
    if is_pinned then flags = flags | ImGui.WindowFlags_TopMost end
    local visible = ImGui.Begin(ctx, "GTR2MIDI Articulations", true, flags)
    ImGui.PopStyleVar(ctx)
    if visible then
        local main_dl = UI.dl
        UI.dl = ImGui.GetWindowDrawList(ctx)
        local W = s(330)
        local x0, y0 = ImGui.GetCursorScreenPos(ctx)
        UI.text("bodyB", x0, y0 + s(3), C.text, "Guitar VST articulations")
        if UI.iconbtn("##art_close", x0 + W - s(24), y0, s(24), "close", false, "Close") then UI.art_win = false; UI.art_learn = nil end
        ImGui.SetCursorScreenPos(ctx, x0, y0)
        ImGui.Dummy(ctx, W, s(26))
        ImGui.TextDisabled(ctx, "How X, M and H in a strum pattern reach your guitar VST.\nEvery VST does it its own way: see its keyswitches.")
        UI.SectionLabel("PRESET")
        UI.ArtPresetRow()
        UI.SectionLabel("STROKE")
        local items, sel = {}, 1
        for i, k in ipairs(UI.art_kinds) do
            local m = UI.art[k.id].mode
            items[i] = { label = k.cell .. "  " .. k.name, w = s(i == 2 and 104 or 86),
                tip = k.cell .. " in a pattern: " .. k.what .. " - now " .. ({ short = "plain", key = "a keyswitch", cc = "a CC", vel = "a velocity" })[m] }
            if UI.art_tab == k.id then sel = i end
        end
        local tp = UI.SegRow("##art_tab", items, sel)
        if tp then UI.art_tab = UI.art_kinds[tp].id end
        UI.ArtKindSettings(UI.art_kinds[sel])
        UI.SectionLabel("ALL STROKES")
        local A = UI.art
        ImGui.SetNextItemWidth(ctx, s(150))
        if ImGui.BeginCombo(ctx, "Channel##art_ch", A.ch == 0 and "Same as the notes" or ("Channel " .. A.ch)) then
            for c = 0, 16 do
                if ImGui.Selectable(ctx, (c == 0 and "Same as the notes" or ("Channel " .. c)) .. "##art_ch" .. c, A.ch == c) then
                    A.ch = c; UI.ArtChanged()
                end
            end
            ImGui.EndCombo(ctx)
        end
        UI.tip("Where keyswitches and CCs go. Same as the notes: every channel the strings use (one per string, or channel 1)")
        ImGui.SetNextItemWidth(ctx, s(150))
        local ch, v = ImGui.SliderInt(ctx, "Send early##art_lead", A.lead, 0, 50, "%d ms")
        if ch then A.lead = v; UI.ArtChanged() end
        UI.tip("Keyswitches and CCs go this much before the chord, so the VST has switched in time")
        ImGui.Dummy(ctx, 0, s(2))
        ImGui.TextDisabled(ctx, "Used in Play and Insert. Stop and the end always switch back\nto the normal sound. Presets: GTR2MIDI_Articulations.txt.")
        UI.dl = main_dl
        ImGui.End(ctx)
    end
end

function UI.DrawSettings()
    local s, C = UI.s, UI.C
    if settings_next_pos then
        ImGui.SetNextWindowPos(ctx, settings_next_pos.x, settings_next_pos.y, ImGui.Cond_Always)
        settings_next_pos = nil
    end
    ImGui.PushStyleVar(ctx, ImGui.StyleVar_WindowPadding, s(16), s(14))
    local flags = ImGui.WindowFlags_AlwaysAutoResize | ImGui.WindowFlags_NoScrollbar | ImGui.WindowFlags_NoTitleBar
    if is_pinned then flags = flags | ImGui.WindowFlags_TopMost end
    local visible = ImGui.Begin(ctx, "GTR2MIDI Settings", true, flags)
    ImGui.PopStyleVar(ctx)
    if visible then
        local main_dl = UI.dl
        UI.dl = ImGui.GetWindowDrawList(ctx)
        local W = s(300)
        local x0, y0 = ImGui.GetCursorScreenPos(ctx)
        UI.text("bodyB", x0, y0 + s(3), C.text, "Settings")
        if UI.iconbtn("##set_close", x0 + W - s(24), y0, s(24), "close", false, "Close") then show_settings_window = false end
        ImGui.SetCursorScreenPos(ctx, x0, y0)
        ImGui.Dummy(ctx, W, s(26))

        UI.SectionLabel("APPEARANCE")
        local tp = UI.SegRow("##set_theme", { { label = "Dark", w = s(64), tip = "Dark window" },
            { label = "Light", w = s(64), tip = "Light window (the neck stays wood)" },
            { label = "TK Theme", w = s(84), tip = "Light or dark, the same as TK Theme" } },
            (UI.theme_mode == "light" and 2) or (UI.theme_mode == "tk" and 3) or 1)
        if tp then
            UI.theme_mode = ({ "dark", "light", "tk" })[tp]
            r.SetExtState("TK_GTR2MIDI", "ui_theme", UI.theme_mode, true)
        end
        local sx, sy = ImGui.GetCursorScreenPos(ctx)
        for i, col in ipairs(UI.accents) do
            local cx = sx + s(11) + (i - 1) * s(30)
            local cl, hv = UI.hit("##acc" .. i, cx - s(11), sy, s(22), s(22))
            UI.circle(cx, sy + s(11), s(9), col)
            if i == UI.accent_idx then UI.ring(cx, sy + s(11), s(11), C.white, 1.5)
            elseif hv then UI.ring(cx, sy + s(11), s(11), C.pill_hov, 1) end
            UI.tip("Accent: " .. UI.accent_names[i])
            if cl then
                UI.accent_idx = i
                r.SetExtState("TK_GTR2MIDI", "ui_accent", tostring(i), true)
            end
        end
        UI.text("small", sx + s(130), sy + s(11) - UI.lh("small") / 2, C.faint, "Accent colour")
        ImGui.SetCursorScreenPos(ctx, sx, sy)
        ImGui.Dummy(ctx, W, s(24))
        ImGui.SetNextItemWidth(ctx, s(200))
        local changed
        changed, ui_window_alpha = ImGui.SliderDouble(ctx, "Opacity", ui_window_alpha, 0.2, 1.0, "%.2f")
        if changed then r.SetExtState("TK_GTR2MIDI", "ui_window_alpha", tostring(ui_window_alpha), true) end

        UI.SectionLabel("CHORD EDITOR IN PROGRESSION MODE")
        local ep = UI.SegRow("##set_side", { { label = "Auto", w = s(60), tip = "Beside the progression when everything together is too high for your screen" },
            { label = "Below", w = s(64), tip = "Always below the progression: a narrow, high window" },
            { label = "Beside", w = s(64), tip = "Always beside the progression: a wide, low window" } },
            ({ auto = 1, below = 2, beside = 3 })[UI.side_mode])
        if ep then UI.SetSide(({ "auto", "below", "beside" })[ep]) end

        UI.SectionLabel("PREVIEW & STRUM")
        local pv_changed, pv_on = ImGui.Checkbox(ctx, "Play notes while editing", Preview.enabled)
        if pv_changed then
            Preview.enabled = pv_on
            r.SetExtState("TK_GTR2MIDI", "preview_enabled", tostring(pv_on), true)
            if not pv_on then Preview.Stop() end
        end
        UI.tip("Plays clicked notes and chosen chords on the selected track.\nIf that track is not armed for MIDI input, it is armed for the preview\nand put back afterwards. The Play button always works.")
        ImGui.SetNextItemWidth(ctx, s(200))
        local vel_changed, new_vel = ImGui.SliderInt(ctx, "Velocity", Preview.velocity, 1, 127)
        if vel_changed then
            Preview.velocity = new_vel
            r.SetExtState("TK_GTR2MIDI", "note_velocity", tostring(new_vel), true)
        end
        local cur = (Preview.strum == "Down" and 2) or (Preview.strum == "Up" and 3) or 1
        local sp = UI.SegRow("##set_strum", { { label = "No strum", w = s(80) }, { label = "Down", w = s(60), tip = "Lowest string first" },
            { label = "Up", w = s(60), tip = "Highest string first" } }, cur)
        if sp then
            Preview.strum = ({ "Off", "Down", "Up" })[sp]
            r.SetExtState("TK_GTR2MIDI", "strum_mode", Preview.strum, true)
        end
        ImGui.SetNextItemWidth(ctx, s(200))
        local sm_changed, new_ms = ImGui.SliderInt(ctx, "Strum ms", Preview.strum_ms, 1, 60, "%d ms per string")
        if sm_changed then
            Preview.strum_ms = new_ms
            r.SetExtState("TK_GTR2MIDI", "strum_ms", tostring(new_ms), true)
        end

        UI.SectionLabel("MIDI CHANNELS")
        local cp = UI.SegRow("##set_ch", { { label = "One per string", w = s(110), tip = "Channel 1 = highest string" },
            { label = "All on channel 1", w = s(120) } }, per_string_channels and 1 or 2)
        if cp then
            per_string_channels = (cp == 1)
            r.SetExtState("TK_GTR2MIDI", "per_string_channels", tostring(per_string_channels), true)
        end

        UI.SectionLabel("CHORD ENGINE")
        ImGui.SetNextItemWidth(ctx, s(200))
        local g_changed, new_max = ImGui.SliderInt(ctx, "Max voicings", gen_max_results, 10, 100)
        if g_changed then
            gen_max_results = new_max
            r.SetExtState("TK_GTR2MIDI", "gen_max_results", tostring(gen_max_results), true)
        end
        local xp = UI.SegRow("##set_cx", { { label = "Simple", w = s(70), tip = "Beginner-friendly grips" },
            { label = "Rich", w = s(70), tip = "Fuller, more advanced grips" } }, gen_complexity == "Simple" and 1 or 2)
        if xp then
            gen_complexity = (xp == 1) and "Simple" or "Rich"
            if use_chord_generator then RegenerateVoicings() end
        end

        UI.SectionLabel("NOTE NAMES")
        local np = UI.SegRow("##set_names", { { label = "C D E", w = s(70), tip = "Letter names" },
            { label = "Do Re Mi", w = s(80), tip = "Do Re Mi Fa Sol La Si: on the chips, the card, the slots, the neck and in take names" } },
            UI.solfege and 2 or 1)
        if np then
            UI.solfege = (np == 2)
            r.SetExtState("TK_GTR2MIDI", "note_names", UI.solfege and "solfege" or "letters", true)
        end

        UI.SectionLabel("MY GRIPS")
        local per = {}
        for _, e in ipairs(UI.my) do
            local n = (e.tname and e.tname ~= "") and e.tname or e.tk
            per[n] = (per[n] or 0) + 1
        end
        local parts = {}
        for n, k in pairs(per) do parts[#parts + 1] = n .. " " .. k end
        table.sort(parts)
        ImGui.Text(ctx, (#UI.my == 0) and "None yet" or string.format("%d grip%s  -  %s", #UI.my, #UI.my == 1 and "" or "s", table.concat(parts, ", ")))
        if ImGui.Button(ctx, "Import voicing file...##set_import") then UI.MyImportPick() end
        UI.tip("Read an old voicing file (grip | name | fingers per line) into my grips.\nThe tuning comes from its name (ChordVoicings_<tuning>.txt), else the open one.")
        ImGui.SameLine(ctx)
        if ImGui.Button(ctx, "Show the file##set_showfile") then UI.MyShowFile() end
        ImGui.TextDisabled(ctx, "Kept in GTR2MIDI_MyGrips.txt next to the script.\nReaPack never touches it, so updates keep your grips.")
        ImGui.Dummy(ctx, 0, s(2))
        UI.dl = main_dl
        ImGui.End(ctx)
    end
end

------------------------------------------------------------------------
function MainLoop()
    UI.S = is_xl_mode and 1.25 or 1
    UI.alpha = clamp01(ui_window_alpha)
    UI.ApplyTheme()
    UI.accent = UI.accents[UI.accent_idx] or UI.accents[1]
    if UI.is_light then UI.accent = UI.mix(UI.accent, 0x000000FF, 0.2) end -- reads on white
    UI.accent_soft = UI.mix(UI.accent, UI.C.card, 0.84)
    UI.accent_hov = UI.mix(UI.accent, 0xFFFFFFFF, 0.15)
    UI.accent_act = UI.mix(UI.accent, 0x000000FF, 0.15)
    if not UI.started then
        UI.started = true
        UI.MyLoad()
        if r.GetExtState("TK_GTR2MIDI", "mygrips_import") ~= "done" then UI.MyImportOld() end
        -- Engine mode opens with a chord on the neck (silently: no preview at start-up)
        if use_chord_generator and #gen_voicings == 0 and (input_chord or "") == "" then
            local was = Preview.enabled
            Preview.enabled = false
            RegenerateVoicings()
            Preview.enabled = was
        end
    end

    local window_flags = ImGui.WindowFlags_NoTitleBar | ImGui.WindowFlags_NoResize | ImGui.WindowFlags_NoScrollbar
        | ImGui.WindowFlags_AlwaysAutoResize | ImGui.WindowFlags_NoScrollWithMouse
    if is_pinned then window_flags = window_flags | ImGui.WindowFlags_TopMost end
    if is_nomove then window_flags = window_flags | ImGui.WindowFlags_NoMove end

    Preview.Update() -- send queued preview notes, put the track back when done
    UI.PushTheme()
    ImGui.PushStyleVar(ctx, ImGui.StyleVar_WindowPadding, 0, 0)
    local compact = UI.Compact()
    if UI.compact_from then
        if compact then ImGui.SetNextWindowPos(ctx, UI.compact_from[1], UI.compact_from[2], ImGui.Cond_FirstUseEver) end
        UI.compact_from = nil
    end
    if UI.main_next_pos then
        if not compact then ImGui.SetNextWindowPos(ctx, UI.main_next_pos[1], UI.main_next_pos[2], ImGui.Cond_Always) end
        UI.main_next_pos = nil
    end
    local visible, open = ImGui.Begin(ctx, compact and 'Guitar MIDI Compact' or 'Guitar MIDI Input', true, window_flags)
    ImGui.PopStyleVar(ctx)

    if GTR2MIDI_esc_key() then open = false end

    if visible then
        ImGui.PushFont(ctx, UI.f("body").font)
        if compact then
            if UI.DrawCompact() == false then open = false end
        else -- (Settings and the other windows wait while the compact view is open)
            if UI.DrawMain() == false then open = false end
            if show_custom_tuning_window then ShowCustomTuningWindow() end
            if show_settings_window then UI.DrawSettings() end
            if UI.art_win then UI.DrawArtWindow() end
        end
        ImGui.PopFont(ctx)
        ImGui.End(ctx)
    end
    UI.PopTheme()
    if open then r.defer(MainLoop) end
end

r.defer(MainLoop)
