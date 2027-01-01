-- @noindex
-- TK ChordGun core: scales, chords, MIDI, progression, presets, triggers.
-- Shared by every ChordGun frontend (the gfx window in TK_ChordGun_Classic.lua, and
-- the ReaImGui one in TK_ChordGun.lua). It is loaded with dofile into the frontend's globals and
-- defines globals on purpose: both frontends read and write the same state.
-- A frontend must define cgShowMenu(menuString, onSelect) before loading this
-- file: it shows a gfx.showmenu-style menu and calls onSelect(index) with the
-- choice (Classic right away, the ReaImGui popup once an item is picked).
local Data = require("TK_ChordGun_Data")

-- Optional: without it ChordGun simply falls back to the old defer-loop timing.
SeqEngine = nil
do
  local engineLoaded, engineModule = pcall(require, "TK_ChordGun_Seq_Engine")
  if engineLoaded then SeqEngine = engineModule end
end

baseWidth = 775
baseHeight = 775
syncPlayEnabled = false 
chords = Data.chords

do
  local recognitionCodes = {
    major=true, minor=true, power=true, sus2=true, sus4=true, dim=true, aug=true,
    maj6=true, min6=true, ["7"]=true, maj7=true, min7=true, minMaj7=true,
    m7b5=true, dim7=true, augMaj7=true,
    add9=true, madd9=true, ["6/9"]=true, maj9=true, min9=true, ["9"]=true,
    ["7b9"]=true, ["7#9"]=true,
    ["11"]=true, min11=true, maj11=true, ["maj#11"]=true,
    ["13"]=true, maj13=true, min13=true,
    sus4b9=true, flat5=true,
  }
  chordRecognitionPatterns = {}
  for _, c in ipairs(Data.chords) do
    if recognitionCodes[c.code] then
      local intervals, set = {}, {}
      for i = 1, #c.pattern do
        if c.pattern:sub(i, i) == "1" then
          local iv = i - 1
          table.insert(intervals, iv)
          set[iv] = true
        end
      end
      table.insert(chordRecognitionPatterns, {
        code = c.code,
        display = c.display,
        intervals = intervals,
        set = set,
      })
    end
  end
end

-- Chord Style: Combined filter for complexity and style
-- mode: 1=Simple, 2=Standard, 3=Extended, 4=Ambient, 5=Jazz, 6=Pop, 7=Neo-Soul
-- showAll: true = also show out-of-scale chords
chordStyle = {
  mode = tonumber(reaper.GetExtState("TK_ChordGun", "chordStyleMode")) or 2,
  showAll = reaper.GetExtState("TK_ChordGun", "chordStyleShowAll") == "1",
  sets = {
    [4] = {sus2 = true, sus4 = true, add9 = true, power = true, ["add9no5"] = true, ["sus2add6"] = true, ["5/5"] = true, ["sus2/5"] = true, major = true, minor = true},
    [5] = {maj7 = true, min7 = true, dom7 = true, dim7 = true, min7b5 = true, maj9 = true, min9 = true, dom9 = true, maj11 = true, min11 = true, maj13 = true, min13 = true, dom13 = true, ["7#9"] = true, ["7b9"] = true},
    [6] = {major = true, minor = true, power = true, sus2 = true, sus4 = true, maj7 = true, min7 = true, dom7 = true, add9 = true},
    [7] = {maj7 = true, min9 = true, ["7#9"] = true, min7 = true, dom9 = true, maj9 = true, min11 = true, ["7b9"] = true, ["7#5"] = true}
  },
  getLimit = function()
    local m = chordStyle.mode
    if m == 1 then return 7 end
    if m == 2 then return 15 end
    return 999
  end,
  match = function(chordCode)
    local m = chordStyle.mode
    if m <= 3 then return true end
    local styleSet = chordStyle.sets[m]
    if not styleSet then return true end
    return styleSet[chordCode] == true
  end
}

-- REMOVED: Manual injection of extended chords (now in Data file)

local function getChordVisibilityLimit()
  return chordStyle.getLimit()
end
function handleMidiLearn()
	if not midiTriggerLearnTarget then return end
	for note = 0, 127 do
		if externalMidiNotes[note] then
			if midiTriggerLearnTarget.isColumn then
				setMidiTriggerColumnMapping(note, midiTriggerLearnTarget.columnIndex)
			else
				setMidiTriggerMapping(note, midiTriggerLearnTarget.scaleNoteIndex, midiTriggerLearnTarget.chordTypeIndex)
			end
			midiTriggerLearnTarget = nil
			externalMidiNotes[note] = nil
			midiLearnConfirmNote = note
			if reaper.time_precise then
				midiLearnConfirmUntil = reaper.time_precise() + 1.2
			else
				midiLearnConfirmUntil = nil
			end
			stopAllNotesFromPlaying()
			return
		end
	end
end
function clearConsoleWindow()
  reaper.ShowConsoleMsg("")
end

function print(arg)
  reaper.ShowConsoleMsg(tostring(arg) .. "\n")
end

function getScreenWidth()
	local _, _, screenWidth, _ = reaper.my_getViewport(0, 0, 0, 0, 0, 0, 0, 0, true)
	return screenWidth
end

function getScreenHeight()
	local _, _, _, screenHeight = reaper.my_getViewport(0, 0, 0, 0, 0, 0, 0, 0, true)
	return screenHeight
end
function notesAreSelected()

	local activeMidiEditor = reaper.MIDIEditor_GetActive()
	local activeTake = reaper.MIDIEditor_GetTake(activeMidiEditor)

	local noteIndex = 0
	local noteExists = true
	local noteIsSelected = false

	while noteExists do

		noteExists, noteIsSelected = reaper.MIDI_GetNote(activeTake, noteIndex)

		if noteIsSelected then
			return true
		end
	
		noteIndex = noteIndex + 1
	end

	return false
end

function startUndoBlock()
	reaper.Undo_BeginBlock()
end

function endUndoBlock(actionDescription)
	reaper.Undo_OnStateChange(actionDescription)
	reaper.Undo_EndBlock(actionDescription, -1)
end

function emptyFunctionToPreventAutomaticCreationOfUndoPoint()
end
local workingDirectory = reaper.GetResourcePath() .. "/Scripts/TK Scripts/Midi/TK_ChordGun"

defaultScaleTonicNoteValue = 1
defaultScaleTypeValue = 1
defaultScaleNotesTextValue = ""
defaultChordTextValue = ""
defaultSelectedScaleNote = 1
defaultOctave = 3


defaultSelectedChordTypes = {}
for i = 1, 12 do
  table.insert(defaultSelectedChordTypes, 1)
end

defaultInversionStates = {}
for i = 1, 12 do
  table.insert(defaultInversionStates, 0)
end

defaultScaleNoteNames = {'C', 'D', 'E', 'F', 'G', 'A', 'B'}
defaultScaleDegreeHeaders = {'I', 'ii', 'iii', 'IV', 'V', 'vi', 'viio'}

defaultNotesThatArePlaying = {}
defaultDockState = 0
defaultWindowShouldBeDocked = tostring(false)

local _, top, _, bottom = reaper.my_getViewport(0, 0, 0, 0, 0, 0, 0, 0, true)
local screenH = bottom - top
local maxSafeHeight = screenH * 0.85
local calculatedScale = maxSafeHeight / baseHeight

if calculatedScale > 2.0 then calculatedScale = 2.0 end
if calculatedScale < 0.75 then calculatedScale = 0.75 end

local defaultUiScale = calculatedScale
interfaceWidth = baseWidth * defaultUiScale
interfaceHeight = baseHeight * defaultUiScale

function defaultInterfaceXPosition()

  local screenWidth = getScreenWidth()
  return screenWidth/2 - interfaceWidth/2
end

function defaultInterfaceYPosition()

  local screenHeight = getScreenHeight()
  return screenHeight/2 - interfaceHeight/2
end
local Context = {
  activeProjectIndex = 0,
  sectionName = "com.touristkiller.TK_ChordGun"
}

ConfigKeys = {
  scaleTonicNote = "scaleTonicNote",
  scaleType = "scaleType",
  scaleNotesText = "scaleNotesText",
  chordText = "chordText",
  chordInversionStates = "chordInversionStates",
  selectedScaleNote = "selectedScaleNote",
  octave = "octave",
  selectedChordTypes = "selectedChordTypes",
  scaleNoteNames = "scaleNoteNames",
  scaleDegreeHeaders = "scaleDegreeHeaders",
  notesThatArePlaying = "notesThatArePlaying",
  dockState = "dockState",
  windowShouldBeDocked = "shouldBeDocked",
  interfaceXPosition = "interfaceXPosition",
  interfaceYPosition = "interfaceYPosition",
  interfaceWidth = "interfaceWidth",
  interfaceHeight = "interfaceHeight",
  noteLengthIndex = "noteLengthIndex",
  scaleFilterEnabled = "scaleFilterEnabled",
  midiTriggerMappings = "midiTriggerMappings",
  midiTriggerColumnMappings = "midiTriggerColumnMappings",
  midiTriggerMode = "midiTriggerMode",
  showHarmonicCompass = "showHarmonicCompass",
  defaultChordBeats = "defaultChordBeats",
  tightEngine = "tightEngine"
}

function setValue(key, value)
  reaper.SetProjExtState(Context.activeProjectIndex, Context.sectionName, key, value)
end

function getValue(key, defaultValue)

  local valueExists, value = reaper.GetProjExtState(Context.activeProjectIndex, Context.sectionName, key)

  if valueExists == 0 then
    setValue(key, defaultValue)
    return tostring(defaultValue)
  end

  return value
end

local globalExtSection = "TK_ChordGun"

function setPersistentValue(key, value)
  if not reaper.SetExtState then return end
  reaper.SetExtState(globalExtSection, key, tostring(value), true)
end

function getPersistentValue(key)
  if not reaper.GetExtState then return nil end
  local saved = reaper.GetExtState(globalExtSection, key)
  if saved ~= nil and saved ~= "" then
    return saved
  end
  return nil
end

function getPersistentNumber(key, defaultValue)
  local globalValue = getPersistentValue(key)
  if globalValue ~= nil then
    return tonumber(globalValue)
  end
  return tonumber(getValue(key, defaultValue))
end

function setPersistentNumber(key, value)
  setValue(key, value)
  setPersistentValue(key, value)
end


strumEnabled = false
strumDelayMs = 80
strumSpeedMode = "ms"
strumGrid = "1/16"
strumVelocityCurve = "off"
strumVelocityAmount = 30
arpEnabled = false
arpMode = 1 -- 1: Up, 2: Down, 3: Up/Down, 4: Random, 5: Down/Up
arpSpeedMs = 200
arpSpeedMode = "ms" -- "ms" or "grid"
arpGrid = "1/8"

voiceLeadingEnabled = false
voiceLeadingMode = 1
local voiceLeadingBassDirection = -1
lastPlayedNotes = {}

local function getAveragePitch(notes)
    if not notes or #notes == 0 then return 0 end
    local sum = 0
    for _, note in ipairs(notes) do sum = sum + note end
    return sum / #notes
end

function resetTransientState(scope)
  scope = scope or "all"
  currentlyPlayingChord = nil
  currentSlotVelocityOverride = nil
  lastPlayedNotes = {}
  if chordDragState then
    chordDragState.active = false
    chordDragState.button = nil
    chordDragState.startX = 0
    chordDragState.startY = 0
  end
  if scope == "scale" or scope == "all" then
    invCycleButton = nil
    invCycleValue = 0
    invCycleTime = 0
  end
end
chordListScrollOffset = 0
maxVisibleRows = 12
isLightMode = reaper.GetExtState("TK_ChordGun", "lightMode") == "1"
themeMode = tonumber(reaper.GetExtState("TK_ChordGun", "themeMode")) or (isLightMode and 2 or 1)
voicingState = {
  drop2 = false,
  drop3 = false,
  bass1 = false,
  bass2 = false,
  fifthStack = false
}


melodySettings = {
  density = 2,
  octave = 5,
  useScaleNotes = false
}


tooltipsEnabled = (reaper.GetExtState("TK_ChordGun", "tooltipsEnabled") == "true")

defaultVelocityValue = tonumber(reaper.GetExtState("TK_ChordGun", "defaultVelocity")) or 0
if defaultVelocityValue < 0 or defaultVelocityValue > 127 then defaultVelocityValue = 0 end


local scaleFilterGmemBlock = "TK_ChordGun_Filter"
scaleFilterMode = tonumber(getValue("scaleFilterMode", "0")) or 0
midiTriggerEnabled = false
midiTriggerMappings = {}
midiTriggerColumnMappings = {}
midiTriggerMode = 1
midiTriggerLearnTarget = nil
midiLearnConfirmNote = nil
midiLearnConfirmUntil = nil
local midiTriggerState = { _virtualDeviceCache = {} }
activeTriggerNote = nil
currentTriggerPreset = nil
activeTriggeredChordNotes = {}



chordProgression = {}
maxProgressionSlots = 8
progressionPlaying = false
currentProgressionIndex = 0
local currentProgressionRepeat = 0
local progressionBeatsPerChord = 1
local progressionLastBeatTime = 0
selectedProgressionSlot = nil
progressionLength = 8
-- true = the loop end was set on purpose (Shift+click, the dice menu, or a
-- preset / template that is not 8 long); the dice then fills up to it, else
-- it fills every slot (TK ChordGun only, see cgRollDice)
cgLoopEndChosen = false
randomizeStartWithTonic = false
randomizeUseSelectedChords = false
showHarmonicCompass = (getPersistentValue(ConfigKeys.showHarmonicCompass) or "true") == "true"

local lastPlayedScaleDegree = 1

invCycleButton = nil
invCycleValue = 0
invCycleTime = 0
invCycleTimeout = 2.0

local suggestionRules = {
  -- From I
  [1] = {
    {degree=4, type="safe"},   -- IV
    {degree=5, type="safe"},   -- V
    {degree=6, type="safe"},   -- vi
    {degree=2, type="spicy"},  -- ii
    {degree=3, type="spicy"}   -- iii
  },
  -- From ii
  [2] = {
    {degree=5, type="strong"}, -- V (Circle of Fifths)
    {degree=4, type="safe"},   -- IV
    {degree=6, type="spicy"}   -- vi
  },
  -- From iii
  [3] = {
    {degree=6, type="strong"}, -- vi (Circle of Fifths)
    {degree=4, type="safe"}    -- IV
  },
  -- From IV
  [4] = {
    {degree=1, type="strong"}, -- I (Plagal)
    {degree=5, type="safe"},   -- V
    {degree=2, type="safe"}    -- ii
  },
  -- From V
  [5] = {
    {degree=1, type="strong"}, -- I (Perfect)
    {degree=6, type="spicy"},  -- vi (Deceptive)
    {degree=4, type="safe"}    -- IV
  },
  -- From vi
  [6] = {
    {degree=2, type="strong"}, -- ii (Circle of Fifths)
    {degree=4, type="safe"},   -- IV
    {degree=5, type="safe"},   -- V
    {degree=3, type="spicy"}   -- iii
  },
  -- From vii
  [7] = {
    {degree=1, type="strong"}, -- I (Resolution)
    {degree=3, type="safe"}    -- iii
  }
}

function getSuggestionType(scaleNoteIndex)
  if not lastPlayedScaleDegree then return nil end
  local suggestions = suggestionRules[lastPlayedScaleDegree]
  if not suggestions then return nil end
  for _, item in ipairs(suggestions) do
    if item.degree == scaleNoteIndex then return item.type end
  end
  return nil
end

local pruneInternalNoteEvents
local registerInternalNoteEvent
local consumeInternalNoteEvent
local isExternalDevice
local suppressExternalMidiUntil = 0

function getTableFromString(arg)

  local output = {}

  for match in arg:gmatch("([^,%s]+)") do
    output[#output + 1] = match
  end

  return output
end

function updateScaleFilterState()
  if not reaper.gmem_attach or not reaper.gmem_write then return end
  if not reaper.gmem_attach(scaleFilterGmemBlock) then return end
  reaper.gmem_write(0, scaleFilterMode)
  for i = 0, 11 do
    local noteIndex = i + 1
    local allowed = (scalePattern and scalePattern[noteIndex]) and 1 or 0
    reaper.gmem_write(1 + i, allowed)
  end
  reaper.gmem_write(20, midiTriggerEnabled and 1 or 0)
  for i = 0, 127 do
    local shouldBlock = false
    if midiTriggerEnabled then
      if midiTriggerMode == 1 and midiTriggerMappings[i] then
        shouldBlock = true
      elseif midiTriggerMode == 2 and midiTriggerColumnMappings[i] then
        shouldBlock = true
      end
    end
    reaper.gmem_write(32 + i, shouldBlock and 1 or 0)
  end
end

function loadMidiTriggerMappings()
  local json = getPersistentValue(ConfigKeys.midiTriggerMappings) or "{}"
  midiTriggerMappings = {}
  for noteStr, s, c in json:gmatch('"(%d+)":%s*{%s*"s":%s*(%d+)%s*,%s*"c":%s*(%d+)%s*}') do
    local note = tonumber(noteStr)
    midiTriggerMappings[note] = {scaleNoteIndex = tonumber(s), chordTypeIndex = tonumber(c)}
  end
  
  local jsonCol = getPersistentValue(ConfigKeys.midiTriggerColumnMappings) or "{}"
  midiTriggerColumnMappings = {}
  for noteStr, col in jsonCol:gmatch('"(%d+)":%s*(%d+)') do
    local note = tonumber(noteStr)
    midiTriggerColumnMappings[note] = tonumber(col)
  end
  
  midiTriggerMode = tonumber(getPersistentValue(ConfigKeys.midiTriggerMode)) or 1
end

function saveMidiTriggerMappings()
  local parts = {}
  for note, data in pairs(midiTriggerMappings) do
    table.insert(parts, string.format('"%d":{"s":%d,"c":%d}', note, data.scaleNoteIndex, data.chordTypeIndex))
  end
  local json = "{" .. table.concat(parts, ",") .. "}"
  setPersistentValue(ConfigKeys.midiTriggerMappings, json)
  
  local colParts = {}
  for note, col in pairs(midiTriggerColumnMappings) do
    table.insert(colParts, string.format('"%d":%d', note, col))
  end
  local jsonCol = "{" .. table.concat(colParts, ",") .. "}"
  setPersistentValue(ConfigKeys.midiTriggerColumnMappings, jsonCol)
  
  setPersistentValue(ConfigKeys.midiTriggerMode, tostring(midiTriggerMode))
end

function setMidiTriggerMapping(midiNote, scaleNoteIndex, chordTypeIndex)
  for existingNote, data in pairs(midiTriggerMappings) do
    if data.scaleNoteIndex == scaleNoteIndex and data.chordTypeIndex == chordTypeIndex then
      midiTriggerMappings[existingNote] = nil
    end
  end
  midiTriggerMappings[midiNote] = {scaleNoteIndex = scaleNoteIndex, chordTypeIndex = chordTypeIndex}
  saveMidiTriggerMappings()
  updateScaleFilterState()
end

function clearMidiTriggerMapping(scaleNoteIndex, chordTypeIndex)
  for note, data in pairs(midiTriggerMappings) do
    if data.scaleNoteIndex == scaleNoteIndex and data.chordTypeIndex == chordTypeIndex then
      midiTriggerMappings[note] = nil
    end
  end
  saveMidiTriggerMappings()
  updateScaleFilterState()
end

function getMidiTriggerNoteForChord(scaleNoteIndex, chordTypeIndex)
  for note, data in pairs(midiTriggerMappings) do
    if data.scaleNoteIndex == scaleNoteIndex and data.chordTypeIndex == chordTypeIndex then
      return note
    end
  end
  return nil
end

function setMidiTriggerColumnMapping(midiNote, columnIndex)
  for existingNote, col in pairs(midiTriggerColumnMappings) do
    if col == columnIndex then
      midiTriggerColumnMappings[existingNote] = nil
    end
  end
  midiTriggerColumnMappings[midiNote] = columnIndex
  saveMidiTriggerMappings()
  updateScaleFilterState()
end

function clearMidiTriggerColumnMapping(columnIndex)
  for note, col in pairs(midiTriggerColumnMappings) do
    if col == columnIndex then
      midiTriggerColumnMappings[note] = nil
    end
  end
  saveMidiTriggerMappings()
  updateScaleFilterState()
end

function getMidiTriggerNoteForColumn(columnIndex)
  for note, col in pairs(midiTriggerColumnMappings) do
    if col == columnIndex then
      return note
    end
  end
  return nil
end

function getMidiNoteName(midiNote)
  local noteNames = {"C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"}
  local octave = math.floor(midiNote / 12) - 1
  local noteName = noteNames[(midiNote % 12) + 1]
  return noteName .. octave
end

function getChordMapsFolder()
  local scriptPath = reaper.GetResourcePath() .. "/Scripts/TK Scripts/Midi/TK_ChordGun/ChordMaps"
  reaper.RecursiveCreateDirectory(scriptPath, 0)
  return scriptPath
end

function saveChordMapPreset(name)
  local folder = getChordMapsFolder()
  local filepath = folder .. "/" .. name .. ".txt"
  local file = io.open(filepath, "w")
  if file then
    file:write("[MODE]\n")
    file:write(tostring(midiTriggerMode) .. "\n")
    file:write("[CHORDS]\n")
    for note, data in pairs(midiTriggerMappings) do
      file:write(string.format("%d,%d,%d\n", note, data.scaleNoteIndex, data.chordTypeIndex))
    end
    file:write("[COLUMNS]\n")
    for note, col in pairs(midiTriggerColumnMappings) do
      file:write(string.format("%d,%d\n", note, col))
    end
    file:close()
    return true
  end
  return false
end

function loadChordMapPreset(name)
  local folder = getChordMapsFolder()
  local filepath = folder .. "/" .. name .. ".txt"
  local file = io.open(filepath, "r")
  if file then
    midiTriggerMappings = {}
    midiTriggerColumnMappings = {}
    local section = ""
    local hasChordMappings = false
    local hasColumnMappings = false
    local explicitMode = nil
    
    for line in file:lines() do
      if line == "[MODE]" then
        section = "mode"
      elseif line == "[CHORDS]" then
        section = "chords"
      elseif line == "[COLUMNS]" then
        section = "columns"
      elseif section == "mode" then
        explicitMode = tonumber(line)
      elseif section == "chords" then
        local note, s, c = line:match("(%d+),(%d+),(%d+)")
        if note and s and c then
          midiTriggerMappings[tonumber(note)] = {scaleNoteIndex = tonumber(s), chordTypeIndex = tonumber(c)}
          hasChordMappings = true
        end
      elseif section == "columns" then
        local note, col = line:match("(%d+),(%d+)")
        if note and col then
          midiTriggerColumnMappings[tonumber(note)] = tonumber(col)
          hasColumnMappings = true
        end
      else
        local note, s, c = line:match("(%d+),(%d+),(%d+)")
        if note and s and c then
          midiTriggerMappings[tonumber(note)] = {scaleNoteIndex = tonumber(s), chordTypeIndex = tonumber(c)}
          hasChordMappings = true
        end
      end
    end
    file:close()
    
    if explicitMode then
      midiTriggerMode = explicitMode
    elseif hasColumnMappings and not hasChordMappings then
      midiTriggerMode = 2
    elseif hasChordMappings and not hasColumnMappings then
      midiTriggerMode = 1
    end
    
    saveMidiTriggerMappings()
    updateScaleFilterState()
    currentTriggerPreset = name
    return true
  end
  return false
end

function deleteChordMapPreset(name)
  local folder = getChordMapsFolder()
  local filepath = folder .. "/" .. name .. ".txt"
  os.remove(filepath)
end

function loadBuiltInPreset_WhiteKeys7()
  midiTriggerColumnMappings = {}
  midiTriggerMappings = {}
  midiTriggerColumnMappings[36] = 1  -- C2 -> kolom 1
  midiTriggerColumnMappings[38] = 2  -- D2 -> kolom 2
  midiTriggerColumnMappings[40] = 3  -- E2 -> kolom 3
  midiTriggerColumnMappings[41] = 4  -- F2 -> kolom 4
  midiTriggerColumnMappings[43] = 5  -- G2 -> kolom 5
  midiTriggerColumnMappings[45] = 6  -- A2 -> kolom 6
  midiTriggerColumnMappings[47] = 7  -- B2 -> kolom 7
  midiTriggerMode = 2
  midiTriggerEnabled = true
  saveMidiTriggerMappings()
  updateScaleFilterState()
  currentTriggerPreset = "White Keys (C2-B2)"
end

function getChordMapPresets()
  local folder = getChordMapsFolder()
  local presets = {}
  local i = 0
  repeat
    local file = reaper.EnumerateFiles(folder, i)
    if file and file:match("%.txt$") then
      local presetName = (file:gsub("%.txt$", ""))
      table.insert(presets, presetName)
    end
    i = i + 1
  until not file
  table.sort(presets)
  return presets
end

function setScaleFilterMode(mode)
  scaleFilterMode = mode
  setValue("scaleFilterMode", tostring(mode))
  updateScaleFilterState()
end

-- Adds TK_Scale_Filter.jsfx to a track's Input FX chain.
-- Tries the path ReaPack installs to first (Effects/<index>/<category>/<file>),
-- which loads by path and so works even before REAPER has rescanned its JSFX
-- list; then the desc name; then the bare filename, so copies installed
-- manually elsewhere under Effects/ keep working.
function addScaleFilterToInputFX(track)
  local candidates = {
    "JS: TK Scripts/Midi/TK_ChordGun/TK_Scale_Filter.jsfx",
    "JS: TK Scale Filter & Remap",
    "JS: TK_Scale_Filter",
  }
  for _, name in ipairs(candidates) do
    local fxIndex = reaper.TrackFX_AddByName(track, name, true, -1000 - 0x1000000)
    if fxIndex >= 0 then return fxIndex end
  end
  return -1
end

function cycleScaleFilterMode()
  local nextMode = (scaleFilterMode + 1) % 3
  
  -- Check for JSFX if enabling Filter or Remap
  if nextMode > 0 then
    local track = reaper.GetSelectedTrack(0, 0)
    local jsfxFound = false
    
    if track then
      local inputFxCount = reaper.TrackFX_GetRecCount(track)
      for i = 0, inputFxCount - 1 do
        local retval, fxName = reaper.TrackFX_GetFXName(track, i + 0x1000000, "")
        if fxName and fxName:match("TK Scale Filter") then 
          jsfxFound = true 
          break 
        end
      end
    end
    
    if not jsfxFound then
      local result = reaper.ShowMessageBox("TK Scale Filter JSFX is required for Filter/Remap modes.\n\nIt was not found on the selected track's Input FX.\n\nAdd it now?", "Setup Required", 4)
      if result == 6 then -- Yes
        if not track then
           reaper.ShowMessageBox("Please select a track first!", "No Track Selected", 0)
           return
        end
        local fxIndex = addScaleFilterToInputFX(track)
        if fxIndex < 0 then
           reaper.ShowMessageBox("Could not add TK Scale Filter.", "Setup Failed", 0)
           return
        end
        -- Added successfully, proceed
      else
        -- User said No, cancel mode change
        return
      end
    end
  end

  scaleFilterMode = nextMode
  setScaleFilterMode(scaleFilterMode)
end

function getScaleFilterModeText()
  if scaleFilterMode == 0 then return "Off"
  elseif scaleFilterMode == 1 then return "Filter"
  else return "Remap"
  end
end


recognizedChord = ""
local chordInputNotes = {}
local lastInputIdx = nil

function updateChordInputTracking()

  if not reaper.MIDI_GetRecentInputEvent then return end
  
  local currentIdx = reaper.MIDI_GetRecentInputEvent(0)
  if not currentIdx then return end
  

  if lastInputIdx == nil then
    lastInputIdx = currentIdx
    chordInputNotes = {}
    return
  end
  
  if currentIdx == lastInputIdx then return end
  


  local eventsToProcess = {}
  local i = 0
  local maxIterations = 100
  
  repeat
    local eventIdx, eventBuf = reaper.MIDI_GetRecentInputEvent(i)
    if not eventIdx then break end
    if eventIdx <= lastInputIdx then break end
    
    table.insert(eventsToProcess, {idx = eventIdx, buf = eventBuf})
    
    i = i + 1
  until i >= maxIterations
  

  table.sort(eventsToProcess, function(a, b) return a.idx < b.idx end)
  

  for _, event in ipairs(eventsToProcess) do
    local eventBuf = event.buf
    if eventBuf and #eventBuf >= 3 then
      local msg1 = string.byte(eventBuf, 1)
      local msg2 = string.byte(eventBuf, 2)
      local msg3 = string.byte(eventBuf, 3)
      
      local status = msg1 & 0xF0
      local isNoteOn = (status == 0x90 and msg3 > 0)
      local isNoteOff = (status == 0x80) or (status == 0x90 and msg3 == 0)
      
      if isNoteOn then
        chordInputNotes[msg2] = true
      elseif isNoteOff then
        chordInputNotes[msg2] = nil
      end
    end
  end
  
  lastInputIdx = currentIdx
end

function getActiveExternalNotes()

  local notes = {}
  
  if midiTriggerEnabled and activeTriggerNote then
    for note, _ in pairs(activeTriggeredChordNotes) do
      table.insert(notes, note)
    end
    table.sort(notes)
    return notes
  end
  
  for note, _ in pairs(chordInputNotes) do

    local noteToAnalyze = note
    if scaleFilterMode == 2 and scalePattern then
      local noteInOctave = note % 12

      local whiteKeys = {0, 2, 4, 5, 7, 9, 11}
      local isWhiteKey = false
      local whiteKeyIndex = 0
      for i, wk in ipairs(whiteKeys) do
        if noteInOctave == wk then
          isWhiteKey = true
          whiteKeyIndex = i
          break
        end
      end
      

      if isWhiteKey then

        local scaleNotes = {}
        for i = 1, 12 do
          if scalePattern[i] then

            table.insert(scaleNotes, i - 1)
          end
        end
        

        if scaleNotes[whiteKeyIndex] then
          local octave = math.floor(note / 12)
          noteToAnalyze = scaleNotes[whiteKeyIndex] + (octave * 12)
        end
      end
    end
    table.insert(notes, noteToAnalyze)
  end
  table.sort(notes)
  return notes
end

function analyzeChord(midiNotes)
  if #midiNotes < 2 then return nil end

  local noteClassSet = {}
  local noteClasses = {}
  for _, note in ipairs(midiNotes) do
    local nc = note % 12
    if not noteClassSet[nc] then
      noteClassSet[nc] = true
      table.insert(noteClasses, nc)
    end
  end
  table.sort(noteClasses)
  if #noteClasses < 2 then return nil end

  local patterns = chordRecognitionPatterns
  if not patterns then return nil end

  local bestMatch, bestScore = nil, -math.huge
  local lowestPC = midiNotes[1] % 12

  for _, rootNote in ipairs(noteClasses) do
    local intervalSet = {}
    local intervalCount = 0
    for _, note in ipairs(noteClasses) do
      local iv = (note - rootNote + 12) % 12
      if not intervalSet[iv] then
        intervalSet[iv] = true
        intervalCount = intervalCount + 1
      end
    end

    for _, def in ipairs(patterns) do
      local pat = def.intervals
      local patSet = def.set
      local patSize = #pat

      local coreOK = intervalSet[0]
      if coreOK and patSet[3] then coreOK = intervalSet[3] end
      if coreOK and patSet[4] then coreOK = intervalSet[4] end
      if coreOK and patSet[11] and not patSet[10] then coreOK = intervalSet[11] end
      if coreOK and patSet[10] and not patSet[11] then coreOK = intervalSet[10] end
      if coreOK and patSet[6] and patSize <= 4 then coreOK = intervalSet[6] end

      if coreOK then
        local matched = 0
        for _, iv in ipairs(pat) do
          if intervalSet[iv] then matched = matched + 1 end
        end
        local missing = patSize - matched
        local extra = intervalCount - matched

        local maxMissing
        if patSize <= 3 then maxMissing = 0
        elseif patSize <= 4 then maxMissing = 1
        else maxMissing = 2 end

        if missing <= maxMissing and matched >= 2 then
          local score = matched - 1.0 * extra - 0.3 * missing + 0.05 * patSize
          if scalePattern and scalePattern[(rootNote % 12) + 1] then
            score = score + 0.5
          end
          if rootNote == lowestPC then
            score = score + 1.0
          end
          if missing == 0 and extra == 0 then
            score = score + 0.3
          end
          if score > bestScore then
            bestScore = score
            bestMatch = {root = rootNote, chord = def.display, code = def.code, bass = lowestPC}
          end
        end
      end
    end
  end

  return bestMatch
end

function getChordName(chordAnalysis)
  if not chordAnalysis then return "" end

  local function getNoteName(noteClass)
    local sharpNames = {"C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"}
    local flatNames = {"C", "Db", "D", "Eb", "E", "F", "Gb", "G", "Ab", "A", "Bb", "B"}
    if scalePattern then
      local hasFlats = scalePattern[2] or scalePattern[4] or scalePattern[9] or scalePattern[11]
      if hasFlats then
        return flatNames[noteClass + 1]
      end
    end
    return notes and notes[noteClass + 1] or sharpNames[noteClass + 1]
  end

  local chordName = getNoteName(chordAnalysis.root) .. (chordAnalysis.chord or "")
  if chordAnalysis.bass ~= chordAnalysis.root then
    chordName = chordName .. "/" .. getNoteName(chordAnalysis.bass)
  end
  return chordName
end

function updateChordRecognition()
  updateChordInputTracking()
  
  local activeNotes = getActiveExternalNotes()
  

  if #activeNotes == 0 then
    recognizedChord = ""
    return
  end
  
  if #activeNotes >= 2 then
    local chordAnalysis = analyzeChord(activeNotes)
    if chordAnalysis then
      local chordName = getChordName(chordAnalysis)
      if chordName and chordName ~= "" then
        recognizedChord = chordName
      else

        local noteNames = {}
        for _, note in ipairs(activeNotes) do
          table.insert(noteNames, notes[(note % 12) + 1])
        end
        recognizedChord = table.concat(noteNames, " ")
      end
    else

      local noteNames = {}
      for _, note in ipairs(activeNotes) do
        table.insert(noteNames, notes[(note % 12) + 1])
      end
      recognizedChord = table.concat(noteNames, " ")
    end
  elseif #activeNotes >= 1 then

    local noteNames = {}
    for _, note in ipairs(activeNotes) do
      table.insert(noteNames, notes[(note % 12) + 1])
    end
    recognizedChord = table.concat(noteNames, " ")
  end
end

local function setTableValue(key, value)
  local function copyArray(source)
    local out = {}
    if type(source) ~= "table" then
      return out
    end
    for i = 1, #source do
      out[i] = source[i]
    end
    return out
  end

  local function defaultForKey(tableKey)
    if tableKey == ConfigKeys.selectedChordTypes then return copyArray(defaultSelectedChordTypes) end
    if tableKey == ConfigKeys.chordInversionStates then return copyArray(defaultInversionStates) end
    if tableKey == ConfigKeys.scaleNoteNames then return copyArray(defaultScaleNoteNames) end
    if tableKey == ConfigKeys.scaleDegreeHeaders then return copyArray(defaultScaleDegreeHeaders) end
    if tableKey == ConfigKeys.notesThatArePlaying then return {} end
    return nil
  end

  local function expectedLengthForKey(tableKey, fallback)
    if tableKey == ConfigKeys.scaleNoteNames or tableKey == ConfigKeys.scaleDegreeHeaders then
      if type(scaleNotes) == "table" and #scaleNotes > 0 then
        return #scaleNotes
      end
    end
    if type(fallback) == "table" and #fallback > 0 then
      return #fallback
    end
    return nil
  end

  local function normalizeTable(tableKey, rawValue, fallback)
    local normalized = {}
    local expectedLength = expectedLengthForKey(tableKey, fallback)
    if expectedLength then
      for i = 1, expectedLength do
        local v = (type(rawValue) == "table") and rawValue[i] or nil
        if v == nil or v == "" then
          if type(fallback) == "table" then
            local fallbackValue = fallback[i]
            if fallbackValue == nil and #fallback > 0 then
              fallbackValue = fallback[((i - 1) % #fallback) + 1]
            end
            v = fallbackValue
          end
        end
        if v == nil then
          v = ""
        end
        normalized[i] = tostring(v)
      end
      return normalized
    end

    if type(rawValue) == "table" then
      for _, v in ipairs(rawValue) do
        if v ~= nil and v ~= "" then
          normalized[#normalized + 1] = tostring(v)
        end
      end
    end
    return normalized
  end

  local fallback = defaultForKey(key)
  local normalized = normalizeTable(key, value, fallback)
  reaper.SetProjExtState(Context.activeProjectIndex, Context.sectionName, key, table.concat(normalized, ","))
end

-- getTableValue's cache: per key the stored text it last parsed and the
-- table that came out. Every chord button asks for the selected chord types
-- several times a frame; parsing the same text again each time was a third
-- of a frame. A hit needs the same text and the same lengths (the scale's
-- note count and the default's size decide how long the table is).
cgTableCache = {}

-- readOnly: the caller only reads the result (the getters by index below),
-- so a cache hit may hand out the cached table itself, without a copy
local function getTableValue(key, defaultValue, readOnly)

  local valueExists, value = reaper.GetProjExtState(Context.activeProjectIndex, Context.sectionName, key)
  local nScale = type(scaleNotes) == "table" and #scaleNotes or 0
  local nDef = type(defaultValue) == "table" and #defaultValue or 0
  local hit = cgTableCache[key]
  if valueExists ~= 0 and hit and hit.raw == value and hit.nScale == nScale and hit.nDef == nDef then
    if readOnly then return hit.result end
    local out = {}
    for i = 1, #hit.result do out[i] = hit.result[i] end
    return out -- a copy: callers may change what they get
  end

  local function copyArray(source)
    local out = {}
    if type(source) ~= "table" then
      return out
    end
    for i = 1, #source do
      out[i] = source[i]
    end
    return out
  end

  local function expectedLengthForKey(tableKey, fallback)
    if tableKey == ConfigKeys.scaleNoteNames or tableKey == ConfigKeys.scaleDegreeHeaders then
      if type(scaleNotes) == "table" and #scaleNotes > 0 then
        return #scaleNotes
      end
    end
    if type(fallback) == "table" and #fallback > 0 then
      return #fallback
    end
    return nil
  end

  local function normalizeTable(tableKey, rawValue, fallback)
    local normalized = {}
    local expectedLength = expectedLengthForKey(tableKey, fallback)
    if expectedLength then
      for i = 1, expectedLength do
        local v = (type(rawValue) == "table") and rawValue[i] or nil
        if v == nil or v == "" then
          if type(fallback) == "table" then
            local fallbackValue = fallback[i]
            if fallbackValue == nil and #fallback > 0 then
              fallbackValue = fallback[((i - 1) % #fallback) + 1]
            end
            v = fallbackValue
          end
        end
        if v == nil then
          v = ""
        end
        normalized[i] = tostring(v)
      end
      return normalized
    end

    if type(rawValue) == "table" then
      for _, v in ipairs(rawValue) do
        if v ~= nil and v ~= "" then
          normalized[#normalized + 1] = tostring(v)
        end
      end
    end
    return normalized
  end

  if valueExists == 0 then
    local fallback = copyArray(defaultValue)
    setTableValue(key, fallback)
    return fallback
  end

  local parsed = getTableFromString(value)
  local fallback = copyArray(defaultValue)
  local normalized = normalizeTable(key, parsed, fallback)
  if table.concat(parsed, ",") ~= table.concat(normalized, ",") then
    setTableValue(key, normalized)
  else
    local keep = {}
    for i = 1, #normalized do keep[i] = normalized[i] end
    cgTableCache[key] = { raw = value, nScale = nScale, nDef = nDef, result = keep }
  end
  return normalized
end

--[[ ]]--

function getScaleTonicNote()
  return tonumber(getValue(ConfigKeys.scaleTonicNote, defaultScaleTonicNoteValue))
end

function setScaleTonicNote(arg)
  setValue(ConfigKeys.scaleTonicNote, arg)
  resetTransientState("scale")
end

--

function getScaleType()
  return tonumber(getValue(ConfigKeys.scaleType, defaultScaleTypeValue))
end

function setScaleType(arg)
  setValue(ConfigKeys.scaleType, arg)
  resetTransientState("scale")
end

--


function getScaleSystemIndex()
  local index = tonumber(reaper.GetExtState("TK_ChordGun", "scaleSystem"))
  if not index or index < 1 or index > #scaleSystems then
    return 1
  end
  return index
end

function setScaleSystemIndex(index)
  reaper.SetExtState("TK_ChordGun", "scaleSystem", tostring(index), true)
end

function getScaleWithinSystemIndex()
  local systemIndex = getScaleSystemIndex()
  local index = tonumber(reaper.GetExtState("TK_ChordGun", "scaleWithinSystem"))
  

  local system = scaleSystems[systemIndex]
  if not index or index < 1 or not system or index > #system.scales then
    return 1
  end
  return index
end

function setScaleWithinSystemIndex(index)
  reaper.SetExtState("TK_ChordGun", "scaleWithinSystem", tostring(index), true)
end


function getScaleIndexFromSystemIndices(systemIndex, scaleIndex)
  local flatIndex = 0
  for i = 1, systemIndex - 1 do
    flatIndex = flatIndex + #scaleSystems[i].scales
  end
  return flatIndex + scaleIndex
end


function getSystemIndicesFromScaleIndex(scaleIndex)
  local currentIndex = 0
  for systemIdx, system in ipairs(scaleSystems) do
    for scaleIdx, scale in ipairs(system.scales) do
      currentIndex = currentIndex + 1
      if currentIndex == scaleIndex then
        return systemIdx, scaleIdx
      end
    end
  end
  return 1, 1
end

--

function getScaleNotesText()
  return getValue(ConfigKeys.scaleNotesText, defaultScaleNotesTextValue)
end

function setScaleNotesText(arg)
  setValue(ConfigKeys.scaleNotesText, arg)
end

--

function getChordText()
  return getValue(ConfigKeys.chordText, defaultChordTextValue)
end

function setChordText(arg)
  setValue(ConfigKeys.chordText, arg)
end

--

function getChordInversionMin()
  return -8
end

--

function getChordInversionMax()
  return 8
end

--

function getSelectedScaleNote()
  return tonumber(getValue(ConfigKeys.selectedScaleNote, defaultSelectedScaleNote))
end

function setSelectedScaleNote(arg)
  setValue(ConfigKeys.selectedScaleNote, arg)
end

--

function getOctave()
  return tonumber(getValue(ConfigKeys.octave, defaultOctave))
end

function setOctave(arg)
  setValue(ConfigKeys.octave, arg)
end

--

function getOctaveMin()
  return -1
end

--

function getOctaveMax()
  return 8
end

--

function getSelectedChordTypes()

  return getTableValue(ConfigKeys.selectedChordTypes, defaultSelectedChordTypes)
end

function getSelectedChordType(index)

  local temp = getTableValue(ConfigKeys.selectedChordTypes, defaultSelectedChordTypes, true)
  if index < 1 or index > #temp then
    return 1
  end
  return tonumber(temp[index]) or 1
end

function setSelectedChordType(index, arg)

  if index < 1 then
    return
  end
  local temp = getSelectedChordTypes()
  if index > #temp then
    return
  end
  temp[index] = arg
  setTableValue(ConfigKeys.selectedChordTypes, temp)
end

--

function getScaleNoteNames()
  return getTableValue(ConfigKeys.scaleNoteNames, defaultScaleNoteNames)
end

function getScaleNoteName(index)
  local temp = getTableValue(ConfigKeys.scaleNoteNames, defaultScaleNoteNames, true)
  if index < 1 or index > #temp then
    return defaultScaleNoteNames[((index - 1) % #defaultScaleNoteNames) + 1]
  end
  return temp[index] or defaultScaleNoteNames[((index - 1) % #defaultScaleNoteNames) + 1]
end

function setScaleNoteName(index, arg)

  if index < 1 then
    return
  end
  local temp = getScaleNoteNames()
  if index > #temp then
    return
  end
  temp[index] = arg
  setTableValue(ConfigKeys.scaleNoteNames, temp)
end

--

function getScaleDegreeHeaders()
  return getTableValue(ConfigKeys.scaleDegreeHeaders, defaultScaleDegreeHeaders)
end

function getScaleDegreeHeader(index)
  local temp = getTableValue(ConfigKeys.scaleDegreeHeaders, defaultScaleDegreeHeaders, true)
  if index < 1 or index > #temp then
    return ""
  end
  return temp[index] or ""
end

function setScaleDegreeHeader(index, arg)

  if index < 1 then
    return
  end
  local temp = getScaleDegreeHeaders()
  if index > #temp then
    return
  end
  temp[index] = arg
  setTableValue(ConfigKeys.scaleDegreeHeaders, temp)
end

--

function getChordInversionStates()
  return getTableValue(ConfigKeys.chordInversionStates, defaultInversionStates)
end

function getChordInversionState(index)

  local temp = getTableValue(ConfigKeys.chordInversionStates, defaultInversionStates, true)
  local value = temp[index]
  if value == nil then
    return 0
  end
  return tonumber(value)
end

function setChordInversionState(index, arg)

  if index < 1 then
    return
  end
  local temp = getChordInversionStates()
  if index > #temp then
    return
  end
  temp[index] = arg
  setTableValue(ConfigKeys.chordInversionStates, temp)
end

--

function resetSelectedChordTypes()

  local numberOfSelectedChordTypes = 12

  for i = 1, numberOfSelectedChordTypes do
    setSelectedChordType(i, 1)
  end
end

function resetChordInversionStates()

  local numberOfChordInversionStates = 12

  for i = 1, numberOfChordInversionStates do
    setChordInversionState(i, 0)
  end
end

--

function getNotesThatArePlaying()
  local values = getTableValue(ConfigKeys.notesThatArePlaying, defaultNotesThatArePlaying)
  local notes = {}
  for _, v in ipairs(values) do
    local n = tonumber(v)
    if n then table.insert(notes, n) end
  end
  return notes
end

function setNotesThatArePlaying(arg)
  setTableValue(ConfigKeys.notesThatArePlaying, arg)
end

--

function getDockState()
  return getPersistentNumber(ConfigKeys.dockState, defaultDockState)
end

function setDockState(arg)
  setPersistentNumber(ConfigKeys.dockState, arg)
end

function windowShouldBeDocked()
  return getPersistentValue(ConfigKeys.windowShouldBeDocked) == tostring(true)
end

function setWindowShouldBeDocked(arg)
  setPersistentValue(ConfigKeys.windowShouldBeDocked, tostring(arg))
end

function getInterfaceXPosition()
  return getPersistentNumber(ConfigKeys.interfaceXPosition, defaultInterfaceXPosition())
end

function setInterfaceXPosition(arg)
  setPersistentNumber(ConfigKeys.interfaceXPosition, arg)
end

function getInterfaceYPosition()
  return getPersistentNumber(ConfigKeys.interfaceYPosition, defaultInterfaceYPosition())
end

function setInterfaceYPosition(arg)
  setPersistentNumber(ConfigKeys.interfaceYPosition, arg)
end

function getInterfaceWidth()
  return getPersistentNumber(ConfigKeys.interfaceWidth, baseWidth * defaultUiScale)
end

function setInterfaceWidth(arg)
  setPersistentNumber(ConfigKeys.interfaceWidth, arg)
end

function getInterfaceHeight()
  return getPersistentNumber(ConfigKeys.interfaceHeight, baseHeight * defaultUiScale)
end

function setInterfaceHeight(arg)
  setPersistentNumber(ConfigKeys.interfaceHeight, arg)
end


local noteLengthOptions = {
  {label = "Time Selection", qn = -1},
  {label = "Grid", qn = nil},
  {label = "1/32", qn = 0.125},
  {label = "1/16", qn = 0.25},
  {label = "1/8",  qn = 0.5},
  {label = "1/4",  qn = 1.0},
  {label = "1/2",  qn = 2.0},
  {label = "1 bar", qn = 4.0},
  {label = "2 bars", qn = 8.0},
  {label = "4 bars", qn = 16.0},
  {label = "8 bars", qn = 32.0}
}
noteLengthLabels = {}
for i, option in ipairs(noteLengthOptions) do
  noteLengthLabels[i] = option.label
end
local defaultNoteLengthIndex = 1

function getNoteLengthIndex()
  local index = getPersistentNumber(ConfigKeys.noteLengthIndex, defaultNoteLengthIndex) or defaultNoteLengthIndex
  if index < 1 then index = 1 end
  if index > #noteLengthOptions then index = #noteLengthOptions end
  return math.floor(index)
end

function setNoteLengthIndex(index)
  setPersistentNumber(ConfigKeys.noteLengthIndex, index)
end

-- Length (in beats) that a chord gets when it is added to an empty progression slot.
-- Same value set as the per-slot beats stepper, so a default can always be reached there too.
chordBeatsValues = {0.5, 1, 2, 4, 8}

function getDefaultChordBeats()
  local beats = getPersistentNumber(ConfigKeys.defaultChordBeats, 1) or 1
  for _, value in ipairs(chordBeatsValues) do
    if value == beats then return beats end
  end
  return 1
end

function setDefaultChordBeats(beats)
  setPersistentNumber(ConfigKeys.defaultChordBeats, beats)
end

Timer = {}
Timer.__index = Timer

function Timer:new(numberOfSeconds)

  local self = {}
  setmetatable(self, Timer)

  self.startingTime = reaper.time_precise()
  self.numberOfSeconds = numberOfSeconds
  self.timerIsStopped = true

  return self
end

function Timer:start()

	self.timerIsStopped = false
	self.startingTime = reaper.time_precise()
end

function Timer:stop()

	self.timerIsStopped = true
end

function Timer:timeHasElapsed()

	local currentTime = reaper.time_precise()

	if self.timerIsStopped then
		return false
	end

	if currentTime - self.startingTime > self.numberOfSeconds then
		return true
	else
		return false
	end
end

function Timer:timeHasNotElapsed()
	return not self:timeHasElapsed()
end
local workingDirectory = reaper.GetResourcePath() .. "/Scripts/TK Scripts/Midi/TK_ChordGun"

mouseButtonIsNotPressedDown = true

currentWidth = 0

scaleTonicNote = getScaleTonicNote()
scaleType = getScaleType()

guiShouldBeUpdated = false


scaleSystems = Data.scaleSystems
scales = Data.scales

local workingDirectory = reaper.GetResourcePath() .. "/Scripts/TK Scripts/Midi/TK_ChordGun"

notes = Data.notes
flatNotes = Data.flatNotes

function getScalePattern(scaleTonicNote, scale)

  local scalePatternString = scale['pattern']
  local scalePattern = {false,false,false,false,false,false,false,false,false,false,false}

  for i = 0, #scalePatternString - 1 do
    local note = getNotesIndex(scaleTonicNote+i)
    if scalePatternString:sub(i+1, i+1) == '1' then
      scalePattern[note] = true
    end
  end
  return scalePattern
end

function getNotesIndex(note) 
   return ((note - 1) % 12) + 1
end

function getNoteName(note)

  local noteName = getSharpNoteName(note)
  
  if not string.match(getScaleNotesText(), noteName) then
    return getFlatNoteName(note)
  else
    return noteName
  end
end

function getSharpNoteName(note)
  local notesIndex = getNotesIndex(note)
  return notes[notesIndex]
end

function getFlatNoteName(note)
  local notesIndex = getNotesIndex(note)
  return flatNotes[notesIndex]
end

function chordIsNotAlreadyIncluded(scaleChordsForRootNote, chordCode)

  for chordIndex, chord in ipairs(scaleChordsForRootNote) do
  
    if chord.code == chordCode then
      return false
    end
  end
  
  return true
end

function findChordByCode(chordCode)
  for chordIndex, chord in ipairs(chords) do
    if chord.code == chordCode then
      return chord, chordIndex
    end
  end
  return nil, nil
end

function resolveSlotChord(slot)
  if not slot then return nil end
  
  if slot.chordCode and slot.rootNote then
    local chord = findChordByCode(slot.chordCode)
    if chord then
      return chord, slot.rootNote
    end
  end
  
  if slot.scaleNoteIndex and slot.chordTypeIndex then
    if scaleChords[slot.scaleNoteIndex] and scaleChords[slot.scaleNoteIndex][slot.chordTypeIndex] then
      local chord = scaleChords[slot.scaleNoteIndex][slot.chordTypeIndex]
      local root = scaleNotes[slot.scaleNoteIndex]
      return chord, root
    end
  end
  
  return nil, nil
end

function isCurrentlyPlayingChordVisible()
  if not currentlyPlayingChord then return true end
  
  local playingRoot = currentlyPlayingChord.rootNote % 12
  
  for scaleNoteIndex = 1, #scaleNotes do
    if (scaleNotes[scaleNoteIndex] % 12) == playingRoot then
      if scaleChords[scaleNoteIndex] then
        for chordTypeIndex, chord in ipairs(scaleChords[scaleNoteIndex]) do
          if chord.code == currentlyPlayingChord.chordCode then
            return true
          end
        end
      end
    end
  end
  return false
end

function isCurrentlyPlayingChordInScale()
  if not currentlyPlayingChord then return true end
  
  local playingRoot = currentlyPlayingChord.rootNote % 12
  
  for chordIndex, chord in ipairs(chords) do
    if chord.code == currentlyPlayingChord.chordCode then
      return chordIsInScale(playingRoot, chordIndex)
    end
  end
  return false
end

function getCurrentlyPlayingChordDisplayName()
  if not currentlyPlayingChord then return nil end
  
  local rootIndex = ((currentlyPlayingChord.rootNote - 1) % 12) + 1
  local rootName = notes[rootIndex]
  
  if scaleNoteNames and #scaleNoteNames > 0 then
    for i = 1, #scaleNotes do
      if ((scaleNotes[i] - 1) % 12) == ((currentlyPlayingChord.rootNote - 1) % 12) then
        rootName = scaleNoteNames[i]
        break
      end
    end
  end
  
  for _, chord in ipairs(chords) do
    if chord.code == currentlyPlayingChord.chordCode then
      return rootName .. chord.display
    end
  end
  
  return rootName
end

function getNumberOfScaleChordsForScaleNoteIndex(scaleNoteIndex)

  local chordCount = 0
  local scaleChordsForRootNote = {}
  
  for chordIndex, chord in ipairs(chords) do
  
    if chordIsInScale(scaleNotes[scaleNoteIndex], chordIndex) then
      chordCount = chordCount + 1
      scaleChordsForRootNote[chordCount] = chord   
    end
  end

  return chordCount
end

function getScaleChordsForRootNote(rootNote)
  
  local chordCount = 0
  local scaleChordsForRootNote = {}
  local limit = getChordVisibilityLimit()
  
  for chordIndex, chord in ipairs(chords) do
    if chordIndex <= limit or (chordStyle.mode >= 3) then
        if chordIsInScale(rootNote, chordIndex) and chordStyle.match(chord.code) then
          chordCount = chordCount + 1
          scaleChordsForRootNote[chordCount] = chord   
        end
    end
  end

  if chordStyle.showAll then
    for chordIndex, chord in ipairs(chords) do
      if chordIndex <= limit or (chordStyle.mode >= 3) then
          if chordIsNotAlreadyIncluded(scaleChordsForRootNote, chord.code) and chordStyle.match(chord.code) then
            chordCount = chordCount + 1
            scaleChordsForRootNote[chordCount] = chord
          end
      end
    end
  end
  
  return scaleChordsForRootNote
end

function noteIsInScale(note)
  return scalePattern[getNotesIndex(note)]
end

function noteIsNotInScale(note)
  return not noteIsInScale(note)
end

function chordObjectIsInScale(rootNote, chord)
  local chordPattern = chord['pattern']
  for i = 0, #chordPattern do
    local note = getNotesIndex(rootNote+i)
    if chordPattern:sub(i+1, i+1) == '1' and noteIsNotInScale(note) then
      return false
    end
  end
  return true
end

function chordIsInScale(rootNote, chordIndex)

  local chord = chords[chordIndex]
  local chordPattern = chord['pattern']
  
  for i = 0, #chordPattern do
    local note = getNotesIndex(rootNote+i)
    if chordPattern:sub(i+1, i+1) == '1' and noteIsNotInScale(note) then
      return false
    end
  end
  
  return true
end

function noteIsInModalMixtureScale(note)

  local modalMixtureScaleType = 2
  local modalMixtureScalePattern = getScalePattern(getScaleTonicNote(), scales[modalMixtureScaleType])
  return modalMixtureScalePattern[getNotesIndex(note)]
end

function noteIsNotInModalMixtureScale(note)
  return not noteIsInModalMixtureScale(note)
end

function getChordIntervals(chord)

  local pattern = chord.pattern
  local stepIntervals = {}
  local cumulativeIntervals = {}
  local lastPosition = nil
  

  for i = 0, #pattern - 1 do
    if pattern:sub(i + 1, i + 1) == "1" then

      table.insert(cumulativeIntervals, i)
      

      if lastPosition ~= nil then
        table.insert(stepIntervals, i - lastPosition)
      end
      lastPosition = i
    end
  end
  

  if #stepIntervals > 0 then
    return table.concat(stepIntervals, "-"), table.concat(cumulativeIntervals, "-")
  end
  return nil, nil
end

function chordIsInModalMixtureScale(rootNote, chordIndex)

  local chord = chords[chordIndex]
  local chordPattern = chord['pattern']
  
  for i = 0, #chordPattern do
    local note = getNotesIndex(rootNote+i)
        
    if chordPattern:sub(i+1, i+1) == '1' and noteIsNotInModalMixtureScale(note) then
      return false
    end
  end
  
  return true
end
local workingDirectory = reaper.GetResourcePath() .. "/Scripts/TK Scripts/Midi/TK_ChordGun"

function updateScaleDegreeHeaders()


  local currentScale = scales[getScaleType()]
  local isCustomScale = currentScale.isCustom == true
  

  if isCustomScale then
    for i = 1, #scaleNotes do
      setScaleDegreeHeader(i, tostring(i))
    end
    return
  end
  

  local minorSymbols = {'i', 'ii', 'iii', 'iv', 'v', 'vi', 'vii'}
  local majorSymbols = {'I', 'II', 'III', 'IV', 'V', 'VI', 'VII'}
  local diminishedSymbol = 'o'
  local augmentedSymbol = '+'
  local sixthSymbol = '6'
  local seventhSymbol = '7'
  

  local semitoneToScaleDegree = {
    [0] = 1,
    [1] = 2,
    [2] = 2,
    [3] = 3,
    [4] = 3,
    [5] = 4,
    [6] = 5,
    [7] = 5,
    [8] = 6,
    [9] = 6,
    [10] = 7,
    [11] = 7
  }
  
  local tonicNote = getScaleTonicNote()
  
  for i = 1, #scaleNotes do
  
    local symbol = ""
    local chord = scaleChords[i] and scaleChords[i][1]
    if not chord then
      setScaleDegreeHeader(i, "")
      goto continue_degree
    end

    local noteOffset = (scaleNotes[i] - tonicNote) % 12
    local scaleDegree = semitoneToScaleDegree[noteOffset]
    
    if string.match(chord.code, "major") or chord.code == '7' then
      symbol = majorSymbols[scaleDegree]
    else
      symbol = minorSymbols[scaleDegree]
    end
    
    if (chord.code == 'aug') then
      symbol = symbol .. augmentedSymbol
    end

    if (chord.code == 'dim') then
      symbol = symbol .. diminishedSymbol
    end

    if string.match(chord.code, "6") then
      symbol = symbol .. sixthSymbol
    end
    
    if string.match(chord.code, "7") then
      symbol = symbol .. seventhSymbol
    end
        
    setScaleDegreeHeader(i, symbol)
    ::continue_degree::
  end
end

--[[

  setDrawColorToRed()
  gfx.setfont(1, "Arial")       <
  local degreeSymbolCharacter = 0x00B0  <
  gfx.drawchar(degreeSymbolCharacter)

]]--

local tolerance = 0.000001

function activeMidiEditor()
  return reaper.MIDIEditor_GetActive()
end
local function isValidMidiTake(take)
  if not take then
    return false, nil
  end
  if not reaper.ValidatePtr(take, "MediaItem_Take*") then
    return false, nil
  end
  if not reaper.TakeIsMIDI(take) then
    return false, nil
  end
  local item = reaper.GetMediaItemTake_Item(take)
  if not item then
    return false, nil
  end
  if not reaper.ValidatePtr(item, "MediaItem*") then
    return false, nil
  end
  return true, item
end

function activeTake()

  local editor = reaper.MIDIEditor_GetActive()
  if editor then
    local editorTake = reaper.MIDIEditor_GetTake(editor)
    if isValidMidiTake(editorTake) then
      return editorTake
    end
  end

  if lastActiveTake and isValidMidiTake(lastActiveTake) then
      local _, item = isValidMidiTake(lastActiveTake)
      if reaper.IsMediaItemSelected(item) then
          return lastActiveTake
      end
  else
      lastActiveTake = nil
  end

  local item = reaper.GetSelectedMediaItem(0, 0)
  if item then
    local take = reaper.GetActiveTake(item)
    if isValidMidiTake(take) then
      lastActiveTake = take
      return take
    end
  end

  return nil
end

function activeMediaItem()
  local take = activeTake()
  if take then
    return reaper.GetMediaItemTake_Item(take)
  end
  return nil
end

function activeTrack()
  local take = activeTake()
  if take then
    return reaper.GetMediaItemTake_Track(take)
  end
  return nil
end

function mediaItemStartPosition()
  local item = activeMediaItem()
  if item then
    return reaper.GetMediaItemInfo_Value(item, "D_POSITION")
  end
  return 0
end

function mediaItemStartPositionPPQ()
  local take = activeTake()
  if take then
    return reaper.MIDI_GetPPQPosFromProjTime(take, mediaItemStartPosition())
  end
  return 0
end

function mediaItemStartPositionQN()
  local take = activeTake()
  if take then
    return reaper.MIDI_GetProjQNFromPPQPos(take, mediaItemStartPositionPPQ())
  end
  return 0
end

local function mediaItemLength()
  local item = activeMediaItem()
  if item then
    return reaper.GetMediaItemInfo_Value(item, "D_LENGTH")
  end
  return 0
end

local function mediaItemEndPosition()
  return mediaItemStartPosition() + mediaItemLength()
end

local function cursorPosition()
  return reaper.GetCursorPosition()
end

local function loopStartPosition()

  local loopStartPosition, _ = reaper.GetSet_LoopTimeRange2(0, false, false, 0, 0, false)
  return loopStartPosition
end

local function loopEndPosition()

  local _, loopEndPosition = reaper.GetSet_LoopTimeRange2(0, false, false, 0, 0, false)
  return loopEndPosition
end

local function noteLengthOld()

  local noteLengthQN = getNoteLengthQN()
  local noteLengthPPQ = reaper.MIDI_GetPPQPosFromProjQN(activeTake(), noteLengthQN)
  return reaper.MIDI_GetProjTimeFromPPQPos(activeTake(), noteLengthPPQ)
end

local function noteLength()
  local index = getNoteLengthIndex()
  local option = noteLengthOptions[index]

  if option and option.qn == -1 then
      local startLoop, endLoop = reaper.GetSet_LoopTimeRange2(0, false, false, 0, 0, false)
      if startLoop ~= endLoop then
        return endLoop - startLoop
      end
      return gridUnitLength()
  end

  if option and option.qn then
      local take = activeTake()
      if take then
          local startPos = reaper.GetCursorPosition()
          local startPPQ = reaper.MIDI_GetPPQPosFromProjTime(take, startPos)
          local startQN_ = reaper.MIDI_GetProjQNFromPPQPos(take, startPPQ)
          local endQN_ = startQN_ + option.qn
          local endPPQ = reaper.MIDI_GetPPQPosFromProjQN(take, endQN_)
          local endTime = reaper.MIDI_GetProjTimeFromPPQPos(take, endPPQ)
          
          return endTime - startPos
      else
          local bpm = reaper.Master_GetTempo()
          return (60/bpm) * option.qn
      end
  end

  return gridUnitLength()
end


function notCurrentlyRecording()
  
  local activeProjectIndex = 0
  return reaper.GetPlayStateEx(activeProjectIndex) & 4 ~= 4
end

function setEditCursorPosition(arg)

  local activeProjectIndex = 0
  local moveView = false
  local seekPlay = false
  reaper.SetEditCurPos2(activeProjectIndex, arg, moveView, seekPlay)
end

local function moveEditCursorPosition(arg)

  local moveTimeSelection = false
  reaper.MoveEditCursor(arg, moveTimeSelection)
end

local function repeatIsNotOn()
  return reaper.GetSetRepeat(-1) == 0
end

local function loopIsActive()

  local nlOption = noteLengthOptions[getNoteLengthIndex()]
  if not (nlOption and nlOption.qn == -1) then
    return false
  end

  if loopStartPosition() < mediaItemStartPosition() and loopEndPosition() < mediaItemStartPosition() then
    return false
  end

  if loopStartPosition() > mediaItemEndPosition() and loopEndPosition() > mediaItemEndPosition() then
    return false
  end

  if loopStartPosition() == loopEndPosition() then
    return false
  else
    return true
  end
end

function moveCursor(keepNotesSelected, selectedChord)

  if keepNotesSelected then

    local noteEndPositionInProjTime = reaper.MIDI_GetProjTimeFromPPQPos(activeTake(), selectedChord.longestEndPosition)
    local noteLengthOfSelectedNote = noteEndPositionInProjTime-cursorPosition()

    if loopIsActive() and loopEndPosition() < mediaItemEndPosition() then

      if cursorPosition() + noteLengthOfSelectedNote >= loopEndPosition() - tolerance then

        if loopStartPosition() > mediaItemStartPosition() then
          setEditCursorPosition(loopStartPosition())
        else
          setEditCursorPosition(mediaItemStartPosition())
        end

      else
        
        moveEditCursorPosition(noteLengthOfSelectedNote)  
      end

    elseif loopIsActive() and mediaItemEndPosition() <= loopEndPosition() then 

      if cursorPosition() + noteLengthOfSelectedNote >= mediaItemEndPosition() - tolerance then

        if loopStartPosition() > mediaItemStartPosition() then
          setEditCursorPosition(loopStartPosition())
        else
          setEditCursorPosition(mediaItemStartPosition())
        end

      else
      
        moveEditCursorPosition(noteLengthOfSelectedNote)
      end

    elseif cursorPosition() + noteLengthOfSelectedNote >= mediaItemEndPosition() - tolerance then
      setEditCursorPosition(mediaItemStartPosition())
    else

      moveEditCursorPosition(noteLengthOfSelectedNote)
    end

  else

    if loopIsActive() and loopEndPosition() < mediaItemEndPosition() then

      if cursorPosition() + noteLength() >= loopEndPosition() - tolerance then

        if loopStartPosition() > mediaItemStartPosition() then
          setEditCursorPosition(loopStartPosition())
        else
          setEditCursorPosition(mediaItemStartPosition())
        end

      else
        moveEditCursorPosition(noteLength())
      end

    elseif loopIsActive() and mediaItemEndPosition() <= loopEndPosition() then 

      if cursorPosition() + noteLength() >= mediaItemEndPosition() - tolerance then

        if loopStartPosition() > mediaItemStartPosition() then
          setEditCursorPosition(loopStartPosition())
        else
          setEditCursorPosition(mediaItemStartPosition())
        end

      else
        moveEditCursorPosition(noteLength())
      end

    elseif cursorPosition() + noteLength() >= mediaItemEndPosition() - tolerance then
        setEditCursorPosition(mediaItemStartPosition())
    else

      moveEditCursorPosition(noteLength())
    end

  end

end

--

function getCursorPositionPPQ(take)
  take = take or activeTake()
  if take then
    return reaper.MIDI_GetPPQPosFromProjTime(take, cursorPosition())
  end
  return 0
end

local function getCursorPositionQN()
  local take = activeTake()
  if take then
    return reaper.MIDI_GetProjQNFromPPQPos(take, getCursorPositionPPQ(take))
  end
  return reaper.TimeMap2_timeToQN(0, cursorPosition())
end

function getNoteLengthQN()

  local option = noteLengthOptions[getNoteLengthIndex()] or noteLengthOptions[defaultNoteLengthIndex]
  local take = activeTake()


  if option and option.qn and option.qn ~= -1 then
    return option.qn
  end


  local editor = reaper.MIDIEditor_GetActive()
  local editorIsVisible = false
  if editor then
    if reaper.JS_Window_IsVisible then
      editorIsVisible = reaper.JS_Window_IsVisible(editor)
    else
      editorIsVisible = true
    end
  end
  if editorIsVisible and take and reaper.MIDIEditor_GetTake(editor) == take then
    local editorGrid = reaper.MIDI_GetGrid(take)
    if editorGrid and editorGrid > 0 then
      return editorGrid
    end
  end


  local _, projectDivision = reaper.GetSetProjectGrid(0, false)
  if projectDivision and projectDivision > 0 then
    return projectDivision * 4
  end


  if take then
    local takeGrid = reaper.MIDI_GetGrid(take)
    if takeGrid and takeGrid > 0 then
      return takeGrid
    end
  end


  return 1.0
end

function gridUnitLength()

  local take = activeTake()
  if not take then return 0 end

  local gridLengthQN = getNoteLengthQN()
  local mediaItemPlusGridLengthPPQ = reaper.MIDI_GetPPQPosFromProjQN(take, mediaItemStartPositionQN() + gridLengthQN)
  local mediaItemPlusGridLength = reaper.MIDI_GetProjTimeFromPPQPos(take, mediaItemPlusGridLengthPPQ)
  return mediaItemPlusGridLength - mediaItemStartPosition()
end

function getMidiEndPositionPPQ()
  local take = activeTake()
  if not take then return 0 end

  local startPosition = reaper.GetCursorPosition()
  local index = getNoteLengthIndex()
  local option = noteLengthOptions[index]
  
  local lengthTime
  
  if option and option.qn == -1 then
      local startLoop, endLoop = reaper.GetSet_LoopTimeRange2(0, false, false, 0, 0, false)
      if startLoop ~= endLoop then
          lengthTime = endLoop - startLoop
      else
          lengthTime = gridUnitLength()
      end
  elseif option and option.qn then
      local startPPQ = reaper.MIDI_GetPPQPosFromProjTime(take, startPosition)
      local startQN = reaper.MIDI_GetProjQNFromPPQPos(take, startPPQ)
      local endQN = startQN + option.qn
      local endPPQ = reaper.MIDI_GetPPQPosFromProjQN(take, endQN)
      local endTime = reaper.MIDI_GetProjTimeFromPPQPos(take, endPPQ)
      lengthTime = endTime - startPosition
  else
      lengthTime = gridUnitLength()
  end

  if not lengthTime or lengthTime <= 0 then
      local bpm = reaper.Master_GetTempo()
      if bpm and bpm > 0 then
          lengthTime = 60 / bpm
      else
          lengthTime = 0.5
      end
  end

  local endPositionPPQ = reaper.MIDI_GetPPQPosFromProjTime(take, startPosition + lengthTime)
  return endPositionPPQ
end

function deselectAllNotes()
  local take = activeTake()
  if not take then return end
  local selectAllNotes = false
  reaper.MIDI_SelectAll(take, selectAllNotes)
end

function getCurrentNoteChannel(channelArg)

  if channelArg ~= nil then
    return channelArg
  end

  if activeMidiEditor() == nil then
    return 0
  end

  return reaper.MIDIEditor_GetSetting_int(activeMidiEditor(), "default_note_chan")
end

function getCurrentVelocity()

  if currentSlotVelocityOverride and currentSlotVelocityOverride > 0 then
    return currentSlotVelocityOverride
  end

  if defaultVelocityValue and defaultVelocityValue > 0 then
    return defaultVelocityValue
  end

  if activeMidiEditor() == nil then
    return 96
  end

  return reaper.MIDIEditor_GetSetting_int(activeMidiEditor(), "default_note_vel")
end

function getNumberOfNotes()
  local take = activeTake()
  if not take then return 0 end
  local _, numberOfNotes = reaper.MIDI_CountEvts(take)
  return numberOfNotes
end

function deleteNote(noteIndex)
  local take = activeTake()
  if not take then return end
  reaper.MIDI_DeleteNote(take, noteIndex)
end

function thereAreNotesSelected()

  local take = activeTake()
  if not take then return false end

  local numberOfNotes = getNumberOfNotes()

  for noteIndex = 0, numberOfNotes-1 do

    local _, noteIsSelected = reaper.MIDI_GetNote(take, noteIndex)

    if noteIsSelected then
      return true
    end
  end

  return false
end

function halveGridSize()

  if activeTake() == nil then
    return
  end

  local gridSize = reaper.MIDI_GetGrid(activeTake())/4

  if gridSize <= 1/1024 then
    return
  end

  local activeProjectIndex = 0
  reaper.SetMIDIEditorGrid(activeProjectIndex, gridSize/2)
end

function doubleGridSize()

  if activeTake() == nil then
    return
  end

  local gridSize = reaper.MIDI_GetGrid(activeTake())/4

  if gridSize >= 1024 then
    return
  end

  local activeProjectIndex = 0
  reaper.SetMIDIEditorGrid(activeProjectIndex, gridSize*2)
end

--

function deleteExistingNotesInNextInsertionTimePeriod(keepNotesSelected, selectedChord)

  local insertionStartTime = cursorPosition()

  local insertionEndTime = nil
  
  if keepNotesSelected then
    insertionEndTime = reaper.MIDI_GetProjTimeFromPPQPos(activeTake(), selectedChord.longestEndPosition)
  else
    insertionEndTime = insertionStartTime + noteLength()
  end

  local numberOfNotes = getNumberOfNotes()

  for noteIndex = numberOfNotes-1, 0, -1 do

    local _, _, _, noteStartPositionPPQ = reaper.MIDI_GetNote(activeTake(), noteIndex)
    local noteStartTime = reaper.MIDI_GetProjTimeFromPPQPos(activeTake(), noteStartPositionPPQ)

    if noteStartTime + tolerance >= insertionStartTime and noteStartTime + tolerance <= insertionEndTime then
      deleteNote(noteIndex)
    end
  end
end
local workingDirectory = reaper.GetResourcePath() .. "/Scripts/TK Scripts/Midi/TK_ChordGun"

function applyArpPattern(notes)
    if not arpEnabled then return notes end
    
    local newNotes = {}
    for i, v in ipairs(notes) do table.insert(newNotes, v) end
    
    if arpMode == 1 then -- Up
        table.sort(newNotes)
    elseif arpMode == 2 then -- Down
        table.sort(newNotes, function(a,b) return a > b end)
    elseif arpMode == 3 then -- Up/Down
        table.sort(newNotes)
        local count = #newNotes
        if count > 2 then
            local downNotes = {}
            for i = count - 1, 2, -1 do
                table.insert(downNotes, newNotes[i])
            end
            for _, v in ipairs(downNotes) do
                table.insert(newNotes, v)
            end
        end
    elseif arpMode == 4 then -- Random
        for i = #newNotes, 2, -1 do
            local j = math.random(i)
            newNotes[i], newNotes[j] = newNotes[j], newNotes[i]
        end
    elseif arpMode == 5 then -- Down/Up
        table.sort(newNotes, function(a,b) return a > b end)
        local count = #newNotes
        if count > 2 then
            local upNotes = {}
            for i = count - 1, 2, -1 do
                table.insert(upNotes, newNotes[i])
            end
            for _, v in ipairs(upNotes) do
                table.insert(newNotes, v)
            end
        end
    end
    
    return newNotes
end

function getBestVoiceLeadingInversion(root, chordData, octave)
    if not lastPlayedNotes or #lastPlayedNotes == 0 then return 0 end
    
    local baseNotes = getChordNotesArray(root, chordData, octave, 0)
    local numNotes = #baseNotes
    if numNotes == 0 then return 0 end
    
    local maxInversions = numNotes - 1
    local bestInversion = 0
    local minDiff = 10000
    
    if voiceLeadingMode == 2 then
        local lastBass = math.min(table.unpack(lastPlayedNotes))
        
        local BASS_LOW_LIMIT = 36
        local BASS_HIGH_LIMIT = 67
        
        if lastBass <= BASS_LOW_LIMIT then
            voiceLeadingBassDirection = 1
        elseif lastBass >= BASS_HIGH_LIMIT then
            voiceLeadingBassDirection = -1
        end
        
        local hasZeroDiff = false
        local zeroDiffInversion = 0
        local candidates = {}
        
        for inv = 0, maxInversions do
            local candidateNotes = getChordNotesArray(root, chordData, octave, inv)
            local candidateBass = math.min(table.unpack(candidateNotes))
            local diff = math.abs(candidateBass - lastBass)
            local direction = candidateBass < lastBass and -1 or (candidateBass > lastBass and 1 or 0)
            
            if diff == 0 then
                hasZeroDiff = true
                zeroDiffInversion = inv
            else
                table.insert(candidates, {inv = inv, bass = candidateBass, diff = diff, dir = direction})
            end
        end
        
        local sameChord = hasZeroDiff and (lastPlayedNotes[1] == baseNotes[1] or 
                                            lastPlayedNotes[1] == baseNotes[2] or 
                                            lastPlayedNotes[1] == baseNotes[3])
        
        if sameChord then
            bestInversion = zeroDiffInversion
        else
            local bestCandidate = nil
            
            for _, c in ipairs(candidates) do
                if c.dir == voiceLeadingBassDirection then
                    if not bestCandidate or c.diff < bestCandidate.diff then
                        bestCandidate = c
                    end
                end
            end
            
            if not bestCandidate then
                for _, c in ipairs(candidates) do
                    if not bestCandidate or c.diff < bestCandidate.diff then
                        bestCandidate = c
                    end
                end
            end
            
            if bestCandidate then
                bestInversion = bestCandidate.inv
            elseif hasZeroDiff then
                bestInversion = zeroDiffInversion
            end
        end
    else
        local lastAvg = getAveragePitch(lastPlayedNotes)
        
        for inv = 0, maxInversions do
            local candidateNotes = getChordNotesArray(root, chordData, octave, inv)
            local avg = getAveragePitch(candidateNotes)
            local diff = math.abs(avg - lastAvg)
            
            if diff < minDiff then
                minDiff = diff
                bestInversion = inv
            end
        end
    end
    
    return bestInversion
end

playingNoteChannels = {}
usedNoteChannels = {}

function playMidiNote(midiNote, velocityOverride)

  local virtualKeyboardMode = 0
  local channel = getCurrentNoteChannel()
  
  if scaleFilterMode == 2 or midiTriggerEnabled then
    channel = 15
  end

  local noteOnCommand = 0x90 + channel
  local velocity = velocityOverride or getCurrentVelocity()

  reaper.StuffMIDIMessage(virtualKeyboardMode, noteOnCommand, midiNote, velocity)
  playingNoteChannels[midiNote] = channel
  usedNoteChannels[channel] = true
  registerInternalNoteEvent(midiNote, true)
  if cgNotePlayed then cgNotePlayed(channel) end -- the sound check (TK ChordGun only)
end

function stopAllNotesFromPlaying()

  local virtualKeyboardMode = 0
  local channels = {}

  for ch in pairs(usedNoteChannels) do
    channels[ch] = true
  end

  local currentChannel = getCurrentNoteChannel()
  if scaleFilterMode == 2 or midiTriggerEnabled then
    currentChannel = 15
  end
  channels[currentChannel] = true

  for channel in pairs(channels) do
    local noteOffCommand = 0x80 + channel
    for midiNote = 0, 127 do
      reaper.StuffMIDIMessage(virtualKeyboardMode, noteOffCommand, midiNote, 0)
    end
  end

  playingNoteChannels = {}
  usedNoteChannels = {}
  setNotesThatArePlaying({})

  -- Notes emitted by the engine live on the track chain, well out of reach of
  -- the note-offs above, so it needs telling separately.
  if seqUseEngine() then
    seqPanic()
  end

  if reaper.time_precise then
    suppressExternalMidiUntil = math.max(suppressExternalMidiUntil or 0, reaper.time_precise() + 0.05)
  end
end

function stopNoteFromPlaying(midiNote)

  local virtualKeyboardMode = 0
  local channel = playingNoteChannels[midiNote]

  if channel == nil then
    channel = getCurrentNoteChannel()
    if scaleFilterMode == 2 or midiTriggerEnabled then
      channel = 15
    end
  end

  local noteOffCommand = 0x80 + channel
  local velocity = 0

  reaper.StuffMIDIMessage(virtualKeyboardMode, noteOffCommand, midiNote, velocity)
  playingNoteChannels[midiNote] = nil
  registerInternalNoteEvent(midiNote, false)
end

function stopNotesFromPlaying()

  -- Was driven by notesThatArePlaying, which is only ever the last chord: a
  -- second chord overwrote the list without releasing the first, so notes that
  -- appeared only in the earlier chord never got a note-off at all. Live you
  -- might not notice, but a retrospective recording keeps the orphaned note-on
  -- and stretches that note to the end of the item.
  --
  -- playingNoteChannels is the actual record of what is sounding, and every
  -- caller here means "stop everything, then play the new thing" -- including
  -- the MIDI trigger release, which re-triggers still-held notes afterwards.
  local sounding = {}
  for midiNote in pairs(playingNoteChannels) do
    sounding[#sounding + 1] = midiNote
  end

  for i = 1, #sounding do
    stopNoteFromPlaying(sounding[i])
  end

  setNotesThatArePlaying({})
end
local workingDirectory = reaper.GetResourcePath() .. "/Scripts/TK Scripts/Midi/TK_ChordGun"

function applyInversion(chord, inversionOverride)
  
  local chordLength = #chord
  if chordLength == 0 then return chord end

  local selectedScaleNote = getSelectedScaleNote()
  local chordInversionValue
  
  if inversionOverride then
    chordInversionValue = inversionOverride
  else
    chordInversionValue = getChordInversionState(selectedScaleNote)
  end
  
  local chord_ = {}
  for i, v in ipairs(chord) do chord_[i] = v end
  
  local fullOctaves = math.floor(chordInversionValue / chordLength)
  local remainingInversions = chordInversionValue % chordLength
  
  if fullOctaves ~= 0 then
     for i = 1, #chord_ do
       chord_[i] = chord_[i] + (fullOctaves * 12)
     end
  end
  
  if remainingInversions > 0 then
    for i = 1, remainingInversions do
      local r = table.remove(chord_, 1)
      r = r + 12
      table.insert(chord_, #chord_ + 1, r )
    end
  elseif remainingInversions < 0 then
    for i = 1, math.abs(remainingInversions) do
      local r = table.remove(chord_)
      r = r - 12
      table.insert(chord_, 1, r)
    end
  end
    
  return chord_
end

function getChordNotesArray(root, chord, octave, inversionOverride)
  if not chord or not chord["pattern"] then return {} end
  
  local chordLength = 0
  local chordNotesArray = {}
  local chordPattern = chord["pattern"]
  for n = 0, #chordPattern-1 do
    if chordPattern:sub(n+1, n+1) == '1' then
      chordLength = chordLength + 1
      
      local noteValue = root + n + ((octave+1) * 12) - 1
      table.insert(chordNotesArray, noteValue)
    end
  end
  
  chordNotesArray = applyInversion(chordNotesArray, inversionOverride)
  
  local notesToDrop = {}
  if #chordNotesArray >= 2 and voicingState.drop2 then
    table.insert(notesToDrop, chordNotesArray[#chordNotesArray - 1])
  end
  if #chordNotesArray >= 3 and voicingState.drop3 then
    table.insert(notesToDrop, chordNotesArray[#chordNotesArray - 2])
  end
  
  for _, dropVal in ipairs(notesToDrop) do
    for i, noteVal in ipairs(chordNotesArray) do
      if noteVal == dropVal then
        chordNotesArray[i] = chordNotesArray[i] - 12
        break
      end
    end
  end
  
  if voicingState.bass1 == true then
    local bassNote = root + ((octave + 1 - 1) * 12) - 1
    table.insert(chordNotesArray, 1, bassNote)
  end
  if voicingState.bass2 == true then
    local bassNote = root + ((octave + 1 - 2) * 12) - 1
    table.insert(chordNotesArray, 1, bassNote)
  end
  
  if voicingState.fifthStack == true then
    local stackedNotes = {}
    for _, note in ipairs(chordNotesArray) do
      table.insert(stackedNotes, note)
      table.insert(stackedNotes, note + 7)
    end
    chordNotesArray = stackedNotes
  end
  
  local uniqueNotes = {}
  local seen = {}
  for _, v in ipairs(chordNotesArray) do
    if not seen[v] then
       table.insert(uniqueNotes, v)
       seen[v] = true
    end
  end
  chordNotesArray = uniqueNotes
  
  table.sort(chordNotesArray)
  
  return chordNotesArray
end
local workingDirectory = reaper.GetResourcePath() .. "/Scripts/TK Scripts/Midi/TK_ChordGun"

local function getArpDelaySeconds()
    if arpSpeedMode == "ms" then
        return arpSpeedMs / 1000.0
    else
        local qn = 0.5
        if arpGrid == "1/4" then qn = 1.0
        elseif arpGrid == "1/8" then qn = 0.5
        elseif arpGrid == "1/16" then qn = 0.25
        elseif arpGrid == "1/32" then qn = 0.125
        elseif arpGrid == "1/64" then qn = 0.0625
        end
        
        local bpm = reaper.Master_GetTempo()
        return (60.0 / bpm) * qn
    end
end

local function getArpOffsetPPQ()
    local take = activeTake()
    if not take then return 0 end
    
    local ppqPerBeat = reaper.MIDI_GetPPQPosFromProjQN(take, 1) - reaper.MIDI_GetPPQPosFromProjQN(take, 0)
    
    if arpSpeedMode == "ms" then
        local bpm = reaper.Master_GetTempo()
        return (arpSpeedMs / 1000.0) * (bpm / 60.0) * ppqPerBeat
    else
        local qn = 0.5
        if arpGrid == "1/4" then qn = 1.0
        elseif arpGrid == "1/8" then qn = 0.5
        elseif arpGrid == "1/16" then qn = 0.25
        elseif arpGrid == "1/32" then qn = 0.125
        elseif arpGrid == "1/64" then qn = 0.0625
        end
        
        return qn * ppqPerBeat
    end
end

function getStrumDelaySeconds()
    if strumSpeedMode == "grid" then
        local qn = 0.25
        if strumGrid == "1/8" then qn = 0.5
        elseif strumGrid == "1/16" then qn = 0.25
        elseif strumGrid == "1/32" then qn = 0.125
        elseif strumGrid == "1/64" then qn = 0.0625
        end
        local bpm = reaper.Master_GetTempo()
        return (60.0 / bpm) * qn
    else
        return strumDelayMs / 1000.0
    end
end

function getStrumOffsetPPQ(oneBeatInPPQ)
    if strumSpeedMode == "grid" then
        local qn = 0.25
        if strumGrid == "1/8" then qn = 0.5
        elseif strumGrid == "1/16" then qn = 0.25
        elseif strumGrid == "1/32" then qn = 0.125
        elseif strumGrid == "1/64" then qn = 0.0625
        end
        local off = qn * oneBeatInPPQ
        if off < 1 then off = 1 end
        return off
    else
        local bpm = reaper.Master_GetTempo()
        local off = (strumDelayMs / 1000.0) * (bpm / 60.0) * oneBeatInPPQ
        if off < 1 then off = 1 end
        return off
    end
end

function getStrumVelocity(baseVel, noteIndex, totalNotes)
    if not baseVel then baseVel = getCurrentVelocity() or 96 end
    if strumVelocityCurve == "off" or totalNotes <= 1 or strumVelocityAmount <= 0 then
        return baseVel
    end
    local t = (noteIndex - 1) / (totalNotes - 1)
    local factor = 0
    if strumVelocityCurve == "up" then
        factor = -1 + 2 * t
    elseif strumVelocityCurve == "down" then
        factor = 1 - 2 * t
    elseif strumVelocityCurve == "v" then
        factor = -1 + 4 * math.abs(t - 0.5)
    elseif strumVelocityCurve == "^" then
        factor = 1 - 4 * math.abs(t - 0.5)
    end
    local v = baseVel + math.floor(factor * (strumVelocityAmount / 2) + 0.5)
    if v < 1 then v = 1 end
    if v > 127 then v = 127 end
    return v
end

function insertMidiNote(note, keepNotesSelected, selectedChord, noteIndex, totalNotes)

  local take = activeTake()
  if not isValidMidiTake(take) then
    return false
  end

  local startPosition = getCursorPositionPPQ(take)
	

	if strumEnabled then
		local oneBeatInPPQ = reaper.MIDI_GetPPQPosFromProjQN(take, 1) - reaper.MIDI_GetPPQPosFromProjQN(take, 0)
		local strumOffsetPPQ = getStrumOffsetPPQ(oneBeatInPPQ)
		startPosition = startPosition + ((noteIndex - 1) * strumOffsetPPQ)
	elseif arpEnabled then
		local arpOffsetPPQ = getArpOffsetPPQ()
		startPosition = startPosition + ((noteIndex - 1) * arpOffsetPPQ)
	end

	local endPosition = nil
	local velocity = nil
	local channel = nil
	local muteState = nil
	
	if keepNotesSelected then

		local numberOfSelectedNotes = #selectedChord.selectedNotes

		if noteIndex > numberOfSelectedNotes then
			endPosition = selectedChord.selectedNotes[numberOfSelectedNotes].endPosition
			velocity = selectedChord.selectedNotes[numberOfSelectedNotes].velocity
			channel = selectedChord.selectedNotes[numberOfSelectedNotes].channel
			muteState = selectedChord.selectedNotes[numberOfSelectedNotes].muteState
		else
			endPosition = selectedChord.selectedNotes[noteIndex].endPosition
			velocity = selectedChord.selectedNotes[noteIndex].velocity
			channel = selectedChord.selectedNotes[noteIndex].channel
			muteState = selectedChord.selectedNotes[noteIndex].muteState
		end
		

		if strumEnabled then
			local oneBeatInPPQ = reaper.MIDI_GetPPQPosFromProjQN(take, 1) - reaper.MIDI_GetPPQPosFromProjQN(take, 0)
			local strumOffsetPPQ = getStrumOffsetPPQ(oneBeatInPPQ)
			endPosition = endPosition + ((noteIndex - 1) * strumOffsetPPQ)
		elseif arpEnabled then
			local arpOffsetPPQ = getArpOffsetPPQ()
			endPosition = endPosition + ((noteIndex - 1) * arpOffsetPPQ)
		end
		
	else
		endPosition = getMidiEndPositionPPQ()
		

		if strumEnabled then
			local t = activeTake()
			local oneBeatInPPQ = reaper.MIDI_GetPPQPosFromProjQN(t, 1) - reaper.MIDI_GetPPQPosFromProjQN(t, 0)
			local strumOffsetPPQ = getStrumOffsetPPQ(oneBeatInPPQ)
			endPosition = endPosition + ((noteIndex - 1) * strumOffsetPPQ)
		elseif arpEnabled then
			local arpOffsetPPQ = getArpOffsetPPQ()
			endPosition = endPosition + ((noteIndex - 1) * arpOffsetPPQ)
		end
		
		velocity = getCurrentVelocity()
		channel = getCurrentNoteChannel()
		muteState = false
	end

	local noSort = false

	if strumEnabled and totalNotes and totalNotes > 1 and velocity then
		velocity = getStrumVelocity(velocity, noteIndex, totalNotes)
	end

  return reaper.MIDI_InsertNote(take, keepNotesSelected, muteState, startPosition, endPosition, channel, note, velocity, noSort)
end
local workingDirectory = reaper.GetResourcePath() .. "/Scripts/TK Scripts/Midi/TK_ChordGun"

function playScaleChord(chordNotesArray, velocity)

  stopNotesFromPlaying()
  
  if strumEnabled then

    local delaySeconds = getStrumDelaySeconds()
    
    for noteIndex = 1, #chordNotesArray do
      local v = getStrumVelocity(velocity, noteIndex, #chordNotesArray)
      playMidiNote(chordNotesArray[noteIndex], v)
      

      if noteIndex < #chordNotesArray then
        local startTime = reaper.time_precise()
        local targetTime = startTime + delaySeconds
        

        while reaper.time_precise() < targetTime do

        end
      end
    end
  elseif arpEnabled then

    local delaySeconds = getArpDelaySeconds()
    
    for noteIndex = 1, #chordNotesArray do
      playMidiNote(chordNotesArray[noteIndex], velocity)
      

      if noteIndex < #chordNotesArray then
        local startTime = reaper.time_precise()
        local targetTime = startTime + delaySeconds
        

        while reaper.time_precise() < targetTime do

        end
      end
    end
  else

    for noteIndex = 1, #chordNotesArray do
      playMidiNote(chordNotesArray[noteIndex], velocity)
    end
  end

  setNotesThatArePlaying(chordNotesArray) 
end


function addChordToProgression(scaleNoteIndex, chordTypeIndex, chordText, targetSlotOverride, octave, inversion)
  local targetSlot = targetSlotOverride
  

  if not targetSlot then
    for i = 1, maxProgressionSlots do
      if not chordProgression[i] then
        targetSlot = i
        break
      end
    end
  end
  
  if targetSlot and targetSlot >= 1 and targetSlot <= maxProgressionSlots then
    local currentSlot = chordProgression[targetSlot] or {}

    -- a chord put in an empty slot past the loop end would never be heard:
    -- the loop end moves along (TK ChordGun only, Classic leaves it)
    if cgSlotsNeeded and not chordProgression[targetSlot] and targetSlot > progressionLength then
      progressionLength = targetSlot
    end
    
    local rootNote = scaleNotes[scaleNoteIndex]
    local chordData = scaleChords[scaleNoteIndex] and scaleChords[scaleNoteIndex][chordTypeIndex]
    local chordCode = chordData and chordData.code or nil
    
    chordProgression[targetSlot] = {
      scaleNoteIndex = scaleNoteIndex,
      chordTypeIndex = chordTypeIndex,
      text = chordText,
      beats = currentSlot.beats or getDefaultChordBeats(),
      repeats = currentSlot.repeats or 1,
      octave = octave or getOctave(),
      inversion = inversion,
      rootNote = rootNote,
      chordCode = chordCode
    }
  end
end

function playChordFromSlot(slotIndex)

  local slot = chordProgression[slotIndex]
  if not slot then return end
  
  local chordData, root = resolveSlotChord(slot)
  if not chordData or not root then return end

  currentlyPlayingChord = {
    rootNote = root,
    chordCode = chordData.code
  }

  stopAllNotesFromPlaying()

  currentSlotVelocityOverride = slot.velocity

  local octave = slot.octave or getOctave()
  
  local inversionOverride = slot.inversion
  if voiceLeadingEnabled then
     inversionOverride = getBestVoiceLeadingInversion(root, chordData, octave)
  end
  
  local notes = getChordNotesArray(root, chordData, octave, inversionOverride)
  if voiceLeadingEnabled then lastPlayedNotes = notes end
  
  notes = applyArpPattern(notes)
  

  if strumEnabled then
    local delaySeconds = getStrumDelaySeconds()
    local baseVel = getCurrentVelocity()
    for noteIndex = 1, #notes do
        local v = getStrumVelocity(baseVel, noteIndex, #notes)
        playMidiNote(notes[noteIndex], v)
        if noteIndex < #notes then
            local startTime = reaper.time_precise()
            local targetTime = startTime + delaySeconds
            while reaper.time_precise() < targetTime do end
        end
    end
  elseif arpEnabled then
    local delaySeconds = getArpDelaySeconds()
    for noteIndex = 1, #notes do
        playMidiNote(notes[noteIndex])
        if noteIndex < #notes then
            local startTime = reaper.time_precise()
            local targetTime = startTime + delaySeconds
            while reaper.time_precise() < targetTime do end
        end
    end
  else
      for noteIndex, note in ipairs(notes) do
        playMidiNote(note)
      end
  end
  
  setNotesThatArePlaying(notes)
  updateChordText(root, chordData, notes)
  currentSlotVelocityOverride = nil
end

function clearChordProgression()
  chordProgression = {}
  if cgSlotsNeeded and not cgLoopEndChosen then progressionLength = 8 end
  progressionPlaying = false
  currentProgressionIndex = 0
  resetTransientState("playback")
end

function applyDefaultChordBeatsToAllSlots()

  local beats = getDefaultChordBeats()

  for i = 1, maxProgressionSlots do
    if chordProgression[i] then
      chordProgression[i].beats = beats
    end
  end

  guiShouldBeUpdated = true
end

function removeChordFromProgression(index)

  if index > 0 and index <= maxProgressionSlots then
    chordProgression[index] = nil
    resetTransientState("playback")
  end
end

-- === Sequencer engine bridge ================================================
--
-- Progression playback normally runs from the defer loop, which decides when a
-- chord starts with about 33 ms of slack and then hands it to StuffMIDIMessage,
-- where it waits for the start of the next audio block. Together that is far
-- too loose to play against a grid. The JSFX engine takes the timing over: Lua
-- writes the whole progression into gmem and the audio thread emits the notes
-- on the exact sample.
--
-- Lua keeps every musical decision. A slot crosses over as a list of notes that
-- each carry their own velocity, onset and gate, so strum, arpeggios, velocity
-- curves and inversions are still produced by the code below -- the engine only
-- places what it is given.

function getTightEngineEnabled()
  return getPersistentNumber(ConfigKeys.tightEngine, 0) == 1
end

function setTightEngineEnabled(enabled)
  setPersistentNumber(ConfigKeys.tightEngine, enabled and 1 or 0)
end

function seqGetOwnerId()
  if seqOwnerId and seqOwnerId > 0 then return seqOwnerId end

  local saved = tonumber(reaper.GetExtState("TK_ChordGun", "seqOwnerId") or "")
  if not saved or saved <= 0 then
    saved = math.random(1, 100000000)
    reaper.SetExtState("TK_ChordGun", "seqOwnerId", tostring(saved), true)
  end

  seqOwnerId = saved
  return seqOwnerId
end

function seqGmemAttach()
  if not SeqEngine then return false end
  if not reaper.gmem_attach or not reaper.gmem_write then return false end
  if not reaper.gmem_attach(SeqEngine.gmem_name) then return false end
  return true
end

function seqTrackIsValid(track)
  if not track then return false end
  if reaper.ValidatePtr2 then
    return reaper.ValidatePtr2(0, track, "MediaTrack*")
  end
  return true
end

function seqFindEngineFx(track)
  if not seqTrackIsValid(track) or not reaper.TrackFX_GetCount then return -1 end

  for i = 0, reaper.TrackFX_GetCount(track) - 1 do
    local retval, fxName = reaper.TrackFX_GetFXName(track, i, "")
    if retval and fxName and fxName:lower():find("tk chordgun sequencer", 1, true) then
      return i
    end
  end

  return -1
end

-- Position 0 of the NORMAL chain, not the Input FX chain: the engine's MIDI
-- reaches the instrument by flowing down the chain, and normal track FX keep
-- running on a track that is not record-armed.
function seqAddEngineToTrack(track)
  if not SeqEngine or not seqTrackIsValid(track) then return -1 end
  if not reaper.TrackFX_AddByName then return -1 end
  if not SeqEngine.ensure_installed() then return -1 end

  local fx = seqFindEngineFx(track)

  if fx < 0 then
    local candidates = {
      SeqEngine.add_name,
      "JS: TK ChordGun Sequencer",
      "TK ChordGun Sequencer",
    }
    for _, name in ipairs(candidates) do
      fx = reaper.TrackFX_AddByName(track, name, false, -1000)
      if fx and fx >= 0 then break end
    end
  end

  if fx and fx >= 0 and reaper.TrackFX_SetParamNormalized then
    reaper.TrackFX_SetParamNormalized(track, fx, 0, seqGetOwnerId() / 100000000)
  end

  return fx or -1
end

-- Hands ownership back, so an engine left on a track the user moved away from
-- goes quiet instead of playing along.
function seqReleaseEngine(track)
  if not seqTrackIsValid(track) then return end

  local fx = seqFindEngineFx(track)
  if fx >= 0 and reaper.TrackFX_SetParamNormalized then
    reaper.TrackFX_SetParamNormalized(track, fx, 0, 0)
  end
end

function seqEnsureEngine()
  local track = reaper.GetSelectedTrack(0, 0)

  if track ~= seqEngineTrack then
    if seqTrackIsValid(seqEngineTrack) then
      seqReleaseEngine(seqEngineTrack)
    end
    seqEngineTrack = track
    if track then seqAddEngineToTrack(track) end
  end

  seqReplaceStaleEngine(seqEngineTrack)
  return seqEngineTrack
end

-- A JSFX already loaded on the track keeps running its old code when the
-- file on disk is rewritten (ensure_installed). Each instance (version 4 on)
-- shows its version as a parameter, "Engine Version"; an instance
-- without it, or with another number, is taken off the track and added again,
-- so it loads the current file. The shared gmem number (VER) could not tell
-- one instance from another: an old engine with the wrong slot layout kept
-- playing every fourth slot. Tried once per track per run; when REAPER still
-- runs the old code after that, the engine is marked stale and the
-- progression plays without Tight Timing (seqStart refuses) until a restart.
seqEngineSwapTried = {}
seqEngineStale = false

function seqEngineInstanceVersion(track, fx)
  if not reaper.TrackFX_GetNumParams or not reaper.TrackFX_GetParamName or not reaper.TrackFX_GetParam then
    return SeqEngine.version -- cannot tell: trust it, as before
  end
  local count = reaper.TrackFX_GetNumParams(track, fx) or 0
  for p = 0, count - 1 do
    local _, name = reaper.TrackFX_GetParamName(track, fx, p, "")
    if name and name:find("Engine Version", 1, true) then
      return math.floor((reaper.TrackFX_GetParam(track, fx, p) or 0) + 0.5)
    end
  end
  return 0
end

function seqReplaceStaleEngine(track)
  if not SeqEngine or not seqTrackIsValid(track) or not reaper.TrackFX_Delete then return end
  local fx = seqFindEngineFx(track)
  if fx < 0 then return end
  if seqEngineInstanceVersion(track, fx) == SeqEngine.version then
    seqEngineStale = false
    return
  end
  local key = tostring(track)
  if seqEngineSwapTried[key] then
    seqEngineStale = true
    return
  end
  seqEngineSwapTried[key] = true
  SeqEngine.ensure_installed()
  reaper.TrackFX_Delete(track, fx)
  if seqGmemAttach() then reaper.gmem_write(SeqEngine.GMEM.VER, 0) end
  fx = seqAddEngineToTrack(track)
  seqEngineStale = fx < 0 or seqEngineInstanceVersion(track, fx) ~= SeqEngine.version
  if seqEngineStale and not seqEngineStaleTold then
    seqEngineStaleTold = true
    reaper.ShowConsoleMsg("TK ChordGun: the Tight Timing engine on this track is an older version, "
      .. "and REAPER did not load the new one. Restart REAPER to load it; until then the "
      .. "progression plays without Tight Timing.\n")
  end
end

--[[ Rhythm: how the progression plays its chords, for Play and Insert.
  "full" is as always: the chord sounds for the whole slot. Every other
  rhythm is a short pattern (unit beats long) of hits, repeated from the
  slot's start and cut off at its end:
    { at, len, "chord" | "bass" }  in beats from the pattern's start
  A "bass" hit plays the Bass button's note (with Bass off, the root an
  octave down); the chord hits of such a pattern then leave that bass out.
  A slot shorter than its pattern plays in full. Gates stay a little under
  the next hit of the same notes, so a note-off and its next note-on never
  fall together. Classic has no button for it and stays on "full". ]]
progressionRhythm = "full"
CG_RHYTHM_PATTERNS = {
  half       = { unit = 2,     hits = { { 0, 1.9, "chord" } } },
  quarters   = { unit = 1,     hits = { { 0, 0.9, "chord" } } },
  eighths    = { unit = 0.5,   hits = { { 0, 0.45, "chord" } } },
  sixteenths = { unit = 0.25,  hits = { { 0, 0.22, "chord" } } },
  triplets   = { unit = 1 / 3, hits = { { 0, 0.3, "chord" } } },
  offbeat    = { unit = 1,     hits = { { 0.5, 0.5, "chord" } } },
  charleston = { unit = 2,     hits = { { 0, 1.4, "chord" }, { 1.5, 0.45, "chord" } } },
  tresillo   = { unit = 2,     hits = { { 0, 0.7, "chord" }, { 0.75, 0.7, "chord" }, { 1.5, 0.45, "chord" } } },
  bassoff    = { unit = 1,     hits = { { 0, 0.5, "bass" }, { 0.5, 0.5, "chord" } } },
  oompah     = { unit = 2,     hits = { { 0, 1, "bass" }, { 1, 1, "chord" } } },
  waltz      = { unit = 3,     hits = { { 0, 1, "bass" }, { 1, 0.9, "chord" }, { 2, 1, "chord" } } },
}
for _, pattern in pairs(CG_RHYTHM_PATTERNS) do
  for _, hit in ipairs(pattern.hits) do
    if hit[3] == "bass" then pattern.hasBass = true end
  end
end
-- the order of the card's click-through and of its menu (0 = separator)
CG_RHYTHMS = { "full", "half", "quarters", "eighths", "sixteenths", "triplets",
               "offbeat", "charleston", "tresillo", "bassoff", "oompah", "waltz" }
CG_RHYTHM_GROUPS = { "full", "half", "quarters", "eighths", "sixteenths", "triplets", 0,
                     "offbeat", "charleston", "tresillo", 0, "bassoff", "oompah", "waltz" }

function cgRhythmPattern()
  return CG_RHYTHM_PATTERNS[progressionRhythm]
end

function cgRhythmApplies(beats)
  local pattern = cgRhythmPattern()
  return pattern ~= nil and beats >= pattern.unit - 1e-6
end

-- A slot's chord for the rhythm: all its notes (as they play without a
-- rhythm), the notes without the Bass button's bass, and the bass alone.
function cgRhythmNotes(root, chordData, octave, inversion)
  local all = applyArpPattern(getChordNotesArray(root, chordData, octave, inversion))
  local pattern = cgRhythmPattern()
  if not pattern or not pattern.hasBass then return all, all, {} end
  local b1, b2 = voicingState.bass1, voicingState.bass2
  voicingState.bass1, voicingState.bass2 = false, false
  local upper = applyArpPattern(getChordNotesArray(root, chordData, octave, inversion))
  voicingState.bass1, voicingState.bass2 = b1, b2
  local bass
  if b2 then bass = root + ((octave - 1) * 12) - 1 else bass = root + (octave * 12) - 1 end
  return all, upper, { bass }
end

-- The hits of one pattern (with a rhythm) or of the whole slot (without):
-- { at, len, notes, bass } in beats, and the length they fill (unit or beats).
function cgRhythmHits(all, upper, bass, beats)
  if not cgRhythmApplies(beats) then return { { at = 0, len = beats, notes = all } }, beats end
  local pattern = cgRhythmPattern()
  local hits = {}
  for i, h in ipairs(pattern.hits) do
    local isBass = h[3] == "bass"
    local notes = isBass and bass or (pattern.hasBass and upper or all)
    hits[i] = { at = h[1], len = h[2], notes = notes, bass = isBass or nil }
  end
  return hits, pattern.unit
end

-- How many whole patterns fill a slot, or nil when it ends inside one.
function cgRhythmUnits(beats, unit)
  local units = math.floor(beats / unit + 0.5)
  if math.abs(units * unit - beats) < 1e-6 then return units end
  return nil
end

-- Every note of one repeat of a slot, in beats from its start:
-- { on, off, note, k, n, bass }. spread = strum/arp step in beats. The
-- pattern repeats over the slot; a hit past the slot's end is dropped, one
-- running past it is cut short.
function cgRhythmNoteList(all, upper, bass, beats, spread)
  local hits, unit = cgRhythmHits(all, upper, bass, beats)
  local units = (unit == beats) and 1 or math.ceil(beats / unit - 1e-6)
  local list = {}
  for u = 0, units - 1 do
    for _, hit in ipairs(hits) do
      local start = u * unit + hit.at
      if start < beats - 1e-6 then
        local off = math.min(start + hit.len, beats)
        for k, note in ipairs(hit.notes) do
          local on = start
          if not hit.bass then on = on + (spread or 0) * (k - 1) end
          if on >= off then on = off - 0.001 end
          list[#list + 1] = { on = on, off = off, note = note, k = k, n = #hit.notes, bass = hit.bass }
        end
      end
    end
  end
  return list, unit
end

-- Without Tight Timing the defer loop plays the rhythm from a list of
-- note-ons and note-offs per repeat (cgRD), fired as their time passes; no
-- busy-waiting for strum or arp.
cgRD = nil

function cgRhythmDeferLoad(index, t0)
  currentProgressionIndex = index
  local rd = { index = index, t0 = t0, rep = 0, repeats = 1, dur = 1, events = {}, ei = 1 }
  cgRD = rd
  local slot = chordProgression[index]
  if not slot then
    setNotesThatArePlaying({})
    return
  end
  rd.dur = slot.beats or 1
  rd.repeats = slot.repeats or 1
  local chordData, root = resolveSlotChord(slot)
  if not chordData or not root then return end

  currentlyPlayingChord = { rootNote = root, chordCode = chordData.code }
  if slot.scaleNoteIndex and slot.scaleNoteIndex <= #scaleNotes then
    setSelectedScaleNote(slot.scaleNoteIndex)
    if slot.chordTypeIndex then setSelectedChordType(slot.scaleNoteIndex, slot.chordTypeIndex) end
  end
  local all, upper, bass = cgRhythmNotes(root, chordData, slot.octave or getOctave(), slot.inversion)
  setNotesThatArePlaying(all)
  updateChordText(root, chordData, all)

  currentSlotVelocityOverride = slot.velocity
  local vel = getCurrentVelocity()
  currentSlotVelocityOverride = nil
  local bpm = reaper.Master_GetTempo()
  if not bpm or bpm <= 0 then bpm = 120 end
  local spread = 0
  if strumEnabled then spread = getStrumDelaySeconds() / (60 / bpm)
  elseif arpEnabled then spread = (arpSpeedMs / 1000.0) / (60 / bpm) end

  local list = cgRhythmNoteList(all, upper, bass, rd.dur, spread)
  for _, e in ipairs(list) do
    local v = vel
    if strumEnabled and not e.bass then v = getStrumVelocity(vel, e.k, e.n) end
    rd.events[#rd.events + 1] = { t = e.on, note = e.note, vel = v }
    rd.events[#rd.events + 1] = { t = e.off, note = e.note, off = true }
  end
  -- by time; at the same time a note-off goes before a note-on
  table.sort(rd.events, function(a, b)
    if a.t ~= b.t then return a.t < b.t end
    return (a.off and 1 or 0) > (b.off and 1 or 0)
  end)
end

function cgRhythmDeferUpdate()
  if not cgRD then
    cgRhythmDeferLoad(currentProgressionIndex >= 1 and currentProgressionIndex or 1, reaper.time_precise())
  end
  local now = reaper.time_precise()
  local bpm = reaper.Master_GetTempo()
  if not bpm or bpm <= 0 then bpm = 120 end
  local spb = 60 / bpm
  for _ = 1, 64 do
    local rd = cgRD
    while rd.ei <= #rd.events and rd.t0 + rd.events[rd.ei].t * spb <= now do
      local e = rd.events[rd.ei]
      if e.off then stopNoteFromPlaying(e.note) else playMidiNote(e.note, e.vel) end
      rd.ei = rd.ei + 1
    end
    local endT = rd.t0 + rd.dur * spb
    if now < endT then return end
    for i = rd.ei, #rd.events do
      if rd.events[i].off then stopNoteFromPlaying(rd.events[i].note) end
    end
    rd.rep = rd.rep + 1
    if rd.rep < rd.repeats then
      rd.t0, rd.ei = endT, 1
    else
      local nextIndex = rd.index + 1
      if nextIndex > (progressionLength or 8) then nextIndex = 1 end
      cgRhythmDeferLoad(nextIndex, endT)
    end
  end
end

-- Change the rhythm; while the defer loop plays, the slot that sounds starts
-- again in the new rhythm (the engine picks it up from its next write).
function cgSetRhythm(mode)
  if mode == progressionRhythm then return end
  progressionRhythm = mode
  if progressionPlaying and not seqPlaybackActive then
    stopNotesFromPlaying()
    local idx = currentProgressionIndex >= 1 and currentProgressionIndex or 1
    if mode == "full" then
      cgRD = nil
      currentProgressionRepeat = 0
      progressionLastBeatTime = reaper.time_precise()
      playProgressionChord(idx)
    else
      cgRhythmDeferLoad(idx, reaper.time_precise())
      cgRhythmDeferUpdate()
    end
  end
end

function seqNoteChannel()
  local channel = getCurrentNoteChannel()
  if scaleFilterMode == 2 or midiTriggerEnabled then
    channel = 15
  end
  return channel
end

function seqWriteProgression()
  if not seqGmemAttach() then return false end

  local G = SeqEngine.GMEM
  local slotCount = math.min(progressionLength or 8, G.MAX_SLOTS)
  if slotCount < 1 then slotCount = 1 end

  local bpm = reaper.Master_GetTempo()
  if not bpm or bpm <= 0 then bpm = 120 end
  local secondsPerBeat = 60.0 / bpm

  local savedOverride = currentSlotVelocityOverride

  for i = 1, slotCount do
    local base = G.SLOT_BASE + (i - 1) * G.SLOT_STRIDE
    local slot = chordProgression[i]

    -- An empty slot is a one-beat rest, the same length the defer loop gave it.
    local beats = 1
    local repeats = 1
    local noteCount = 0

    if slot then
      beats = slot.beats or getDefaultChordBeats()
      repeats = slot.repeats or 1

      local chordData, root = resolveSlotChord(slot)
      if chordData and root then
        local notes, upper, bass = cgRhythmNotes(root, chordData, slot.octave or getOctave(), slot.inversion)

        currentSlotVelocityOverride = slot.velocity
        local baseVelocity = getCurrentVelocity()

        -- Strum and arp are nothing but onsets. The defer loop used to busy-wait
        -- between the notes, freezing the UI thread; here the same spread is
        -- just an offset the engine schedules against.
        local spreadInBeats = 0
        if strumEnabled then
          spreadInBeats = getStrumDelaySeconds() / secondsPerBeat
        elseif arpEnabled then
          spreadInBeats = getArpDelaySeconds() / secondsPerBeat
        end

        -- Without a rhythm: one hit, every note releasing together at the
        -- slot end (as the old code held them until the next chord). With a
        -- rhythm the slot is written as one pattern repeated (beats / unit)
        -- x repeats times, so a pattern's hits fit in the slot's 12 notes.
        -- A slot that ends inside a pattern is written whole, cut at 12.
        local list, unit = cgRhythmNoteList(notes, upper, bass, beats, spreadInBeats)
        local units = (unit ~= beats) and cgRhythmUnits(beats, unit) or nil
        if units then
          repeats = repeats * units
          beats = unit
        end
        noteCount = 0
        for _, e in ipairs(list) do
          if noteCount < G.MAX_NOTES and e.on < beats then
            local gate = e.off - e.on
            if gate <= 0 then gate = 0.001 end

            local velocity = baseVelocity
            if strumEnabled and not e.bass then
              velocity = getStrumVelocity(baseVelocity, e.k, math.min(e.n, G.MAX_NOTES))
            end

            reaper.gmem_write(base + G.S_NOTE + noteCount, e.note)
            reaper.gmem_write(base + G.S_VEL + noteCount, velocity)
            reaper.gmem_write(base + G.S_ONSET + noteCount, e.on)
            reaper.gmem_write(base + G.S_GATE + noteCount, gate)
            noteCount = noteCount + 1
          end
        end

        currentSlotVelocityOverride = savedOverride
      end
    end

    reaper.gmem_write(base + G.S_BEATS, beats)
    reaper.gmem_write(base + G.S_REPEATS, repeats)
    reaper.gmem_write(base + G.S_NNOTES, noteCount)
  end

  reaper.gmem_write(G.NSLOTS, slotCount)
  -- 0 tells the engine to use the host tempo. That follows a tempo map at the
  -- playback position, where a BPM read here is only ever a snapshot.
  reaper.gmem_write(G.TEMPO, 0)
  reaper.gmem_write(G.CHAN, seqNoteChannel())
  reaper.gmem_write(G.ACTIVE, seqGetOwnerId())

  seqLastWriteTime = reaper.time_precise()
  return true
end

function seqPanic()
  if not seqGmemAttach() then return end
  seqPanicCounter = (seqPanicCounter or 0) + 1
  reaper.gmem_write(SeqEngine.GMEM.PANIC, seqPanicCounter)
end

function seqStart()
  if seqEngineStale then return false end -- old code on the track: see seqReplaceStaleEngine
  if not seqWriteProgression() then return false end

  local G = SeqEngine.GMEM
  seqRestartCounter = (seqRestartCounter or 0) + 1

  reaper.gmem_write(G.SYNC, syncPlayEnabled and 1 or 0)
  reaper.gmem_write(G.RESTART, seqRestartCounter)
  reaper.gmem_write(G.RUN, 1)

  return true
end

function seqStop()
  if not seqGmemAttach() then return end
  reaper.gmem_write(SeqEngine.GMEM.RUN, 0)
  seqPanic()
end

-- True while the engine is actually ticking. The heartbeat is the only honest
-- signal: the FX can be present but bypassed, offline, or on a track that got
-- deleted, and in all of those cases nothing would be heard.
function seqEngineIsAlive()
  if not seqGmemAttach() or not reaper.gmem_read then return false end

  local alive = reaper.gmem_read(SeqEngine.GMEM.ALIVE) or 0
  local now = reaper.time_precise()

  if alive ~= seqLastAlive then
    seqLastAlive = alive
    seqLastAliveTime = now
    return true
  end

  return (now - (seqLastAliveTime or 0)) < 1.0
end

function seqUseEngine()
  return SeqEngine ~= nil and getTightEngineEnabled() and reaper.gmem_attach ~= nil
end

-- The engine owns the clock now, so the defer loop only mirrors what it reports
-- back: which slot is sounding, for the highlight and the chord display.
function seqFollowEngine()
  if not seqGmemAttach() or not reaper.gmem_read then return end

  local G = SeqEngine.GMEM
  local step = math.floor(reaper.gmem_read(G.CURSTEP) or 0)

  -- Picks up edits made while it plays, without writing 800 gmem values a frame.
  local now = reaper.time_precise()
  if now - (seqLastWriteTime or 0) > 0.25 then
    seqWriteProgression()
  end

  if step < 1 or step == currentProgressionIndex then return end
  currentProgressionIndex = step

  local slot = chordProgression[step]
  if not slot then
    setNotesThatArePlaying({})
    return
  end

  local chordData, root = resolveSlotChord(slot)
  if not chordData or not root then return end

  currentlyPlayingChord = {
    rootNote = root,
    chordCode = chordData.code
  }

  if slot.scaleNoteIndex and slot.scaleNoteIndex <= #scaleNotes then
    setSelectedScaleNote(slot.scaleNoteIndex)
    if slot.chordTypeIndex then
      setSelectedChordType(slot.scaleNoteIndex, slot.chordTypeIndex)
    end
  end

  local notes = getChordNotesArray(root, chordData, slot.octave or getOctave(), slot.inversion)
  notes = applyArpPattern(notes)
  setNotesThatArePlaying(notes)
  updateChordText(root, chordData, notes)
end

function exportProgressionToTrack()

  local hasChords = false
  for i = 1, progressionLength do
    if chordProgression[i] then hasChords = true break end
  end
  
  if not hasChords then
    reaper.ShowMessageBox("Progression is empty.", "Error", 0)
    return
  end

  reaper.Undo_BeginBlock()
  
  local track = nil
  local numTracks = reaper.CountTracks(0)
  
  -- Search for existing "Chords" track
  for i = 0, numTracks - 1 do
    local t = reaper.GetTrack(0, i)
    local retval, name = reaper.GetSetMediaTrackInfo_String(t, "P_NAME", "", false)
    if name == "Chords" then
      track = t
      break
    end
  end
  
  if not track then
    -- Create new track at top
    reaper.InsertTrackAtIndex(0, true)
    track = reaper.GetTrack(0, 0)
    reaper.GetSetMediaTrackInfo_String(track, "P_NAME", "Chords", true)
    reaper.SetMediaTrackInfo_Value(track, "B_HEIGHTLOCK", 1)
  end

  reaper.Main_OnCommand(40297, 0) -- Unselect all tracks
  reaper.SetTrackSelected(track, true)
  
  local currentPos = reaper.GetCursorPosition()
  local currentQN = reaper.TimeMap2_timeToQN(0, currentPos)
  
  for i = 1, progressionLength do
    local slot = chordProgression[i]
    
    if slot then
      local beats = slot.beats or 1
      local repeats = slot.repeats or 1
      local totalBeats = beats * repeats
      
      local startSec = reaper.TimeMap2_QNToTime(0, currentQN)
      local endQN = currentQN + totalBeats
      local endSec = reaper.TimeMap2_QNToTime(0, endQN)
      local length = endSec - startSec
      

      local item = reaper.AddMediaItemToTrack(track)
      reaper.SetMediaItemPosition(item, startSec, false)
      reaper.SetMediaItemLength(item, length, false)
      

      reaper.GetSetMediaItemInfo_String(item, "P_NOTES", slot.text, true)    
      
      -- Enable "Stretch to fit" for text (IMGRESOURCEFLAGS 2)
      local retval, chunk = reaper.GetItemStateChunk(item, "", false)
      if retval then
        if chunk:match("IMGRESOURCEFLAGS") then
           chunk = chunk:gsub("IMGRESOURCEFLAGS %d+", "IMGRESOURCEFLAGS 2")
        else
           chunk = chunk:gsub(">$", "IMGRESOURCEFLAGS 2\n>")
        end
        reaper.SetItemStateChunk(item, chunk, false)
      end

      reaper.SetMediaItemInfo_Value(item, "I_CUSTOMCOLOR", reaper.ColorToNative(77, 166, 255)|0x1000000)
      reaper.SetMediaItemInfo_Value(item, "C_LOCK", 1)
      
      currentQN = endQN
    else

      currentQN = currentQN + 1
    end
  end
  
  reaper.UpdateArrange()
  reaper.Undo_EndBlock("Export Chords to Track", -1)
end

function exportProgressionToMarkers()

  local hasChords = false
  for i = 1, progressionLength do
    if chordProgression[i] then hasChords = true break end
  end
  
  if not hasChords then
    reaper.ShowMessageBox("Progression is empty.", "Error", 0)
    return
  end

  reaper.Undo_BeginBlock()
  
  local currentPos = reaper.GetCursorPosition()
  local currentQN = reaper.TimeMap2_timeToQN(0, currentPos)
  
  for i = 1, progressionLength do
    local slot = chordProgression[i]
    
    if slot then
      local beats = slot.beats or 1
      local repeats = slot.repeats or 1
      local totalBeats = beats * repeats
      
      local startSec = reaper.TimeMap2_QNToTime(0, currentQN)
      local endQN = currentQN + totalBeats
      local endSec = reaper.TimeMap2_QNToTime(0, endQN)
      

      reaper.AddProjectMarker(0, true, startSec, endSec, slot.text, -1)
      
      currentQN = endQN
    else
      currentQN = currentQN + 1
    end
  end
  
  reaper.UpdateArrange()
  reaper.Undo_EndBlock("Export Chords to Markers", -1)
end

function generateMelodyFromProgression()

  local hasChords = false
  for i = 1, progressionLength do
    if chordProgression[i] then hasChords = true break end
  end
  
  if not hasChords then
    reaper.ShowMessageBox("Progression is empty.", "Error", 0)
    return
  end

  -- 1. Try Last Touched Track
  local track = reaper.GetLastTouchedTrack()
  
  -- 2. If no last touched, try First Selected Track
  if not track then
      track = reaper.GetSelectedTrack(0, 0)
  end
  
  -- 3. If still no track, ask user confirmation
  if not track then
    local result = reaper.ShowMessageBox("No track selected.\n\nCreate a new track for the melody?", "Create Melody Track", 4)
    if result ~= 6 then -- 6 = Yes, 7 = No
        return 
    end
  end

  reaper.Undo_BeginBlock()
  
  -- If track is nil here, it means user clicked "Yes" to create a new one
  if not track then
    local numTracks = reaper.CountTracks(0)
    reaper.InsertTrackAtIndex(numTracks, true) -- Insert at end
    track = reaper.GetTrack(0, numTracks)
    reaper.GetSetMediaTrackInfo_String(track, "P_NAME", "Melody", true)
    
    reaper.Main_OnCommand(40297, 0) -- Unselect all
    reaper.SetTrackSelected(track, true)
    reaper.Main_OnCommand(40000, 0) -- Insert item if needed (handled later)
  end
  

  local totalBeats = 0
  for i = 1, progressionLength do
    local slot = chordProgression[i]
    if slot then
      totalBeats = totalBeats + (slot.beats * slot.repeats)
    else
      totalBeats = totalBeats + 1
    end
  end
  
  local startPos = reaper.GetCursorPosition()
  local startQN = reaper.TimeMap2_timeToQN(0, startPos)
  local endQN = startQN + totalBeats
  local endPos = reaper.TimeMap2_QNToTime(0, endQN)
  

  local item = reaper.CreateNewMIDIItemInProj(track, startPos, endPos, false)
  local take = nil
  if item and reaper.ValidatePtr(item, "MediaItem*") then
    take = reaper.GetActiveTake(item)
  end

  if not take then
    reaper.ShowMessageBox("Failed to create MIDI item.", "Error", 0)
    reaper.Undo_EndBlock("Generate Melody", -1)
    return
  end
  
  local currentQN = startQN
  local lastNote = -1
  local baseOctave = melodySettings.octave
  

  for i = 1, progressionLength do
    local slot = chordProgression[i]
    
    local chordData, root = resolveSlotChord(slot)
    if chordData and root then

      local allNotes = {}
      

      local chordNotes = getChordNotesArray(root, chordData, baseOctave)
      local chordNotesHigh = getChordNotesArray(root, chordData, baseOctave + 1)
      local safeNotes = {}
      for _, n in ipairs(chordNotes) do table.insert(safeNotes, n) end
      for _, n in ipairs(chordNotesHigh) do table.insert(safeNotes, n) end
      

      local riskyNotes = {}
      if melodySettings.useScaleNotes then
        for n = 1, #scaleNotes do

          local normalizedNote = scaleNotes[n] % 12
          local noteVal = normalizedNote + ((baseOctave + 1) * 12)
          table.insert(riskyNotes, noteVal)
          table.insert(riskyNotes, noteVal + 12)
        end
      end
      
      local slotDuration = slot.beats * slot.repeats
      local slotEndQN = currentQN + slotDuration
      

      while currentQN < slotEndQN - 0.01 do

        local r = math.random()
        local dur = 1.0
        
        if melodySettings.density == 1 then
          if r < 0.6 then dur = 1.0
          elseif r < 0.9 then dur = 2.0
          else dur = 0.5
          end
        elseif melodySettings.density == 3 then
          if r < 0.5 then dur = 0.5
          elseif r < 0.8 then dur = 0.25
          else dur = 1.0
          end
        else
          if r < 0.4 then dur = 0.5
          elseif r < 0.8 then dur = 1.0
          else dur = 2.0
          end
        end
        

        if currentQN + dur > slotEndQN then dur = slotEndQN - currentQN end
        

        local note
        

        local poolToUse = safeNotes
        if melodySettings.useScaleNotes and #riskyNotes > 0 then


           if math.random() < 0.3 then
              poolToUse = riskyNotes
           end
        end
        
        if lastNote == -1 then
          note = poolToUse[math.random(#poolToUse)]
        else

          local candidates = {}
          for _, n in ipairs(poolToUse) do
            if math.abs(n - lastNote) <= 7 then
              table.insert(candidates, n)
            end
          end
          
          if #candidates > 0 then
            note = candidates[math.random(#candidates)]
          else
            note = poolToUse[math.random(#poolToUse)]
          end
        end
        

        local startPPQ = reaper.MIDI_GetPPQPosFromProjQN(take, currentQN)
        local endPPQ = reaper.MIDI_GetPPQPosFromProjQN(take, currentQN + dur)
        local vel = math.random(85, 110)
        
        reaper.MIDI_InsertNote(take, false, false, startPPQ, endPPQ, 0, note, vel, true)
        
        lastNote = note
        currentQN = currentQN + dur
      end
    else

      currentQN = currentQN + 1
    end
  end
  
  reaper.MIDI_Sort(take)
  reaper.UpdateArrange()
  reaper.Undo_EndBlock("Generate Melody", -1)
end

function insertProgressionToMIDI()

  

  local take = activeTake()
  
  if not take then

    local track = reaper.GetSelectedTrack(0, 0)
    if track then

      local totalBeats = 0
      for i = 1, progressionLength do
        if chordProgression[i] then
          local beats = chordProgression[i].beats or 1
          local repeats = chordProgression[i].repeats or 1
          totalBeats = totalBeats + (beats * repeats)
        else
          totalBeats = totalBeats + 1
        end
      end
      
      if totalBeats == 0 then totalBeats = 4 end
      
      local startPos = reaper.GetCursorPosition()
      local startQN = reaper.TimeMap2_timeToQN(0, startPos)
      local endQN = startQN + totalBeats
      local endPos = reaper.TimeMap2_QNToTime(0, endQN)
      
      local item = reaper.CreateNewMIDIItemInProj(track, startPos, endPos, false)
      if item then
        reaper.SetMediaItemSelected(item, true)
        take = reaper.GetActiveTake(item)
      end
    end
  end

  if not take then
    reaper.ShowMessageBox("No active MIDI take found and no track selected.", "Error", 0)
    return
  end
  

  local hasChords = false
  for i = 1, progressionLength do
    if chordProgression[i] then
      hasChords = true
      break
    end
  end
  
  if not hasChords then
    reaper.ShowMessageBox("Progression is empty. Add some chords first!", "Error", 0)
    return
  end
  

  local startPPQ = getCursorPositionPPQ(take)
  local startQN = reaper.MIDI_GetProjQNFromPPQPos(take, startPPQ)
  local testPPQ = reaper.MIDI_GetPPQPosFromProjQN(take, startQN + 1.0)
  local oneBeatInPPQ = testPPQ - startPPQ
  
  local currentPPQ = startPPQ
  local channel = getCurrentNoteChannel()
  
  reaper.Undo_BeginBlock()
  reaper.MIDI_DisableSort(take)
  
  local totalNotesInserted = 0
  

  for slotIndex = 1, progressionLength do
    local slot = chordProgression[slotIndex]
    
    local chordData, root = resolveSlotChord(slot)
    if chordData and root then
      local octave = slot.octave or getOctave()      
      local inversionOverride = slot.inversion
      if voiceLeadingEnabled and not inversionOverride then
         inversionOverride = getBestVoiceLeadingInversion(root, chordData, octave)
      end
      
      local notes = getChordNotesArray(root, chordData, octave, inversionOverride)
      if voiceLeadingEnabled then lastPlayedNotes = notes end
      
      notes = applyArpPattern(notes)
      
      local beats = slot.beats or 1
      local repeats = slot.repeats or 1

      currentSlotVelocityOverride = slot.velocity
      local velocity = getCurrentVelocity()
      currentSlotVelocityOverride = nil

      if cgRhythmApplies(beats) then
        -- the rhythm's pattern over the slot (cgRhythmNoteList); strum and
        -- arp spread inside each chord hit
        local _, upper, bass = cgRhythmNotes(root, chordData, octave, inversionOverride)
        local spreadPPQ = 0
        if strumEnabled then spreadPPQ = getStrumOffsetPPQ(oneBeatInPPQ)
        elseif arpEnabled then spreadPPQ = getArpOffsetPPQ() end
        local list = cgRhythmNoteList(notes, upper, bass, beats, spreadPPQ / oneBeatInPPQ)
        for repeatIndex = 1, repeats do
          for _, e in ipairs(list) do
            local noteStartPPQ = currentPPQ + e.on * oneBeatInPPQ
            local noteEndPPQ = currentPPQ + e.off * oneBeatInPPQ
            local noteVel = velocity
            if strumEnabled and not e.bass and e.n > 1 then
              noteVel = getStrumVelocity(velocity, e.k, e.n)
            end
            if reaper.MIDI_InsertNote(take, false, false, noteStartPPQ, noteEndPPQ, channel, e.note, noteVel, true) then
              totalNotesInserted = totalNotesInserted + 1
            end
          end
          currentPPQ = currentPPQ + oneBeatInPPQ * beats
        end
      else
      for repeatIndex = 1, repeats do

        local noteDurationPPQ = oneBeatInPPQ * beats
        

        for noteIndex, note in ipairs(notes) do
          local noteStartPPQ = currentPPQ
          local noteEndPPQ = currentPPQ + noteDurationPPQ
          

          if strumEnabled then
            local strumOffsetPPQ = getStrumOffsetPPQ(oneBeatInPPQ)
            noteStartPPQ = noteStartPPQ + ((noteIndex - 1) * strumOffsetPPQ)
            noteEndPPQ = noteEndPPQ + ((noteIndex - 1) * strumOffsetPPQ)
          elseif arpEnabled then
            local arpOffsetPPQ = getArpOffsetPPQ()
            noteStartPPQ = noteStartPPQ + ((noteIndex - 1) * arpOffsetPPQ)
            noteEndPPQ = noteEndPPQ + ((noteIndex - 1) * arpOffsetPPQ)
          end
          
          local noteVel = velocity
          if strumEnabled and #notes > 1 then
            noteVel = getStrumVelocity(velocity, noteIndex, #notes)
          end
          local success = reaper.MIDI_InsertNote(take, false, false, noteStartPPQ, noteEndPPQ, channel, note, noteVel, true)
          if success then
            totalNotesInserted = totalNotesInserted + 1
          end
        end
        

        currentPPQ = currentPPQ + noteDurationPPQ
      end
      end
    else

      currentPPQ = currentPPQ + oneBeatInPPQ
    end
  end

  reaper.MIDI_Sort(take)
  reaper.Undo_EndBlock("Insert Chord Progression", -1)
  

  reaper.MarkProjectDirty(0)
  reaper.UpdateArrange()
  reaper.UpdateTimeline()
  
  local mediaItem = reaper.GetMediaItemTake_Item(take)
  if mediaItem then
    reaper.UpdateItemInProject(mediaItem)
  end
  

  if not activeMidiEditor() then
    reaper.Main_OnCommand(40289, 0)
  end
end


local presetFolder = reaper.GetResourcePath() .. "/Scripts/TK Scripts/Midi/TK_ChordGun/Presets/"

function ensurePresetFolderExists()

  local result = reaper.RecursiveCreateDirectory(presetFolder, 0)
  return result ~= 0
end

function saveProgressionPreset()
  ensurePresetFolderExists()
  

  local hasChords = false
  for i = 1, maxProgressionSlots do
    if chordProgression[i] then
      hasChords = true
      break
    end
  end
  
  if not hasChords then
    reaper.ShowMessageBox("Progression is empty. Nothing to save!", "Error", 0)
    return
  end
  

  local retval, presetName = reaper.GetUserInputs("Save Progression Preset", 1, "Preset Name:,extrawidth=100", "")
  if not retval or presetName == "" then return end
  

  presetName = presetName:gsub("[^%w%s%-_]", "")
  
  local filePath = presetFolder .. presetName .. ".txt"
  local file = io.open(filePath, "w")
  
  if not file then
    reaper.ShowMessageBox("Could not create preset file!", "Error", 0)
    return
  end
  


  for i = 1, maxProgressionSlots do
    if chordProgression[i] then
      local slot = chordProgression[i]
      local octave = slot.octave or ""
      local inversion = slot.inversion or ""
      local rootNote = slot.rootNote or ""
      local chordCode = slot.chordCode or ""
      local velocity = slot.velocity or ""
      file:write(slot.scaleNoteIndex .. "," .. slot.chordTypeIndex .. "," .. slot.text .. "," .. slot.beats .. "," .. slot.repeats .. "," .. octave .. "," .. inversion .. "," .. rootNote .. "," .. chordCode .. "," .. velocity .. "\n")
    else
      file:write("\n")
    end
  end
  

  file:write("LENGTH:" .. progressionLength .. "\n")
  

  file:write("SCALE:" .. getScaleTonicNote() .. "," .. getScaleType() .. "\n")
  
  file:close()
  reaper.ShowMessageBox("Preset '" .. presetName .. "' saved!", "Success", 0)
end

function getAvailablePresets()
  ensurePresetFolderExists()
  
  local presets = {}
  local i = 0
  
  repeat
    local file = reaper.EnumerateFiles(presetFolder, i)
    if file and file:match("%.txt$") then
      local presetName = file:gsub("%.txt$", "")
      table.insert(presets, presetName)
    end
    i = i + 1
  until not file
  
  return presets
end

function loadProgressionPreset(presetName)
  local filePath = presetFolder .. presetName .. ".txt"
  local file = io.open(filePath, "r")
  
  if not file then
    reaper.ShowMessageBox("Could not open preset file!", "Error", 0)
    return
  end
  

  chordProgression = {}

  local lines = {}
  for line in file:lines() do lines[#lines + 1] = line end

  -- TK ChordGun goes to 16 slots for a preset that needs them
  if cgSlotsNeeded then
    local needed, slotLines = 0, 0
    for _, line in ipairs(lines) do
      local length = tonumber(line:match("^LENGTH:(%d+)"))
      if length then
        needed = math.max(needed, length)
      elseif not line:match("^SCALE:") then
        slotLines = slotLines + 1
        if line ~= "" then needed = math.max(needed, slotLines) end
      end
    end
    cgSlotsNeeded(needed)
  end

  local slotIndex = 1
  for _, line in ipairs(lines) do
    if line:match("^LENGTH:") then

      local length = tonumber(line:match("LENGTH:(%d+)"))
      if length then
        progressionLength = math.max(1, math.min(length, maxProgressionSlots))
        cgLoopEndChosen = progressionLength ~= 8
      end
    elseif line:match("^SCALE:") then

      local tonic, scaleTypeIdx = line:match("SCALE:(%d+),(%d+)")
      if tonic and scaleTypeIdx then
        local newTonic = tonumber(tonic)
        local newType = tonumber(scaleTypeIdx)
        

        setScaleTonicNote(newTonic)
        setScaleType(newType)
        

        local sysIdx, subIdx = getSystemIndicesFromScaleIndex(newType)
        setScaleSystemIndex(sysIdx)
        setScaleWithinSystemIndex(subIdx)
        

        setSelectedScaleNote(1)
        setChordText("")
        resetSelectedChordTypes()
        resetChordInversionStates()
        updateScaleData()
        updateScaleDegreeHeaders()
        

        guiShouldBeUpdated = true
      end
    elseif line ~= "" and slotIndex <= maxProgressionSlots then

      local scaleNoteIndex, chordTypeIndex, text, beats, repeats, octave, inversion, rootNote, chordCode, velocity = line:match("(%d+),(%d+),([^,]+),([%d%.]+),(%d+),?([^,]*),?([^,]*),?([^,]*),?([^,]*),?([^,]*)")
      if scaleNoteIndex then
        local parsedScaleNoteIndex = tonumber(scaleNoteIndex) or 1
        local parsedChordTypeIndex = tonumber(chordTypeIndex) or 1
        local maxScaleNotes = (scaleNotes and #scaleNotes > 0) and #scaleNotes or 1
        if parsedScaleNoteIndex < 1 then parsedScaleNoteIndex = 1 end
        if parsedScaleNoteIndex > maxScaleNotes then parsedScaleNoteIndex = maxScaleNotes end
        local maxChordTypes = 1
        if scaleChords and scaleChords[parsedScaleNoteIndex] and #scaleChords[parsedScaleNoteIndex] > 0 then
          maxChordTypes = #scaleChords[parsedScaleNoteIndex]
        end
        if parsedChordTypeIndex < 1 then parsedChordTypeIndex = 1 end
        if parsedChordTypeIndex > maxChordTypes then parsedChordTypeIndex = maxChordTypes end
        chordProgression[slotIndex] = {
          scaleNoteIndex = parsedScaleNoteIndex,
          chordTypeIndex = parsedChordTypeIndex,
          text = text,
          beats = tonumber(beats),
          repeats = tonumber(repeats),
          octave = tonumber(octave),
          inversion = tonumber(inversion),
          rootNote = rootNote ~= "" and tonumber(rootNote) or nil,
          chordCode = chordCode ~= "" and chordCode or nil,
          velocity = (velocity and velocity ~= "") and tonumber(velocity) or nil
        }
      end
      slotIndex = slotIndex + 1
    else

      slotIndex = slotIndex + 1
    end
  end
  
  file:close()
end

function showLoadPresetMenu()
  local presets = getAvailablePresets()
  
  if #presets == 0 then
    reaper.ShowMessageBox("No presets found!", "Info", 0)
    return
  end
  

  local menuStr = ""
  

  for i, preset in ipairs(presets) do
    menuStr = menuStr .. preset .. "|"
  end
  

  menuStr = menuStr .. ">Delete preset|"
  for i, preset in ipairs(presets) do
    menuStr = menuStr .. preset
    if i < #presets then
      menuStr = menuStr .. "|"
    end
  end
  
  cgShowMenu(menuStr, function(result)

    if result > 0 and result <= #presets then

      loadProgressionPreset(presets[result])
    elseif result > #presets then

      local deleteIndex = result - #presets
      if deleteIndex > 0 and deleteIndex <= #presets then
        local presetName = presets[deleteIndex]


        local confirm = reaper.ShowMessageBox("Delete preset '" .. presetName .. "'?", "Confirm Delete", 4)
        if confirm == 6 then
          local filePath = presetFolder .. presetName .. ".txt"
          local success = os.remove(filePath)
          if success then
            reaper.ShowMessageBox("Preset '" .. presetName .. "' deleted!", "Success", 0)
          else
            reaper.ShowMessageBox("Could not delete preset!", "Error", 0)
          end
        end
      end
    end
  end)
end

function showDeletePresetMenu()

  showLoadPresetMenu()
end

function applyProgressionTemplate(template)
  chordProgression = {}
  if cgSlotsNeeded then cgSlotsNeeded(#template.chords) end
  local numNotes = #scaleNotes
  
  for i, degree in ipairs(template.chords) do
    if i > maxProgressionSlots then break end
    
    local actualDegree = degree
    if actualDegree > numNotes then
      actualDegree = ((actualDegree - 1) % numNotes) + 1
    end
    
    if scaleNotes[actualDegree] then
      local chordTypeIndex = getSelectedChordType(actualDegree) or 1
      local chordData = scaleChords[actualDegree][chordTypeIndex]
      if chordData then
        local text = getScaleNoteName(actualDegree) .. chordData['display']
        local rootNote = scaleNotes[actualDegree]
        chordProgression[i] = {
          scaleNoteIndex = actualDegree,
          chordTypeIndex = chordTypeIndex,
          text = text,
          beats = getDefaultChordBeats(),
          repeats = 1,
          octave = getOctave(),
          inversion = getChordInversionState(actualDegree),
          rootNote = rootNote,
          chordCode = chordData.code
        }
      end
    end
  end
  
  progressionLength = math.min(#template.chords, maxProgressionSlots)
  cgLoopEndChosen = progressionLength ~= 8
  guiShouldBeUpdated = true
end

function showTemplatesMenu()
  local templates = Data.progressionTemplates
  if not templates or #templates == 0 then return end
  
  local numNotes = #scaleNotes
  local menuStr = ""
  local menuItems = {}
  
  for catIdx, category in ipairs(templates) do
    local catAvailable = numNotes >= (category.minNotes or 7)
    
    if catAvailable then
      menuStr = menuStr .. ">" .. category.name .. "|"
      
      for progIdx, prog in ipairs(category.progressions) do
        menuStr = menuStr .. prog.name
        table.insert(menuItems, {catIdx = catIdx, progIdx = progIdx})
        menuStr = menuStr .. "|"
      end
      menuStr = menuStr .. "<"
    else
      menuStr = menuStr .. "#" .. category.name .. " (min " .. category.minNotes .. " notes)"
      -- a grey item still takes a number, so keep menuItems in step with it
      -- (without this a 5-note scale opened the template two places further on)
      table.insert(menuItems, false)
    end
    menuStr = menuStr .. "|"
  end
  
  cgShowMenu(menuStr, function(result)
    if result > 0 and menuItems[result] then
      local item = menuItems[result]
      local template = templates[item.catIdx].progressions[item.progIdx]
      applyProgressionTemplate(template)
    end
  end)
end

function randomizeProgression()
  -- Define weights for scale degrees (1-7)
  -- 1=I, 2=ii, 3=iii, 4=IV, 5=V, 6=vi, 7=vii
  -- Pop weights: I, IV, V, vi are most common.
  local weights = {
    {degree=1, weight=25}, -- Tonic
    {degree=4, weight=20}, -- Subdominant
    {degree=5, weight=20}, -- Dominant
    {degree=6, weight=20}, -- Submediant (relative minor)
    {degree=2, weight=10}, -- Supertonic
    {degree=3, weight=5},  -- Mediant
    {degree=7, weight=5}   -- Leading tone
  }
  
  -- Calculate total weight
  local totalWeight = 0
  for _, item in ipairs(weights) do
    totalWeight = totalWeight + item.weight
  end
  
  local filledAny = false
  
  -- Fill empty slots up to progressionLength
  for i = 1, progressionLength do
    local forceTonic = (i == 1 and randomizeStartWithTonic)
    
    if not chordProgression[i] or forceTonic then
      -- Pick random degree based on weight
      local selectedDegree = 1
      
      if forceTonic then
        selectedDegree = 1
      else
        local rnd = math.random(1, totalWeight)
        local currentWeight = 0
        
        for _, item in ipairs(weights) do
          currentWeight = currentWeight + item.weight
          if rnd <= currentWeight then
            selectedDegree = item.degree
            break
          end
        end
      end
      
      -- Ensure degree exists in current scale (some scales have fewer notes)
      if scaleNotes[selectedDegree] then
        -- Add chord (default chord type index 1)
        local chordTypeIndex = 1
        if randomizeUseSelectedChords then
            chordTypeIndex = getSelectedChordType(selectedDegree)
        end
        local chordData = scaleChords[selectedDegree][chordTypeIndex]
        if chordData then
           local text = getScaleNoteName(selectedDegree) .. chordData['display']
           addChordToProgression(selectedDegree, chordTypeIndex, text, i, getOctave(), getChordInversionState(selectedDegree))
           filledAny = true
        end
      end
    end
  end
  
  if filledAny then
    guiShouldBeUpdated = true
  end
end

function playProgressionChord(index)
  if index < 1 or index > #chordProgression then return end
  
  local slot = chordProgression[index]
  if not slot then return end
  
  local chordData, root = resolveSlotChord(slot)
  if not chordData or not root then return end
  
  currentlyPlayingChord = {
    rootNote = root,
    chordCode = chordData.code
  }
  
  if slot.scaleNoteIndex and slot.scaleNoteIndex <= #scaleNotes then
    lastPlayedScaleDegree = slot.scaleNoteIndex
    setSelectedScaleNote(slot.scaleNoteIndex)
    if slot.chordTypeIndex then
      setSelectedChordType(slot.scaleNoteIndex, slot.chordTypeIndex)
    end
  end
  
  local octave = slot.octave or getOctave()
  local inversion = slot.inversion
  
  local chordNotesArray = getChordNotesArray(root, chordData, octave, inversion)
  chordNotesArray = applyArpPattern(chordNotesArray)

  currentSlotVelocityOverride = slot.velocity

  if strumEnabled then
    local delaySeconds = getStrumDelaySeconds()
    local baseVel = getCurrentVelocity()
    for noteIndex = 1, #chordNotesArray do
      local v = getStrumVelocity(baseVel, noteIndex, #chordNotesArray)
      playMidiNote(chordNotesArray[noteIndex], v)
      if noteIndex < #chordNotesArray then
        local startTime = reaper.time_precise()
        local targetTime = startTime + delaySeconds
        while reaper.time_precise() < targetTime do end
      end
    end
  elseif arpEnabled then
    local delaySeconds = arpSpeedMs / 1000.0
    for noteIndex = 1, #chordNotesArray do
      playMidiNote(chordNotesArray[noteIndex])
      if noteIndex < #chordNotesArray then
        local startTime = reaper.time_precise()
        local targetTime = startTime + delaySeconds
        while reaper.time_precise() < targetTime do end
      end
    end
  else
    for noteIndex = 1, #chordNotesArray do
      playMidiNote(chordNotesArray[noteIndex])
    end
  end
  setNotesThatArePlaying(chordNotesArray)
  
  updateChordText(root, chordData, chordNotesArray)
  currentSlotVelocityOverride = nil
end

function startProgressionPlayback()
  if #chordProgression == 0 then return end
  progressionPlaying = true
  currentProgressionIndex = 1
  progressionLastBeatTime = reaper.time_precise()

  -- If the engine cannot take it (no track selected, JSFX missing, gmem
  -- unavailable) we drop back to the defer-loop timing rather than go silent.
  if seqUseEngine() then
    seqEnsureEngine()
    if seqStart() then
      seqPlaybackActive = true
      return
    end
  end

  seqPlaybackActive = false
  if progressionRhythm ~= "full" then
    cgRhythmDeferLoad(1, reaper.time_precise())
    cgRhythmDeferUpdate() -- what starts on the first beat plays now
    return
  end
  playProgressionChord(1)
end

function stopProgressionPlayback()
  progressionPlaying = false
  currentProgressionIndex = 0
  cgRD = nil

  if seqPlaybackActive then
    seqStop()
    seqPlaybackActive = false
  end

  resetTransientState("playback")
  stopNotesFromPlaying()
end

function updateProgressionPlayback()
  if not progressionPlaying then return end

  if seqPlaybackActive then
    seqFollowEngine()
    return
  end

  local hasChords = false
  for i = 1, maxProgressionSlots do
    if chordProgression[i] then
      hasChords = true
      break
    end
  end
  if not hasChords then return end

  if progressionRhythm ~= "full" then
    cgRhythmDeferUpdate()
    return
  end

  local currentTime = reaper.time_precise()
  local bpm = reaper.Master_GetTempo()
  

  local currentSlotBeats = 1
  if chordProgression[currentProgressionIndex] then
    currentSlotBeats = chordProgression[currentProgressionIndex].beats or 1
  end
  
  local beatDuration = (60.0 / bpm) * currentSlotBeats
  
  if currentTime - progressionLastBeatTime >= beatDuration then

    local currentSlotRepeats = 1
    if chordProgression[currentProgressionIndex] then
      currentSlotRepeats = chordProgression[currentProgressionIndex].repeats or 1
    end
    
    currentProgressionRepeat = currentProgressionRepeat + 1
    

    if currentProgressionRepeat < currentSlotRepeats then

      progressionLastBeatTime = progressionLastBeatTime + beatDuration
      

      local oldNotes = getNotesThatArePlaying()
      for i = 1, #oldNotes do
        stopNoteFromPlaying(oldNotes[i])
      end
      
      local slot = chordProgression[currentProgressionIndex]
      local chordData, root = resolveSlotChord(slot)
      if chordData and root then
        currentlyPlayingChord = {
          rootNote = root,
          chordCode = chordData.code
        }
        local octave = slot.octave or getOctave()
        local inversion = slot.inversion
        local newNotes = getChordNotesArray(root, chordData, octave, inversion)
        newNotes = applyArpPattern(newNotes)
        
        currentSlotVelocityOverride = slot.velocity

        if strumEnabled then
          local delaySeconds = getStrumDelaySeconds()
          local baseVel = getCurrentVelocity()
          for noteIndex = 1, #newNotes do
            local v = getStrumVelocity(baseVel, noteIndex, #newNotes)
            playMidiNote(newNotes[noteIndex], v)
            if noteIndex < #newNotes then
              local startTime = reaper.time_precise()
              local targetTime = startTime + delaySeconds
              while reaper.time_precise() < targetTime do end
            end
          end
        elseif arpEnabled then
          local delaySeconds = arpSpeedMs / 1000.0
          for noteIndex = 1, #newNotes do
            playMidiNote(newNotes[noteIndex])
            if noteIndex < #newNotes then
              local startTime = reaper.time_precise()
              local targetTime = startTime + delaySeconds
              while reaper.time_precise() < targetTime do end
            end
          end
        else
          for i = 1, #newNotes do
            playMidiNote(newNotes[i])
          end
        end
        setNotesThatArePlaying(newNotes)
        updateChordText(root, chordData, newNotes)
      end
      return
    end
    

    currentProgressionRepeat = 0
    currentProgressionIndex = currentProgressionIndex + 1
    if currentProgressionIndex > progressionLength then
      currentProgressionIndex = 1
    end
    

    progressionLastBeatTime = progressionLastBeatTime + beatDuration
    

    local oldNotes = getNotesThatArePlaying()
    for i = 1, #oldNotes do
      stopNoteFromPlaying(oldNotes[i])
    end
    

    local slot = chordProgression[currentProgressionIndex]
    local chordData, root = resolveSlotChord(slot)
    if chordData and root then

      currentlyPlayingChord = {
        rootNote = root,
        chordCode = chordData.code
      }

      if slot.scaleNoteIndex and slot.scaleNoteIndex <= #scaleNotes then
        setSelectedScaleNote(slot.scaleNoteIndex)
        if slot.chordTypeIndex then
          setSelectedChordType(slot.scaleNoteIndex, slot.chordTypeIndex)
        end
      end
      
      local octave = slot.octave or getOctave()
      local inversion = slot.inversion
      local newNotes = getChordNotesArray(root, chordData, octave, inversion)
      newNotes = applyArpPattern(newNotes)
      
      currentSlotVelocityOverride = slot.velocity

      if strumEnabled then

        local delaySeconds = getStrumDelaySeconds()
        local baseVel = getCurrentVelocity()
        
        for noteIndex = 1, #newNotes do
          local v = getStrumVelocity(baseVel, noteIndex, #newNotes)
          playMidiNote(newNotes[noteIndex], v)
          

          if noteIndex < #newNotes then
            local startTime = reaper.time_precise()
            local targetTime = startTime + delaySeconds
            

            while reaper.time_precise() < targetTime do

            end
          end
        end
      elseif arpEnabled then

        local delaySeconds = arpSpeedMs / 1000.0
        
        for noteIndex = 1, #newNotes do
          playMidiNote(newNotes[noteIndex])
          

          if noteIndex < #newNotes then
            local startTime = reaper.time_precise()
            local targetTime = startTime + delaySeconds
            

            while reaper.time_precise() < targetTime do

            end
          end
        end
      else

        for i = 1, #newNotes do
          playMidiNote(newNotes[i])
        end
      end
      
      setNotesThatArePlaying(newNotes)
      updateChordText(root, chordData, newNotes)
    else

      setNotesThatArePlaying({})
    end
  end
  currentSlotVelocityOverride = nil
end

function previewScaleChord(velocity)

  local scaleNoteIndex = getSelectedScaleNote()
  lastPlayedScaleDegree = scaleNoteIndex
  local chordTypeIndex = getSelectedChordType(scaleNoteIndex)

  if not scaleChords[scaleNoteIndex] then return end
  if not scaleChords[scaleNoteIndex][chordTypeIndex] then return end
  
  local root = scaleNotes[scaleNoteIndex]
  local chord = scaleChords[scaleNoteIndex][chordTypeIndex]
  local octave = getOctave()

  local inversionOverride = nil

  if voiceLeadingEnabled then
     inversionOverride = getBestVoiceLeadingInversion(root, chord, octave)
  end

  local chordNotesArray = getChordNotesArray(root, chord, octave, inversionOverride)
  if voiceLeadingEnabled then lastPlayedNotes = chordNotesArray end
  
  chordNotesArray = applyArpPattern(chordNotesArray)
  playScaleChord(chordNotesArray, velocity)
  setNotesThatArePlaying(chordNotesArray)
  updateChordText(root, chord, chordNotesArray)
end

function extendActiveItemToFitContent()

  local take = activeTake()
  if not isValidMidiTake(take) then return end

  local item = reaper.GetMediaItemTake_Item(take)
  if not item or not reaper.ValidatePtr(item, "MediaItem*") then return end

  reaper.MIDI_Sort(take)

  local _, noteCount = reaper.MIDI_CountEvts(take)
  if not noteCount or noteCount == 0 then return end

  local maxEndPPQ = nil
  for noteIndex = 0, noteCount - 1 do
    local ok, _, _, _, noteEndPPQ = reaper.MIDI_GetNote(take, noteIndex)
    if ok and (not maxEndPPQ or noteEndPPQ > maxEndPPQ) then
      maxEndPPQ = noteEndPPQ
    end
  end
  if not maxEndPPQ then return end

  local contentEndTime = reaper.MIDI_GetProjTimeFromPPQPos(take, maxEndPPQ)
  local itemStart = reaper.GetMediaItemInfo_Value(item, "D_POSITION")
  local itemLength = reaper.GetMediaItemInfo_Value(item, "D_LENGTH")
  local itemEnd = itemStart + itemLength

  if contentEndTime > itemEnd + tolerance then
    reaper.SetMediaItemInfo_Value(item, "D_LENGTH", contentEndTime - itemStart)
    reaper.UpdateItemInProject(item)
  end
end

function insertScaleChord(chordNotesArray, keepNotesSelected, selectedChord)

  local cursorWasOutsideItem = false
  if not keepNotesSelected then
    local item = activeMediaItem()
    if item and reaper.ValidatePtr(item, "MediaItem*") then
      local itemStart = reaper.GetMediaItemInfo_Value(item, "D_POSITION")
      local itemEnd = itemStart + reaper.GetMediaItemInfo_Value(item, "D_LENGTH")
      local cursor = reaper.GetCursorPosition()
      if cursor < itemStart - tolerance or cursor >= itemEnd - tolerance then
        cursorWasOutsideItem = true
      end
    end
  end

  deleteExistingNotesInNextInsertionTimePeriod(keepNotesSelected, selectedChord)

  for noteIndex = 1, #chordNotesArray do
    local ok = insertMidiNote(chordNotesArray[noteIndex], keepNotesSelected, selectedChord, noteIndex, #chordNotesArray)
    if ok == false then
      return
    end
  end

  extendActiveItemToFitContent()

  if cursorWasOutsideItem then
    moveEditCursorPosition(noteLength())
  else
    moveCursor(keepNotesSelected, selectedChord)
  end
end

local lastActiveTake = nil

function ensureActiveTake()

  -- Determine Target Track (Priority: Selected > Last Touched)
  local targetTrack = reaper.GetSelectedTrack(0, 0)
  if not targetTrack then
      targetTrack = reaper.GetLastTouchedTrack()
  end

  -- 1. Check activeTake() first (Standard REAPER behavior + MIDI Editor)
  local take = activeTake()
  if take and isValidMidiTake(take) then
      local _, item = isValidMidiTake(take)
      if item then
          local itemTrack = reaper.GetMediaItem_Track(item)
          if itemTrack == targetTrack then
              reaper.SelectAllMediaItems(0, false)
              reaper.SetMediaItemSelected(item, true)
              reaper.UpdateArrange()
              lastActiveTake = take
              return take
          end
      end
  end

  -- 2. Check Memory (Smart Append)
    if lastActiveTake and isValidMidiTake(lastActiveTake) then
      local _, item = isValidMidiTake(lastActiveTake)
      local itemTrack = reaper.GetMediaItem_Track(item)
      
      if itemTrack == targetTrack then
          local itemStart = reaper.GetMediaItemInfo_Value(item, "D_POSITION")
          local itemLen = reaper.GetMediaItemInfo_Value(item, "D_LENGTH")
          local itemEnd = itemStart + itemLen
          local cursorPos = reaper.GetCursorPosition()
          local tolerance = 0.001 

          if cursorPos >= (itemStart - tolerance) and cursorPos < (itemEnd - tolerance) then
              reaper.SelectAllMediaItems(0, false)
              reaper.SetMediaItemSelected(item, true)
              reaper.UpdateArrange()
              return lastActiveTake
          end
      end
    else
      lastActiveTake = nil
  end

  if not targetTrack then
    reaper.ShowMessageBox("No track selected.\nPlease select or touch a track to insert chords.", "Error", 0)
    return nil
  end

  local track = targetTrack

  local startPos = reaper.GetCursorPosition()
  
  local lengthTime
  local index = getNoteLengthIndex()
  local option = noteLengthOptions[index]
  local timeSelectionUsed = false
  
  if option and option.qn == -1 then
      local startLoop, endLoop = reaper.GetSet_LoopTimeRange2(0, false, false, 0, 0, false)
      if startLoop ~= endLoop then
          startPos = startLoop
          reaper.SetEditCurPos(startLoop, false, false)
          lengthTime = endLoop - startLoop
          timeSelectionUsed = true
      else
          local bpm = reaper.Master_GetTempo()
          lengthTime = (60/bpm) * 4
      end
  elseif option and option.qn then
       local bpm = reaper.Master_GetTempo()
       local qn = option.qn
       if qn < 4 then qn = 4 end
       lengthTime = (60/bpm) * qn
  else
       local bpm = reaper.Master_GetTempo()
       lengthTime = (60/bpm) * 4
  end
  
  if not timeSelectionUsed and lengthTime < (60/reaper.Master_GetTempo()) * 4 then lengthTime = (60/reaper.Master_GetTempo()) * 4 end

  local endPos = startPos + lengthTime

  local item = reaper.CreateNewMIDIItemInProj(track, startPos, endPos, false)
  if item then
    reaper.SelectAllMediaItems(0, false)
    if reaper.ValidatePtr(item, "MediaItem*") then
      reaper.SetMediaItemSelected(item, true)
    end
    reaper.Main_OnCommand(40913, 0) -- Track: Vertical scroll selected tracks into view
    reaper.UpdateArrange()
    
    if reaper.ValidatePtr(item, "MediaItem*") then
      local newTake = reaper.GetActiveTake(item)
      if isValidMidiTake(newTake) then
        lastActiveTake = newTake
        return newTake
      end
    end
  end

  return nil
end

function playOrInsertScaleChord(actionDescription)
  local scaleNoteIndex = getSelectedScaleNote()
  local chordTypeIndex = getSelectedChordType(scaleNoteIndex)
  if not scaleChords[scaleNoteIndex] then return end
  if not scaleChords[scaleNoteIndex][chordTypeIndex] then return end
  
  local root = scaleNotes[scaleNoteIndex]
  local chord = scaleChords[scaleNoteIndex][chordTypeIndex]
  local octave = getOctave()
  
  local chordNotesArray = getChordNotesArray(root, chord, octave)
  chordNotesArray = applyArpPattern(chordNotesArray)

  if ensureActiveTake() and notCurrentlyRecording() then

    local nlOption = noteLengthOptions[getNoteLengthIndex()]
    if nlOption and nlOption.qn == -1 then
      local loopStart, loopEnd = reaper.GetSet_LoopTimeRange2(0, false, false, 0, 0, false)
      if loopStart ~= loopEnd then
        local cur = reaper.GetCursorPosition()
        if cur < loopStart - tolerance or cur >= loopEnd - tolerance then
          reaper.SetEditCurPos(loopStart, false, false)
        end
      end
    end

    startUndoBlock()

      if thereAreNotesSelected() then 
        changeSelectedNotesToScaleChords(chordNotesArray)
      else
        insertScaleChord(chordNotesArray, false)
      end

    endUndoBlock(actionDescription)
    

    if not activeMidiEditor() then
      reaper.Main_OnCommand(40289, 0)
    end
  end

  playScaleChord(chordNotesArray)
  updateChordText(root, chord, chordNotesArray)
end
local workingDirectory = reaper.GetResourcePath() .. "/Scripts/TK Scripts/Midi/TK_ChordGun"


local function playScaleNote(noteValue)

  stopNotesFromPlaying()
  playMidiNote(noteValue)
  setNotesThatArePlaying({noteValue})
  setChordText("")
end


function insertScaleNote(noteValue, keepNotesSelected, selectedChord)

	deleteExistingNotesInNextInsertionTimePeriod(keepNotesSelected, selectedChord)

	local noteIndex = 1
	insertMidiNote(noteValue, keepNotesSelected, selectedChord, noteIndex)
	moveCursor(keepNotesSelected, selectedChord)
end

function previewScaleNote(octaveAdjustment)

  local scaleNoteIndex = getSelectedScaleNote()

  local root = scaleNotes[scaleNoteIndex]
  local octave = getOctave()
  local noteValue = root + ((octave+1+octaveAdjustment) * 12) - 1

  playScaleNote(noteValue)
end

function playOrInsertScaleNote(octaveAdjustment, actionDescription)

	local scaleNoteIndex = getSelectedScaleNote()

  local root = scaleNotes[scaleNoteIndex]
  local octave = getOctave()
  local noteValue = root + ((octave+1+octaveAdjustment) * 12) - 1

  if ensureActiveTake() and notCurrentlyRecording() then

  	startUndoBlock()

		  if thereAreNotesSelected() then 
		    changeSelectedNotesToScaleNotes(noteValue)
		  else
		    insertScaleNote(noteValue, false)
		  end

		endUndoBlock(actionDescription)
    

    if not activeMidiEditor() then
      reaper.Main_OnCommand(40289, 0)
    end
  end

	playScaleNote(noteValue)
end
local workingDirectory = reaper.GetResourcePath() .. "/Scripts/TK Scripts/Midi/TK_ChordGun"

SelectedNote = {}
SelectedNote.__index = SelectedNote

function SelectedNote:new(endPosition, velocity, channel, muteState, pitch)
  local self = {}
  setmetatable(self, SelectedNote)

  self.endPosition = endPosition
  self.velocity = velocity
  self.channel = channel
  self.muteState = muteState
  self.pitch = pitch

  return self
end

SelectedChord = {}
SelectedChord.__index = SelectedChord

function SelectedChord:new(startPosition, endPosition, velocity, channel, muteState, pitch)
  local self = {}
  setmetatable(self, SelectedChord)

  self.startPosition = startPosition
  self.longestEndPosition = endPosition

  self.selectedNotes = {}
  table.insert(self.selectedNotes, SelectedNote:new(endPosition, velocity, channel, muteState, pitch))

  return self
end



local function noteStartPositionDoesNotExist(selectedChords, startPositionArg)

	for index, selectedChord in pairs(selectedChords) do

		if selectedChord.startPosition == startPositionArg then
			return false
		end
	end

	return true
end

local function updateSelectedChord(selectedChords, startPositionArg, endPositionArg, velocityArg, channelArg, muteStateArg, pitchArg)

	for index, selectedChord in pairs(selectedChords) do

		if selectedChord.startPosition == startPositionArg then

			table.insert(selectedChord.selectedNotes, SelectedNote:new(endPositionArg, velocityArg, channelArg, muteStateArg, pitchArg))

			if endPositionArg > selectedChord.longestEndPosition then
				selectedChord.longestEndPosition = endPositionArg
			end

		end
	end
end

local function getSelectedChords()

	local numberOfNotes = getNumberOfNotes()
	local selectedChords = {}

	for noteIndex = 0, numberOfNotes-1 do

		local _, noteIsSelected, muteState, noteStartPositionPPQ, noteEndPositionPPQ, channel, pitch, velocity = reaper.MIDI_GetNote(activeTake(), noteIndex)

		if noteIsSelected then

			if noteStartPositionDoesNotExist(selectedChords, noteStartPositionPPQ) then
				table.insert(selectedChords, SelectedChord:new(noteStartPositionPPQ, noteEndPositionPPQ, velocity, channel, muteState, pitch))
			else
				updateSelectedChord(selectedChords, noteStartPositionPPQ, noteEndPositionPPQ, velocity, channel, muteState, pitch)
			end
		end
	end

	for selectedChordIndex = 1, #selectedChords do
		table.sort(selectedChords[selectedChordIndex].selectedNotes, function(a,b) return a.pitch < b.pitch end)
	end

	return selectedChords
end

local function deleteSelectedNotes()

	local numberOfNotes = getNumberOfNotes()

	for noteIndex = numberOfNotes-1, 0, -1 do

		local _, noteIsSelected = reaper.MIDI_GetNote(activeTake(), noteIndex)
	
		if noteIsSelected then
			deleteNote(noteIndex)
		end
	end
end

local function setEditCursorTo(arg)

	local cursorPosition = reaper.MIDI_GetProjTimeFromPPQPos(activeTake(), arg)
	setEditCursorPosition(cursorPosition)
end

function changeSelectedNotesToScaleChords(chordNotesArray)

	local selectedChords = getSelectedChords()
	deleteSelectedNotes()
	
	for i = 1, #selectedChords do
		setEditCursorTo(selectedChords[i].startPosition)
		insertScaleChord(chordNotesArray, true, selectedChords[i])
	end
end

function changeSelectedNotesToScaleNotes(noteValue)

	local selectedChords = getSelectedChords()
	deleteSelectedNotes()

	for i = 1, #selectedChords do
		setEditCursorTo(selectedChords[i].startPosition)
		insertScaleNote(noteValue, true, selectedChords[i])
	end
end
local workingDirectory = reaper.GetResourcePath() .. "/Scripts/TK Scripts/Midi/TK_ChordGun"

scaleNotes = {}
scaleChords = {}

scalePattern = nil

chordButtons = {}

function getNotesString(chordNotesArray)

  local notesString = ''
  for i, note in ipairs(chordNotesArray) do
        
    local noteName = getNoteName(note+1)
    
    if i ~= #chordNotesArray then
      notesString = notesString .. noteName .. ','
    else
      notesString = notesString .. noteName .. ''
    end
  end
  
  return notesString
end

--------------------------------------------------------------------------------

function updateScaleNotes()

  scaleNotes = {}

  local scaleNoteIndex = 1
  for note = getScaleTonicNote(), getScaleTonicNote() + 11 do
  
    if noteIsInScale(note) then
      scaleNotes[scaleNoteIndex] = note
      scaleNoteIndex = scaleNoteIndex + 1
    end
  end
end

function updateScaleChords()

  scaleChords = {}

  local scaleNoteIndex = 1
  for note = getScaleTonicNote(), getScaleTonicNote() + 11 do
  
    if noteIsInScale(note) then
      scaleChords[scaleNoteIndex] = getScaleChordsForRootNote(note)
      scaleNoteIndex = scaleNoteIndex + 1
    end
  end
end

function removeFlatsAndSharps(arg)
  return arg:gsub('b',''):gsub('#','')
end

function aNoteIsRepeated()

  local numberOfScaleNoteNames = 7
  local previousScaleNoteName = getScaleNoteName(numberOfScaleNoteNames)
  local scaleNoteName = nil

  for scaleDegree = 1,  numberOfScaleNoteNames do

    scaleNoteName = getScaleNoteName(scaleDegree)

    if removeFlatsAndSharps(scaleNoteName) == removeFlatsAndSharps(previousScaleNoteName) then
      return true
    end

    previousScaleNoteName = scaleNoteName
  end

  return false
end

function updateScaleNoteNames()
  
  local previousScaleNoteName = getSharpNoteName(getScaleTonicNote() + 11)
  local scaleNoteName = nil
  
  local scaleDegree = 1
  for note = getScaleTonicNote(), getScaleTonicNote() + 11 do
  
    if scalePattern[getNotesIndex(note)] then

      scaleNoteName = getSharpNoteName(note) 
      setScaleNoteName(scaleDegree, scaleNoteName)      
      scaleDegree = scaleDegree + 1
      previousScaleNoteName = scaleNoteName
    end
  end
  
  if aNoteIsRepeated() then
  
    local previousScaleNoteName = getFlatNoteName(getScaleTonicNote() + 11)
    local scaleNoteName = nil
    
    local scaleDegree = 1
    for note = getScaleTonicNote(), getScaleTonicNote() + 11 do
    
      if scalePattern[getNotesIndex(note)] then
            
        scaleNoteName = getFlatNoteName(note)        
        setScaleNoteName(scaleDegree, scaleNoteName)      
        scaleDegree = scaleDegree + 1
        previousScaleNoteName = scaleNoteName
      end
    end
  end
end

function updateScaleNotesText()
  
  local scaleNotesText = ''
  
  for i = 1, #scaleNotes do
    if scaleNotesText ~= '' then 
      scaleNotesText = scaleNotesText .. ', '
    end
    
    scaleNotesText = scaleNotesText .. getScaleNoteName(i)
  end

  setScaleNotesText(scaleNotesText)
end

function getChordInversionText(chordNotesArray)

  local selectedScaleNote = getSelectedScaleNote()
  local inversionValue = getChordInversionState(selectedScaleNote)
  
  if inversionValue == 0 then
    return ''
  end
  
  if math.fmod(inversionValue, #chordNotesArray) == 0 then
    return ''
  end
    
  return '/' .. getNoteName(chordNotesArray[1]+1)
end

function getChordInversionOctaveIndicator(numberOfChordNotes)

  local selectedScaleNote = getSelectedScaleNote()
  local inversionValue = getChordInversionState(selectedScaleNote)

  local octaveIndicator = nil
   
  if inversionValue > 0 then
  
    local offsetValue = math.floor(inversionValue / numberOfChordNotes)
    
    if offsetValue > 0 then
      return '+' .. offsetValue
    else
      return '+'
    end
  
  elseif inversionValue < 0 then
  
    local offsetValue = math.abs(math.ceil(inversionValue / numberOfChordNotes))
    
    if offsetValue > 0 then
      return '-' .. offsetValue
    else  
      return '-'
    end
  else
    return ''
  end  
end

function updateChordText(root, chord, chordNotesArray)
  
  local rootNoteName = getNoteName(root)
  local chordInversionText = getChordInversionText(chordNotesArray)
  local chordInversionOctaveIndicator = getChordInversionOctaveIndicator(#chordNotesArray)
  local chordString = rootNoteName .. chord["display"]
  local notesString = getNotesString(chordNotesArray)

  local chordTextValue = ''
  if string.match(chordInversionOctaveIndicator, "-") then
    chordTextValue = ("%s%12s%s%12s"):format(chordInversionOctaveIndicator, chordString, chordInversionText, notesString)
  elseif string.match(chordInversionOctaveIndicator, "+") then
    chordTextValue = ("%s%12s%s%12s%12s"):format('', chordString, chordInversionText, notesString, chordInversionOctaveIndicator)
  else
    chordTextValue = ("%s%12s%s%12s"):format('', chordString, chordInversionText, notesString)
  end

  setChordText(chordTextValue)
  
  showChordText()
end

function showChordText()

  local chordText = getChordText()
  reaper.Help_Set(chordText, false)
end

function updateScaleData()

  scalePattern = getScalePattern(getScaleTonicNote(), scales[getScaleType()])
  updateScaleNotes()
  updateScaleNoteNames()
  updateScaleNotesText()
  updateScaleChords()
  updateScaleDegreeHeaders()
  updateScaleFilterState()
end

function showScaleStatus()

  local scaleTonicText =  notes[getScaleTonicNote()]
  local scaleTypeText = scales[getScaleType()].name
  local scaleNotesText = getScaleNotesText()
  reaper.Help_Set(("%s %s: %s"):format(scaleTonicText, scaleTypeText, scaleNotesText), false)
end
local workingDirectory = reaper.GetResourcePath() .. "/Scripts/TK Scripts/Midi/TK_ChordGun"

local function transposeSelectedNotes(numberOfSemitones)

  local numberOfNotes = getNumberOfNotes()

  for noteIndex = numberOfNotes-1, 0, -1 do

    local _, noteIsSelected, muteState, noteStartPositionPPQ, noteEndPositionPPQ, channel, pitch, velocity = reaper.MIDI_GetNote(activeTake(), noteIndex)
  
    if noteIsSelected then
      deleteNote(noteIndex)
      local noSort = false
      reaper.MIDI_InsertNote(activeTake(), noteIsSelected, muteState, noteStartPositionPPQ, noteEndPositionPPQ, channel, pitch+numberOfSemitones, velocity, noSort)
    end
  end
end

function transposeSelectedNotesUpOneOctave()
  transposeSelectedNotes(12)
end

function transposeSelectedNotesDownOneOctave()
  transposeSelectedNotes(-12)
end
local workingDirectory = reaper.GetResourcePath() .. "/Scripts/TK Scripts/Midi/TK_ChordGun"

function decrementChordInversion()

	local selectedScaleNote = getSelectedScaleNote()

  local chordInversionMin = getChordInversionMin()
  local chordInversion = getChordInversionState(selectedScaleNote)

  if chordInversion <= chordInversionMin then
    return
  end

  setChordInversionState(selectedScaleNote, chordInversion-1)
end

function decrementChordInversionAction()

	local actionDescription = "decrement chord inversion"
	decrementChordInversion()

	if thereAreNotesSelected() then
		playOrInsertScaleChord(actionDescription)
	else
		previewScaleChord()
	end
end

--

function incrementChordInversion()

	local selectedScaleNote = getSelectedScaleNote()

  local chordInversionMax = getChordInversionMax()
  local chordInversion = getChordInversionState(selectedScaleNote)

  if chordInversion >= chordInversionMax then
    return
  end


  setChordInversionState(selectedScaleNote, chordInversion+1)
end

function incrementChordInversionAction()

	local actionDescription = "increment chord inversion"
	incrementChordInversion()

	if thereAreNotesSelected() then
		playOrInsertScaleChord(actionDescription)
	else
		previewScaleChord()
	end
end

--

local function decrementChordType()

	local selectedScaleNote = getSelectedScaleNote()
	local selectedChordType = getSelectedChordType(selectedScaleNote)

  if selectedChordType <= 1 then
    return
  end

  setSelectedChordType(selectedScaleNote, selectedChordType-1)
end

function decrementChordTypeAction()

	local actionDescription = "decrement chord type"
	decrementChordType()

	if thereAreNotesSelected() then
		playOrInsertScaleChord(actionDescription)
	else
		previewScaleChord()
	end
end

--

local function incrementChordType()

	local selectedScaleNote = getSelectedScaleNote()
	local selectedChordType = getSelectedChordType(selectedScaleNote)

  if selectedChordType >= #chords then
    return
  end

  setSelectedChordType(selectedScaleNote, selectedChordType+1)
end

function incrementChordTypeAction()

	local actionDescription = "increment chord type"
	incrementChordType()

	if thereAreNotesSelected() then
		playOrInsertScaleChord(actionDescription)
	else
		previewScaleChord()
	end
end

--

function playTonicNote()

  local root = scaleNotes[1]
  local octave = getOctave()
  local noteValue = root + ((octave+1) * 12) - 1

  stopNotesFromPlaying()
  playMidiNote(noteValue)
  setNotesThatArePlaying({noteValue})
end

local function decrementOctave()

  local octave = getOctave()

  if octave <= getOctaveMin() then
    return
  end

  setOctave(octave-1)
end

function decrementOctaveAction()

	decrementOctave()

	if thereAreNotesSelected() then
		startUndoBlock()
		transposeSelectedNotesDownOneOctave()
		endUndoBlock("decrement octave")
	else
		playTonicNote()
	end
end

--

local function incrementOctave()

  local octave = getOctave()

  if octave >= getOctaveMax() then
    return
  end

  setOctave(octave+1)
end

function incrementOctaveAction()

	incrementOctave()

	if thereAreNotesSelected() then
		startUndoBlock()
		transposeSelectedNotesUpOneOctave()
		endUndoBlock("increment octave")
	else
		playTonicNote()
	end
end

--

local function decrementScaleTonicNote()

	local scaleTonicNote = getScaleTonicNote()

	if scaleTonicNote <= 1 then
		return
	end

	setScaleTonicNote(scaleTonicNote-1)
end

function decrementScaleTonicNoteAction()

	decrementScaleTonicNote()

	setSelectedScaleNote(1)
	setChordText("")
	resetSelectedChordTypes()
	resetChordInversionStates()
	updateScaleData()
	updateScaleDegreeHeaders()
	showScaleStatus()
end

--

local function incrementScaleTonicNote()

	local scaleTonicNote = getScaleTonicNote()

	if scaleTonicNote >= #notes then
		return
	end

	setScaleTonicNote(scaleTonicNote+1)
end

function incrementScaleTonicNoteAction()

	incrementScaleTonicNote()

	setSelectedScaleNote(1)
	setChordText("")
	resetSelectedChordTypes()
	resetChordInversionStates()
	updateScaleData()
	updateScaleDegreeHeaders()
	showScaleStatus()
end

--

local function decrementScaleType()

	local scaleType = getScaleType()

	if scaleType <= 1 then
		return
	end

	setScaleType(scaleType-1)
	
end

function decrementScaleTypeAction()

	decrementScaleType()

	setSelectedScaleNote(1)
	setChordText("")
	resetSelectedChordTypes()
	resetChordInversionStates()
	updateScaleData()
	updateScaleDegreeHeaders()
	showScaleStatus()
end

--

local function incrementScaleType()

	local scaleType = getScaleType()

	if scaleType >= #scales then
		return
	end

	setScaleType(scaleType+1)
end

function incrementScaleTypeAction()

	incrementScaleType()

	setSelectedScaleNote(1)
	setChordText("")
	resetSelectedChordTypes()
	resetChordInversionStates()
	updateScaleData()
	updateScaleDegreeHeaders()
	showScaleStatus()
end

----

local function scaleIsPentatonic()

	local scaleType = getScaleType()
	local scaleTypeName = string.lower(scales[scaleType].name)
	return string.match(scaleTypeName, "pentatonic")
end


function scaleChordAction(scaleNoteIndex)

	if scaleIsPentatonic() and scaleNoteIndex > 5 then
return
end

if scaleNoteIndex > #scaleNotes then
return
end

	setSelectedScaleNote(scaleNoteIndex)

	local selectedChordType = getSelectedChordType(scaleNoteIndex)
	local chord = scaleChords[scaleNoteIndex][selectedChordType]
	local actionDescription = "scale chord " .. scaleNoteIndex .. "  (" .. chord.code .. ")"

	playOrInsertScaleChord(actionDescription)
end

function previewScaleChordAction(scaleNoteIndex, velocity)

	if scaleIsPentatonic() and scaleNoteIndex > 5 then
return
end

if scaleNoteIndex > #scaleNotes then
return
end

	setSelectedScaleNote(scaleNoteIndex)
	previewScaleChord(velocity)
end

--

function scaleNoteAction(scaleNoteIndex)

	if scaleIsPentatonic() and scaleNoteIndex > 5 then
return
end

if scaleNoteIndex > #scaleNotes then
return
end

	setSelectedScaleNote(scaleNoteIndex)
	local actionDescription = "scale note " .. scaleNoteIndex
	playOrInsertScaleNote(0, actionDescription)
end

--

function lowerScaleNoteAction(scaleNoteIndex)

	if scaleIsPentatonic() and scaleNoteIndex > 5 then
return
end

if scaleNoteIndex > #scaleNotes then
return
end

  if getOctave() <= getOctaveMin() then
    return
  end

	setSelectedScaleNote(scaleNoteIndex)
	local actionDescription = "lower scale note " .. scaleNoteIndex
	playOrInsertScaleNote(-1, actionDescription)
end

--

function higherScaleNoteAction(scaleNoteIndex)

	if scaleIsPentatonic() and scaleNoteIndex > 5 then
return
end

if scaleNoteIndex > #scaleNotes then
return
end

  if getOctave() >= getOctaveMax() then
    return
  end

	setSelectedScaleNote(scaleNoteIndex)
	local actionDescription = "higher scale note " .. scaleNoteIndex
	playOrInsertScaleNote(1, actionDescription)
end


--

function previewScaleNoteAction(scaleNoteIndex)

	if scaleIsPentatonic() and scaleNoteIndex > 5 then
return
end

if scaleNoteIndex > #scaleNotes then
return
end

	setSelectedScaleNote(scaleNoteIndex)
	previewScaleNote(0)
end

function previewLowerScaleNoteAction(scaleNoteIndex)

	if scaleIsPentatonic() and scaleNoteIndex > 5 then
return
end

if scaleNoteIndex > #scaleNotes then
return
end

	if getOctave() <= getOctaveMin() then
		return
	end

	setSelectedScaleNote(scaleNoteIndex)
	previewScaleNote(-1)
end

function previewHigherScaleNoteAction(scaleNoteIndex)

	if scaleIsPentatonic() and scaleNoteIndex > 5 then
return
end

if scaleNoteIndex > #scaleNotes then
return
end

	if getOctave() >= getOctaveMax() then
		return
	end

	setSelectedScaleNote(scaleNoteIndex)
	previewScaleNote(1)
end

holdModeEnabled = false

lastPlayedChord = nil

currentlyPlayingChord = nil

externalMidiNotes = {}
local lastProcessedMidiSignature = nil
local midiQueuePrimed = false
local internalNoteEvents = {}
local internalNoteTimeoutSeconds = 0.1 -- 100ms timeout

pruneInternalNoteEvents = function()
  if not reaper.time_precise then
    internalNoteEvents = {}
    return
  end

  local now = reaper.time_precise()
  for i = #internalNoteEvents, 1, -1 do
    if internalNoteEvents[i].expires <= now then
      table.remove(internalNoteEvents, i)
    end
  end
end

registerInternalNoteEvent = function(noteNumber, isNoteOn)
  if not reaper.time_precise then return end

  pruneInternalNoteEvents()
  internalNoteEvents[#internalNoteEvents + 1] = {
    note = noteNumber,
    isNoteOn = isNoteOn and true or false,
    expires = reaper.time_precise() + internalNoteTimeoutSeconds
  }
  suppressExternalMidiUntil = math.max(suppressExternalMidiUntil or 0, reaper.time_precise() + 0.1) -- 100ms global suppression
end

consumeInternalNoteEvent = function(noteNumber, isNoteOn)
  if not reaper.time_precise then return false end

  pruneInternalNoteEvents()
  for i = #internalNoteEvents, 1, -1 do
    local event = internalNoteEvents[i]
    if event.note == noteNumber and event.isNoteOn == (isNoteOn and true or false) then
      -- table.remove(internalNoteEvents, i) -- FIX: Keep event until expiration to prevent multi-trigger/feedback
      return true
    end
  end
  return false
end

local function buildMidiSignature(rawMessage, tsval, devIdx)
  return tostring(tsval or 0) .. ":" .. tostring(devIdx or -1) .. ":" .. (rawMessage or "")
end

isExternalDevice = function(devIdx)
  if devIdx == nil then
    return false
  end

  local cache = midiTriggerState._virtualDeviceCache
  if cache[devIdx] ~= nil then
    return not cache[devIdx]
  end

  if devIdx >= 0 and reaper.GetMIDIInputName then
    local retval, name = reaper.GetMIDIInputName(devIdx, "")
    if retval and name then
      local lowerName = name:lower()
      if lowerName:find("virtual") or lowerName:find("loopmidi") or lowerName:find("loopbe") then
        cache[devIdx] = true
        return false
      end
    end
  end

  cache[devIdx] = false

  if devIdx >= 0 then
    return true
  end

  return devIdx == -1
end

function processExternalMidiInput()
  if not reaper.MIDI_GetRecentInputEvent then return end

  if suppressExternalMidiUntil and reaper.time_precise() < suppressExternalMidiUntil then
    return
  end

  pruneInternalNoteEvents()

  if not midiQueuePrimed then
    local retval, rawMessage, tsval, devIdx = reaper.MIDI_GetRecentInputEvent(0)
    if retval ~= 0 and rawMessage then
      lastProcessedMidiSignature = buildMidiSignature(rawMessage, tsval, devIdx)
    end
    midiQueuePrimed = true
    return
  end

  local firstSignature = nil
  local events = {}
  local index = 0
  while index < 512 do
    local retval, rawMessage, tsval, devIdx = reaper.MIDI_GetRecentInputEvent(index)
    if retval == 0 or not rawMessage or rawMessage == "" then
      break
    end
    local signature = buildMidiSignature(rawMessage, tsval, devIdx)
    if not firstSignature then firstSignature = signature end
    if signature == lastProcessedMidiSignature then
      break
    end
    events[#events + 1] = {
      rawMessage = rawMessage,
      tsval = tsval,
      devIdx = devIdx,
      signature = signature
    }
    index = index + 1
  end


  for i = #events, 1, -1 do
    local event = events[i]
    local rawMessage = event.rawMessage
    local status = rawMessage:byte(1) or 0
    local command = status & 0xF0
    local channel = status & 0x0F
    local msg2 = rawMessage:byte(2) or 0
    local msg3 = rawMessage:byte(3) or 0
    
    local isPhysicalInput = isExternalDevice(event.devIdx)

    local isNoteOn = (command == 0x90 and msg3 > 0)
    local isNoteOff = (command == 0x80) or (command == 0x90 and msg3 == 0)
    
    if isPhysicalInput and (isNoteOn or isNoteOff) then
      if consumeInternalNoteEvent(msg2, isNoteOn) then

      elseif isNoteOn then
        externalMidiNotes[msg2] = msg3 -- SLA VELOCITY OP IPV TRUE
      else
        externalMidiNotes[msg2] = nil
      end
    end
    ::continue::
  end

  if firstSignature then
    lastProcessedMidiSignature = firstSignature
  end
end

function generateLeadingChords(targetScaleIndex, type, insertDirectly)
  local targetRoot = scaleNotes[targetScaleIndex]
  
  if type == 1 then
      local iiRoot = (targetRoot + 2) % 12
      local vRoot = (targetRoot + 7) % 12
      
      local iiScaleIndex = nil
      local vScaleIndex = nil
      
      for i, note in ipairs(scaleNotes) do
        if note % 12 == iiRoot then iiScaleIndex = i end
        if note % 12 == vRoot then vScaleIndex = i end
      end
      
      if iiScaleIndex and vScaleIndex then
         local iiChordIdx = 1
         for idx, chord in ipairs(scaleChords[iiScaleIndex]) do
            if chord.code == "min7" or chord.code == "m7" or chord.code == "min7b5" then iiChordIdx = idx break end
         end
         
         local vChordIdx = 1
         for idx, chord in ipairs(scaleChords[vScaleIndex]) do
            if chord.code == "7" or chord.code == "dom7" then vChordIdx = idx break end
         end
         
         local targetChordIdx = getSelectedChordType(targetScaleIndex)
         
         if insertDirectly then
            if not ensureActiveTake() then return end
            startUndoBlock()
            
            local iiRootNote = scaleNotes[iiScaleIndex]
            local iiChordData = scaleChords[iiScaleIndex][iiChordIdx]
            local iiNotes = getChordNotesArray(iiRootNote, iiChordData, getOctave())
            insertScaleChord(iiNotes, false)
            
            local vRootNote = scaleNotes[vScaleIndex]
            local vChordData = scaleChords[vScaleIndex][vChordIdx]
            local vNotes = getChordNotesArray(vRootNote, vChordData, getOctave())
            insertScaleChord(vNotes, false)
            
            local tRootNote = scaleNotes[targetScaleIndex]
            local tChordData = scaleChords[targetScaleIndex][targetChordIdx]
            local tNotes = getChordNotesArray(tRootNote, tChordData, getOctave())
            insertScaleChord(tNotes, false)
            
            endUndoBlock("Insert ii-V-I")
         else
            local iiText = getScaleNoteName(iiScaleIndex) .. scaleChords[iiScaleIndex][iiChordIdx]['display']
            addChordToProgression(iiScaleIndex, iiChordIdx, iiText, nil, getOctave(), 0)
            
            local vText = getScaleNoteName(vScaleIndex) .. scaleChords[vScaleIndex][vChordIdx]['display']
            addChordToProgression(vScaleIndex, vChordIdx, vText, nil, getOctave(), 0)
            
            local tText = getScaleNoteName(targetScaleIndex) .. scaleChords[targetScaleIndex][targetChordIdx]['display']
            addChordToProgression(targetScaleIndex, targetChordIdx, tText, nil, getOctave(), 0)
            
            guiShouldBeUpdated = true
         end
         return true
      else
         reaper.ShowMessageBox("Cannot generate Diatonic ii-V: Required roots (ii or V) not found in current scale.", "Theory Limit", 0)
         return false
      end

  elseif type == 2 then
      if not insertDirectly then
          reaper.ShowMessageBox("Tritone Substitutions often contain notes outside the scale.\n\nThey can only be inserted directly into MIDI, not saved to progression slots.", "Feature Limit", 0)
          return false
      end

      if not ensureActiveTake() then return end
      startUndoBlock()

      local iiRoot = (targetRoot + 2) % 12
      local iiNotes = {}
      local baseOctave = getOctave() + 1
      local r = iiRoot + (baseOctave * 12)
      iiNotes = {r, r+3, r+7, r+10}
      insertScaleChord(iiNotes, false)

      local subRoot = (targetRoot + 1) % 12
      r = subRoot + (baseOctave * 12)
      local subNotes = {r, r+4, r+7, r+10}
      insertScaleChord(subNotes, false)

      local targetChordIdx = getSelectedChordType(targetScaleIndex)
      local tRootNote = scaleNotes[targetScaleIndex]
      local tChordData = scaleChords[targetScaleIndex][targetChordIdx]
      local tNotes = getChordNotesArray(tRootNote, tChordData, getOctave())
      insertScaleChord(tNotes, false)

      endUndoBlock("Insert Tritone Sub (ii-bII-I)")
      return true
  end
end
function handleMidiTriggers()
  if not midiTriggerEnabled then return end

  if midiTriggerMode == 1 then
    for note, mapping in pairs(midiTriggerMappings) do
      if activeTriggerNote and note ~= activeTriggerNote then
        goto continue_chord
      end
      
      local velocity = externalMidiNotes[note]
      local isPressed = velocity ~= nil
      
      if isPressed then
        if not midiTriggerState[note] then
          if mapping.scaleNoteIndex <= #scaleNotes then
             local chord = scaleChords[mapping.scaleNoteIndex][mapping.chordTypeIndex]
             if not chord then goto continue_chord end
             setSelectedScaleNote(mapping.scaleNoteIndex)
             setSelectedChordType(mapping.scaleNoteIndex, mapping.chordTypeIndex)
             
             local root = scaleNotes[mapping.scaleNoteIndex]
             local octave = getOctave()
             local chordNotes = getChordNotesArray(root, chord, octave, nil)
             
             activeTriggeredChordNotes = {}
             for _, n in ipairs(chordNotes) do
                activeTriggeredChordNotes[n] = true
             end
             
             previewScaleChord(velocity)
             activeTriggerNote = note
          end
          midiTriggerState[note] = true
        end
      else
        if midiTriggerState[note] then
            midiTriggerState[note] = false
            if activeTriggerNote == note then
                stopNotesFromPlaying()
                activeTriggeredChordNotes = {}
                activeTriggerNote = nil
                
                for tNote, tMapping in pairs(midiTriggerMappings) do
                    if externalMidiNotes[tNote] and tNote ~= note then
                        local chord = scaleChords[tMapping.scaleNoteIndex][tMapping.chordTypeIndex]
                        if not chord then goto continue_fallback_mapped end
                        local fallbackVel = externalMidiNotes[tNote] or 96
                        setSelectedScaleNote(tMapping.scaleNoteIndex)
                        setSelectedChordType(tMapping.scaleNoteIndex, tMapping.chordTypeIndex)
                        
                        local root = scaleNotes[tMapping.scaleNoteIndex]
                        local octave = getOctave()
                        local chordNotes = getChordNotesArray(root, chord, octave, nil)
                        
                        activeTriggeredChordNotes = {}
                        for _, n in ipairs(chordNotes) do
                           activeTriggeredChordNotes[n] = true
                        end
                        
                        midiTriggerState[tNote] = true
                        previewScaleChord(fallbackVel)
                        activeTriggerNote = tNote
                        break
                    end
                    ::continue_fallback_mapped::
                end
            end
        end
      end
      ::continue_chord::
    end
  else
    for note, columnIndex in pairs(midiTriggerColumnMappings) do
      if activeTriggerNote and note ~= activeTriggerNote then
        goto continue_column
      end
      
      local velocity = externalMidiNotes[note]
      local isPressed = velocity ~= nil
      
      if isPressed then
        if not midiTriggerState[note] then
          if columnIndex <= #scaleNotes then
             local chordTypeIndex = getSelectedChordType(columnIndex)
             local chord = scaleChords[columnIndex][chordTypeIndex]
             if not chord then goto continue_column end
             setSelectedScaleNote(columnIndex)
             
             local root = scaleNotes[columnIndex]
             local octave = getOctave()
             local chordNotes = getChordNotesArray(root, chord, octave, nil)
             
             activeTriggeredChordNotes = {}
             for _, n in ipairs(chordNotes) do
                activeTriggeredChordNotes[n] = true
             end
             
             previewScaleChord(velocity)
             activeTriggerNote = note
          end
          midiTriggerState[note] = true
        end
      else
        if midiTriggerState[note] then
            midiTriggerState[note] = false
            if activeTriggerNote == note then
                stopNotesFromPlaying()
                activeTriggeredChordNotes = {}
                activeTriggerNote = nil
                
                for tNote, tCol in pairs(midiTriggerColumnMappings) do
                    if externalMidiNotes[tNote] and tNote ~= note then
                        local chordTypeIndex = getSelectedChordType(tCol)
                        local chord = scaleChords[tCol][chordTypeIndex]
                        if not chord then goto continue_fallback_col end
                        local fallbackVel = externalMidiNotes[tNote] or 96
                        setSelectedScaleNote(tCol)
                        
                        local root = scaleNotes[tCol]
                        local octave = getOctave()
                        local chordNotes = getChordNotesArray(root, chord, octave, nil)
                        
                        activeTriggeredChordNotes = {}
                        for _, n in ipairs(chordNotes) do
                           activeTriggeredChordNotes[n] = true
                        end
                        
                        midiTriggerState[tNote] = true
                        previewScaleChord(fallbackVel)
                        activeTriggerNote = tNote
                        break
                    end
                    ::continue_fallback_col::
                end
            end
        end
      end
      ::continue_column::
    end
  end
end
scaleNames = {}
for key, scale in ipairs(scales) do
  table.insert(scaleNames, scale['name'])
end
local function getPatternStringFromIntervals(intervals)
    local pattern = ""
    local currentNote = 0 -- 0 is root
    local notesInScale = {[0] = true}
    
    for _, interval in ipairs(intervals) do
        currentNote = currentNote + interval
        if currentNote < 12 then
            notesInScale[currentNote] = true
        end
    end
    
    for i = 0, 11 do
        if notesInScale[i] then
            pattern = pattern .. "1"
        else
            pattern = pattern .. "0"
        end
    end
    return pattern
end

function syncWithMidiEditor()
    local hwnd = reaper.MIDIEditor_GetActive()
    if not hwnd then 
        reaper.ShowMessageBox("No active MIDI Editor found.\n\nOpen a MIDI Editor to sync Key Snap settings.", "Sync Failed", 0)
        return 
    end

    -- 1. Check if Key Snap is enabled
    local enabled = reaper.MIDIEditor_GetSetting_int(hwnd, "scale_enabled")
    if enabled ~= 1 then
        reaper.ShowMessageBox("Key Snap is not enabled in the MIDI Editor.\n\nPlease enable 'Scale' at the bottom of the MIDI Editor and select a key.", "Sync Failed", 0)
        return
    end

    -- 2. Get Root Note (0=C, 1=C#, etc)
    local root = reaper.MIDIEditor_GetSetting_int(hwnd, "scale_root") 
    local newTonic = root + 1 -- ChordGun uses 1-12

    -- 3. Get Scale Definition
    local retval, scaleString = reaper.MIDIEditor_GetSetting_str(hwnd, "scale", "")
    
    -- Parse REAPER scale string to a bitmask (e.g. "102034050607" -> "101011010101")
    local targetPattern = ""
    if retval and scaleString and type(scaleString) == "string" and #scaleString >= 12 then
        local cleanStr = scaleString:match("([%w]+)$") or scaleString
        if #cleanStr >= 12 then
            cleanStr = cleanStr:sub(1, 12) -- Take first 12
            for i = 1, 12 do
                local char = cleanStr:sub(i, i)
                if char == "0" then
                    targetPattern = targetPattern .. "0"
                else
                    targetPattern = targetPattern .. "1"
                end
            end
        end
    end

    -- 4. Find matching scale in ChordGun database
    local foundSystemIndex = nil
    local foundScaleIndex = nil
    
    if targetPattern ~= "" then
        -- First pass: Try to find exact match in current system first (to prevent jumping systems unnecessarily)
        local currentSysIdx = getScaleSystemIndex()
        local currentSystem = scaleSystems[currentSysIdx]
        if currentSystem and currentSystem.scales then
            for tIdx, scale in ipairs(currentSystem.scales) do
                local scalePattern = scale.pattern
                if not scalePattern and scale.intervals then
                    scalePattern = getPatternStringFromIntervals(scale.intervals)
                end
                
                if scalePattern == targetPattern then
                    foundSystemIndex = currentSysIdx
                    foundScaleIndex = tIdx
                    break
                end
            end
        end

        -- Second pass: If not found in current system, search all systems
        if not foundSystemIndex then
            for sIdx, system in ipairs(scaleSystems) do
                if system.scales then
                    for tIdx, scale in ipairs(system.scales) do
                        local scalePattern = scale.pattern
                        if not scalePattern and scale.intervals then
                            scalePattern = getPatternStringFromIntervals(scale.intervals)
                        end
                        
                        if scalePattern == targetPattern then
                            foundSystemIndex = sIdx
                            foundScaleIndex = tIdx
                            break
                        end
                    end
                end
                if foundSystemIndex then break end
            end
        end
    end

    -- 5. Apply Settings
    setScaleTonicNote(newTonic)
    
    if foundSystemIndex and foundScaleIndex then
        setScaleSystemIndex(foundSystemIndex)
        setScaleWithinSystemIndex(foundScaleIndex)
        
        local flatIndex = getScaleIndexFromSystemIndices(foundSystemIndex, foundScaleIndex)
        setScaleType(flatIndex)
        
        -- Notify user of success
        local scaleName = scaleSystems[foundSystemIndex].scales[foundScaleIndex].name
        reaper.Help_Set("Synced to: " .. notes[newTonic] .. " " .. scaleName, true)
    else
        -- If no match found, notify user but still sync Tonic
        if targetPattern ~= "" then
             reaper.MB("Synced Tonic to " .. notes[newTonic] .. ".\n\nHowever, the Scale Type could not be matched to any known scale in ChordGun.\n(Pattern: " .. targetPattern .. ")", "Sync Partial", 0)
        end
    end
    
    -- Reset UI to reflect change
    setSelectedScaleNote(1)
    setChordText("")
    resetSelectedChordTypes()
    resetChordInversionStates()
    updateScaleData()
    updateScaleDegreeHeaders()

    guiShouldBeUpdated = true
end

-- One frontend at a time. Classic (gfx) and the ReaImGui window share all of
-- this state: two open windows would both answer MIDI triggers and both drive
-- the playback engine, giving doubled or stuck notes. A running frontend
-- stamps a heartbeat; one that starts while the other is alive asks first and
-- then tells the other to close.
local CG_FRONTEND_SECTION = "TK_ChordGun_Frontend"
local CG_FRONTEND_NAMES = { gfx = "TK ChordGun Classic", imgui = "TK ChordGun" }
local cgFrontendLastBeat = 0

local function cgFrontendAlive()
  local kind, stamp = reaper.GetExtState(CG_FRONTEND_SECTION, "alive"):match("^(%w+)|([%d%.]+)$")
  if kind and reaper.time_precise() - tonumber(stamp) < 1.5 then return kind end
end

local function cgFrontendBeat(kind)
  cgFrontendLastBeat = reaper.time_precise()
  reaper.SetExtState(CG_FRONTEND_SECTION, "alive", kind .. "|" .. cgFrontendLastBeat, false)
end

-- Call once before opening the window; false means the user chose to keep the other one.
function cgFrontendClaim(kind)
  local other = cgFrontendAlive()
  if other and other ~= kind then
    local answer = reaper.ShowMessageBox(
      (CG_FRONTEND_NAMES[other] or other) .. " is already open.\n\n" ..
      "Both windows would play every chord and MIDI trigger twice.\n" ..
      "Close it and open " .. (CG_FRONTEND_NAMES[kind] or kind) .. " instead?",
      "TK ChordGun", 1)
    if answer ~= 1 then return false end
    reaper.SetExtState(CG_FRONTEND_SECTION, "quit", other, false)
  else
    reaper.DeleteExtState(CG_FRONTEND_SECTION, "quit", false) -- stale request from an earlier run
  end
  cgFrontendBeat(kind)
  return true
end

-- Call every frame; false means the other frontend took over and this one must close.
function cgFrontendTick(kind)
  if reaper.GetExtState(CG_FRONTEND_SECTION, "quit") == kind then
    reaper.DeleteExtState(CG_FRONTEND_SECTION, "quit", false)
    return false
  end
  if reaper.time_precise() - cgFrontendLastBeat > 0.3 then cgFrontendBeat(kind) end
  return true
end

function cgFrontendRelease(kind)
  if reaper.GetExtState(CG_FRONTEND_SECTION, "alive"):match("^(%w+)|") == kind then
    reaper.DeleteExtState(CG_FRONTEND_SECTION, "alive", false)
  end
end
