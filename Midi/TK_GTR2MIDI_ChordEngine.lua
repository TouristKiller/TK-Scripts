-- TK_GTR2MIDI_ChordEngine.lua
-- Engine for generating guitar voicings dynamically based on tuning and chord formulas.

local ChordEngine = {}

ChordEngine.Formulas = {
    {name = "Major",    short = "Maj",  intervals = {0, 4, 7}},
    {name = "Minor",    short = "m",    intervals = {0, 3, 7}},
    {name = "5",        short = "5",    intervals = {0, 7}},
    {name = "Dom 7",    short = "7",    intervals = {0, 4, 7, 10}},
    {name = "Maj 7",    short = "M7",   intervals = {0, 4, 7, 11}},
    {name = "Min 7",    short = "m7",   intervals = {0, 3, 7, 10}},
    {name = "Sus 4",    short = "sus4", intervals = {0, 5, 7}},
    {name = "Sus 2",    short = "sus2", intervals = {0, 2, 7}},
    {name = "Add 9",    short = "add9", intervals = {0, 4, 7, 14}},
    {name = "Dim",      short = "dim",  intervals = {0, 3, 6}},
    {name = "Aug",      short = "aug",  intervals = {0, 4, 8}},
    {name = "6",        short = "6",    intervals = {0, 4, 7, 9}},
    {name = "m6",       short = "m6",   intervals = {0, 3, 7, 9}},
    {name = "9",        short = "9",    intervals = {0, 4, 7, 10, 14}},
    {name = "m9",       short = "m9",   intervals = {0, 3, 7, 10, 14}},
    {name = "Maj9",     short = "M9",   intervals = {0, 4, 7, 11, 14}},
    {name = "11",       short = "11",   intervals = {0, 4, 7, 10, 14, 17}},
    {name = "13",       short = "13",   intervals = {0, 4, 7, 10, 14, 21}},
}

local function array_has_value(tab, val)
    for _, v in ipairs(tab) do if v == val then return true end end
    return false
end

-- Check if a grip is physically playable with 4 fingers
local function is_playable(grip)
    local frets = {}
    local min_fret = 999
    
    for s, f in ipairs(grip) do
        if f > 0 then
            table.insert(frets, f)
            if f < min_fret then min_fret = f end
        end
    end
    
    if #frets == 0 then return true end -- All open/mute

    -- Count notes that are NOT on the lowest fret (handled by index/barre)
    local notes_above_barre = 0
    for _, f in ipairs(frets) do
        if f > min_fret then
            notes_above_barre = notes_above_barre + 1
        end
    end

    -- You have 3 fingers left (Middle, Ring, Pinky) for notes above the index/barre.
    -- If you need more than 3, it's usually impossible (unless using thumb or complex partial barres)
    if notes_above_barre > 3 then return false end

    return true
end

-- Helper to guess fingers based on fret positions (Improved Gap Logic)
local function guess_fingers(grip_table)
    local frets_only = {}
    local min_fret = 999
    
    -- Collect played frets
    for s, f in ipairs(grip_table) do
        if f > 0 then
            table.insert(frets_only, {string=s, fret=f})
            if f < min_fret then min_fret = f end
        end
    end
    
    if #frets_only == 0 then
        -- One "0" per string (was a fixed six, wrong for 7+ string tunings)
        local zeros = {}
        for i = 1, #grip_table do zeros[i] = "0" end
        return table.concat(zeros, " "), false
    end

    -- Check for Barre
    local barre_fret = nil
    local notes_on_min_fret = 0
    for _, note in ipairs(frets_only) do
        if note.fret == min_fret then notes_on_min_fret = notes_on_min_fret + 1 end
    end

    -- Heuristic: barre with finger 1 only when the grip needs it:
    --  * four or more fretted notes with two or more on the lowest fret (F = 1 3 3 2 1 1,
    --    small F = X X 3 2 1 1, Bm = X 2 4 4 3 2), or
    --  * the lowest-fret notes lie side by side on the highest sounding strings (Dm7 = X X 0 2 1 1).
    -- Open A (X 0 2 2 2 0) and D (X X 0 2 3 2) stay normal fingerings.
    if notes_on_min_fret >= 2 then
        local first_s, last_s, highest_sounding = nil, nil, 0
        for s, f in ipairs(grip_table) do
            if f >= 0 then highest_sounding = s end
            if f == min_fret then first_s = first_s or s; last_s = s end
        end
        local side_by_side = (last_s - first_s + 1) == notes_on_min_fret
        if #frets_only >= 4 or (side_by_side and last_s == highest_sounding) then
            barre_fret = min_fret
        end
    end

    local finger_assignments = {}

    -- Sort notes:
    -- 1. Frets (Low to High)
    -- 2. Strings (Low Index/Low Pitch to High Index/High Pitch) -> Bass strings first!
    table.sort(frets_only, function(a,b)
        if a.fret == b.fret then return a.string < b.string end -- Process Bass strings first (Low ID)
        return a.fret < b.fret
    end)

    -- Fingers go up with the fret (and with the string on the same fret), so they never cross.
    -- Each note gets the finger its distance from the lowest fret asks for (1 fret up = next finger),
    -- but never so high that the notes still to come run out of fingers. This gives the A-shape
    -- barre (X 4 6 6 6 4) fingers 1 2 3 4 1 instead of a crossing 1 3 4 2 1.
    local to_place = 0
    for _, note in ipairs(frets_only) do
        if not (barre_fret and note.fret == barre_fret) then to_place = to_place + 1 end
    end
    local next_free = barre_fret and 2 or 1
    for _, note in ipairs(frets_only) do
        if barre_fret and note.fret == barre_fret then
            finger_assignments[note.string] = 1
        else
            to_place = to_place - 1
            local ideal = 1 + (note.fret - min_fret)
            local finger = math.min(math.max(next_free, ideal), 4 - to_place)
            if finger < next_free then finger = next_free end -- too many notes: is_playable rejects it
            if finger > 4 then finger = 4 end
            finger_assignments[note.string] = finger
            next_free = finger + 1
        end
    end

    -- Build output string
    local out = {}
    for s, f in ipairs(grip_table) do
        if f == -1 or f == 0 then
            table.insert(out, "0") 
        else
            table.insert(out, tostring(finger_assignments[s] or 0))
        end
    end
    return table.concat(out, " "), (barre_fret ~= nil)
end

function ChordEngine.Solve(root_note, formula_idx, current_tuning, max_fret_range, limit_results, complexity_mode)
    max_fret_range = max_fret_range or 4
    limit_results = limit_results or 50
    complexity_mode = complexity_mode or "Simple" -- "Simple" or "Rich"

    local formula = ChordEngine.Formulas[formula_idx]
    if not formula then return {} end

    local required_notes = {}
    for _, interval in ipairs(formula.intervals) do
        table.insert(required_notes, (root_note + interval) % 12)
    end

    -- Notes the grip must contain. In chords of four or more notes the fifth may be left out
    -- (standard guitar practice), and in 11 and 13 chords the 9th as well. Before this, only
    -- the third and seventh were checked, so a plain C triad also passed as C6 or Cadd9.
    local must_have = {}
    for _, interval in ipairs(formula.intervals) do
        local optional = (interval == 7 and #formula.intervals >= 4)
                      or (interval == 14 and #formula.intervals >= 6)
        if not optional then must_have[#must_have + 1] = (root_note + interval) % 12 end
    end
    -- Power chords may be two notes; everything else needs at least three sounding strings
    local min_strings_played = (#formula.intervals <= 2) and 2 or 3

    -- Muting is tried last so a capped search favours full grips over thin ones
    local string_options = {}
    for s = 1, #current_tuning do
        local open_pitch = current_tuning[s]
        local valid_frets = {}
        for fret = 0, 12 do -- Limit to 12 frets
            local pitch = open_pitch + fret
            if array_has_value(required_notes, pitch % 12) then
                table.insert(valid_frets, fret)
            end
        end
        table.insert(valid_frets, -1)
        string_options[s] = valid_frets
    end

    local results = {}
    local count = 0
    -- Safety net for very many strings only. With 6 strings the stretch pruning below keeps the
    -- search small enough to see every grip; the old cap of 200 stopped before open G and Em.
    local max_results = 20000
    local deadline = os.clock() + 0.5

    local function search(string_idx, current_grip, fmin, fmax, has_bass)
        if count >= max_results then return end

        if string_idx > #current_tuning then
            local notes_present = {}
            local min_fret, max_fret = 999, -999
            local has_notes = false
            local lowest_string_idx = 0
            local num_strings_played = 0

            for s, fret in ipairs(current_grip) do
                if fret >= 0 then
                    has_notes = true
                    num_strings_played = num_strings_played + 1
                    if lowest_string_idx == 0 then lowest_string_idx = s end
                    
                    local pitch = current_tuning[s] + fret
                    notes_present[pitch % 12] = true
                    
                    if fret > 0 then
                        if fret < min_fret then min_fret = fret end
                        if fret > max_fret then max_fret = fret end
                    end
                end
            end

            if not has_notes then return end
            if num_strings_played < min_strings_played then return end

            -- Constraint 1: Root must be bass note
            if lowest_string_idx > 0 then
                local bass_pitch = current_tuning[lowest_string_idx] + current_grip[lowest_string_idx]
                if (bass_pitch % 12) ~= root_note then return end
            end

            -- Constraint 2: Playability (Stretch)
            if min_fret ~= 999 and (max_fret - min_fret) > max_fret_range then return end

            -- Constraint 3: Essential Intervals (root, third, seventh and the chord's own colour note)
            for _, pc in ipairs(must_have) do
                if not notes_present[pc] then return end
            end

            -- Constraint 4: Physical Playability Check
            if not is_playable(current_grip) then return end

            local grip_str = table.concat(current_grip, " "):gsub("%-1", "X")
            local fingers_str, is_barre = guess_fingers(current_grip)
            
            -- Constraint 5: Finger Order Logic (Prevent Finger Crossing)
            -- Rule: A finger with a lower ID (e.g. Middle=2) cannot be on a higher fret 
            -- than a finger with a higher ID (e.g. Ring=3).
            -- Exception: If frets are equal, order doesn't matter (handled by string adjacency).
            local finger_map = {} 
            local f_idx = 1
            for f_char in fingers_str:gmatch("%S+") do
                finger_map[f_idx] = tonumber(f_char)
                f_idx = f_idx + 1
            end

            local crossing_violation = false
            for s1 = 1, #current_tuning do
                if current_grip[s1] > 0 and finger_map[s1] > 0 then
                    for s2 = 1, #current_tuning do
                        if s1 ~= s2 and current_grip[s2] > 0 and finger_map[s2] > 0 then
                            local fret1 = current_grip[s1]
                            local fret2 = current_grip[s2]
                            local fing1 = finger_map[s1]
                            local fing2 = finger_map[s2]
                            
                            -- If Fret 1 is strictly higher than Fret 2, Finger 1 must NOT be strictly lower than Finger 2
                            -- (e.g. Fret 5 vs Fret 3 -> Finger must be >= Finger at Fret 3)
                            if fret1 > fret2 and fing1 < fing2 then
                                crossing_violation = true
                                break
                            end

                            -- If Frets are equal, Bass string (Lower ID) should have Lower or Equal Finger ID
                            -- (Natural hand position: Index on Bass, Pinky on Treble)
                            if fret1 == fret2 and s1 < s2 and fing1 > fing2 then
                                crossing_violation = true
                                break
                            end
                        end
                    end
                end
                if crossing_violation then break end
            end

            if crossing_violation then return end -- Reject this chord

            -- Constraint 6: a barre presses every string it lies across, so no open string may
            -- sit between its outer strings (rejects e.g. F as 1 0 3 2 1 1)
            if is_barre then
                local first_s, last_s
                for s = 1, #current_tuning do
                    if finger_map[s] == 1 and current_grip[s] == min_fret then
                        first_s = first_s or s
                        last_s = s
                    end
                end
                if first_s then
                    for s = first_s + 1, last_s - 1 do
                        if current_grip[s] == 0 then return end
                    end
                end
            end

            -- SCORING SYSTEM (Lower is better)
            -- Built around how guitarists learn chords: an open chord where the key has one,
            -- otherwise a movable shape (small four-string form or full barre). The reference
            -- test (48 textbook chords) is what these weights are tuned against.
            local score = 0
            local n = #current_grip

            -- 1. Position Score (Higher frets = worse)
            local pos = (min_fret == 999) and 0 or min_fret
            score = score + (pos * 3)

            -- Mutes inside the grip and mutes above the highest sounding string
            local highest_sounding = 0
            for s = 1, n do if current_grip[s] >= 0 then highest_sounding = s end end
            local muted_on_top = n - highest_sounding
            local muted_inside_count = 0
            local pending_mutes = 0
            for s = lowest_string_idx, highest_sounding do
                if current_grip[s] >= 0 then
                    muted_inside_count = muted_inside_count + pending_mutes
                    pending_mutes = 0
                else
                    pending_mutes = pending_mutes + 1
                end
            end

            local num_open = 0
            for _, f in ipairs(current_grip) do if f == 0 then num_open = num_open + 1 end end

            local power_chord = #formula.intervals <= 2
            if power_chord then
                -- Power chords (root + fifth) are played low on the neck's bass strings, two or
                -- three strings, the rest muted: C5 = X 3 5 5 X X, E5 = 0 2 2 X X X.
                if num_open > 0 then
                    if min_fret == 999 or min_fret <= 2 then
                        score = score - 5 -- small: an open root low (E5, A5), not an extra string on top
                    else
                        score = score + 30 * num_open
                    end
                end
                score = score + (lowest_string_idx - 1) * 10 -- root on the lowest strings
                score = score + (muted_inside_count * 25)
                score = score - (num_strings_played * 2)
                if num_strings_played > 3 then score = score + (num_strings_played - 3) * 8 end
            else
                -- 2. Open chord: open strings, hand in the first frets (lowest fret 1-2, nothing above
                -- fret 3), every string up to the top sounding, no gaps. C, D, E, G, A, Am, Dm, Em,
                -- C7, D7, E7, G7, A7, B7 and friends. Open strings anywhere else sound odd and are
                -- awkward to keep ringing (C#7 as X 4 3 4 0 4), so they cost points instead.
                local open_chord = num_open > 0 and (min_fret == 999 or (min_fret <= 2 and max_fret <= 3))
                    and muted_on_top == 0 and muted_inside_count == 0 and num_strings_played >= 4
                if open_chord then
                    score = score - 60 - 10 * num_open -- more ringing open strings = the familiar shape
                elseif num_open > 0 then
                    score = score + 30 * num_open
                end

                -- 3. A string that is muted has to be damped by a finger while strumming
                score = score + (muted_on_top * 30) + (muted_inside_count * 25)

                -- 4. Barre & string count (dependent on Complexity Mode)
                if complexity_mode == "Rich" then
                    -- Rich Mode: loves barres and full chords
                    if is_barre then score = score - 25 end 
                    score = score - (num_strings_played * 8)
                else
                    -- Simple Mode: a barre costs a little, so the small form wins where it exists,
                    -- and the barre still wins over odd grips when there is no open form
                    if is_barre then score = score + 4 end
                    score = score - (num_strings_played * 2)
                end
                if num_strings_played < 4 then score = score + 20 end -- thin, sounds weak strummed

            end

            -- A barre lies either from the bass-most fretted string (E- and A-shape barres) or
            -- flat across the top strings (small F = X X 3 2 1 1, Dm7 = X X 0 2 1 1). A barre
            -- in the middle with a higher note below it (Cm7 as X 3 1 3 1 3) is a contortion.
            if is_barre then
                local first_barre, last_barre, lowest_fretted
                for s = 1, n do
                    if current_grip[s] > 0 then lowest_fretted = lowest_fretted or s end
                    if finger_map[s] == 1 and current_grip[s] == min_fret then
                        first_barre = first_barre or s
                        last_barre = s
                    end
                end
                local from_bass = first_barre == lowest_fretted
                local on_top = last_barre == highest_sounding
                if not (from_bass or on_top) then score = score + 40 end
            end

            -- 5. Stretch: up to two frets apart is a normal hand position; three or four frets
            -- apart is hard work
            if min_fret ~= 999 then
                local span = max_fret - min_fret
                if span >= 3 then score = score + (span - 2) * 15 end
            end

            table.insert(results, {
                grip = grip_str, 
                fingers = fingers_str, 
                min = min_fret,
                max = max_fret,
                score = score
            })
            count = count + 1
            return
        end

        if os.clock() > deadline then return end -- never freeze REAPER on huge string counts

        local options = string_options[string_idx]
        for _, fret in ipairs(options) do
            -- Prune as soon as the stretch is too wide, instead of checking only finished grips
            local nmin, nmax = fmin, fmax
            if fret > 0 then
                if fret < nmin then nmin = fret end
                if fret > nmax then nmax = fret end
            end
            -- The lowest sounding string must be the root: prune here instead of at the end
            local bass_ok = has_bass or fret < 0
                or ((current_tuning[string_idx] + fret) % 12) == root_note
            if bass_ok and (nmax - nmin <= max_fret_range or nmin > nmax) then
                current_grip[string_idx] = fret
                search(string_idx + 1, current_grip, nmin, nmax, has_bass or fret >= 0)
                if count >= max_results then return end
            end
        end
    end

    search(1, {}, 999, -999, false)

    -- Sorting based on Score
    table.sort(results, function(a, b)
        return a.score < b.score
    end)
    -- The best-scoring grip is marked, because the list below is re-sorted by position
    if results[1] then results[1].best = true end

    -- Return only top N results, then sort those by Position (Min Fret)
    local top_results = {}
    for i = 1, math.min(#results, limit_results) do
        table.insert(top_results, results[i])
    end

    -- Re-sort the top results by fret position (Low to High)
    table.sort(top_results, function(a, b)
        local a_pos = (a.min == 999) and 0 or a.min
        local b_pos = (b.min == 999) and 0 or b.min
        
        -- If positions are equal, fallback to score
        if a_pos == b_pos then
            return a.score < b.score
        end
        return a_pos < b_pos
    end)

    return top_results
end

return ChordEngine
