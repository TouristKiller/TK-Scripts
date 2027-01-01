-- @description TK ChordGun - Enhanced chord generator with scale filter/remap and chord recognition
-- @author TouristKiller (based on pandabot ChordGun)
-- @version 3.2.1
-- @changelog
--[[
3.2.1

[Sound]
+ New: when you play a chord and nothing can sound, a card over the piano says why and what to do: no armed track, a MIDI input that does not hear ChordGun, monitoring off, a muted track, no instrument, or a closed audio device. It goes away when it is solved; the X closes it, and gear menu > Sound check turns it off.
+ Help: new part "No sound?" under Getting Started, with what a track needs before you hear a chord. Also in Classic.
+ Help: the tooltips switch is described in its right place (gear menu; in Classic the checkbox next to Load).
+ The card is in the TK ChordGun window only.

3.2.0

[Progression]
+ 16 slots: the new 8 | 16 switch beside the slots turns on a second row of eight. The chord grid then shows 10 rows instead of 12 (scroll for the rest), so the window keeps its size. Your choice is remembered. Going back to 8 keeps the chords in 9-16 without playing them.
+ A preset, a template or Import with more than 8 chords turns 16 on by itself. Before, Import dropped every chord after the eighth.
+ 12-Bar Blues, Quick Change, Minor Blues and Jazz Blues now have all 12 chords, and Passamezzo Antico its ninth; they used to stop at 8.
+ The loop end moves along when you add a chord to an empty slot past it, so the new chord is heard. Import puts the loop end on its last chord.
+ Undo and Redo now include the loop end.
+ The dice fills every empty slot, or up to the loop end if you set one yourself. Its right-click menu has 16 Slots as a length.
+ Help: the number of slots, how to clear a slot (Shift+Right-Click) and the loop end are described correctly now.
+ In the TK ChordGun window only; Classic keeps 8 slots. A preset with more than 8 chords loads its first 8 there.

3.1.1

[Themes]
+ New theme TK Theme (gear menu > Theme): follows the look, accent and colours of the TK Theme you have loaded, also while ChordGun is open. The piano keys stay ivory and black. Needs TK Theme, with its Settings window opened once; without it you see Studio.
+ In the TK ChordGun window only; Classic keeps its six themes. The theme you use now stays as it is.

3.1.0

[Rhythm]
+ New Rhythm card beside the chord display: the progression plays in a rhythm instead of holding each chord for its whole slot. It works for Play and for Insert alike, so what you hear is what Insert writes. Requested by Steve.
+ Twelve rhythms: Full (as before); steady ones - Half, Quarters, 8ths, 16ths, Triplets; off the beat - Off-beat, Charleston, Tresillo; bass and chord - Bass + off, Oom-pah, Waltz. Click the card for the next rhythm, right-click to pick one from the list. The card draws the pattern, and its tooltip explains each rhythm.
+ The pattern repeats over each slot and stops at the slot's end; a slot shorter than its pattern plays in full. The bass rhythms play the Bass button's note (with Bass off, the root an octave down) and leave it out of the chord. Strum, Arp, velocity and Tight Timing work inside the rhythm.
+ With a rhythm and without Tight Timing, the notes play from a timed list, so Strum and Arp do not hold up the window while they play.
+ Rhythm is in the TK ChordGun window only; Classic always plays Full.

[Window]
+ The window responds faster: values that were read and worked out again for every button on every frame (stored chords, colours, font choice, sizes) are now kept until they change. Moving the window by its title bar follows the mouse in the same frame instead of one frame behind. Classic gains from the stored chords part too.
+ The trigger preset name in the chord display is cut short with ".." instead of running into the track name.

[Progression / Tight Timing]
+ The Tight Timing engine is now version 4: up to 48 notes a slot (was 12), which the rhythms need. The engine on your track is replaced automatically the first time you play. Each engine now shows its version as a parameter, so ChordGun recognises an old copy on the track itself; before, an old copy could stay and play the pattern on every fourth chord only. If REAPER keeps running the old engine anyway, ChordGun says so in the ReaScript console and plays without Tight Timing until you restart REAPER. Applies to Classic as well.

Older versions: see the header of TK_ChordGun_Classic.lua.
]]

-- The ReaImGui frontend of TK ChordGun. Music logic lives in TK_ChordGun_Core.lua,
-- shared with the Classic gfx window in TK_ChordGun_Classic.lua.
--
-- How this file was built (see Midi/_dev/ChordGun/PLAN.md): it started as a
-- copy of the Classic interface code on ReaImGui's gfx2imgui translation layer,
-- then every part was replaced by real ReaImGui code, each checked against the
-- parity list. gfx2imgui is gone: the window below is plain ReaImGui. What is
-- still called `gfx` is a small table with the window's size, mouse and keys,
-- filled from ImGui at the start of every frame, so the code that polls
-- gfx.mouse_x / gfx.mouse_cap / gfx.w (as Classic does) runs unchanged.

if not reaper.ImGui_GetBuiltinPath then
  reaper.MB("TK ChordGun (ReaImGui) needs the ReaImGui extension, version 0.10 or newer.\n\n" ..
    "Install it with ReaPack: Extensions > ReaPack > Browse packages > ReaImGui.\n\n" ..
    "TK ChordGun Classic (TK_ChordGun_Classic.lua) works without it.", "TK ChordGun", 0)
  return
end

-- ReaImGui's own imgui.lua sets the API version; keep our package.path.
local cgSavedPackagePath = package.path
package.path = reaper.ImGui_GetBuiltinPath() .. "/?.lua;" .. package.path
local cgImGuiOk, cgImGuiErr = pcall(function() ImGui = require("imgui")("0.10") end)
package.path = cgSavedPackagePath
if not cgImGuiOk then
  reaper.MB("TK ChordGun (ReaImGui) needs ReaImGui 0.10 or newer.\n\n" ..
    "Update it with ReaPack: Extensions > ReaPack > Synchronize packages.\n\n" ..
    "(" .. tostring(cgImGuiErr) .. ")", "TK ChordGun", 0)
  return
end

-- The window. It does what gfx2imgui did for ChordGun, without the drawing
-- layer: same window flags, same dock codes (gfx.dock), same mouse_cap rules,
-- same key queue (gfx.getchar). Everything ChordGun reads from gfx is set here
-- once per frame (cgWin.beginFrame); ImGui parts draw in place (gfx.imgui).
local CG_MACOS = reaper.GetOS():find("OSX") ~= nil
gfx = { w = 0, h = 0, x = 0, y = 0, mouse_x = 0, mouse_y = 0, mouse_cap = 0,
  mouse_wheel = 0, mouse_hwheel = 0, clear = 0 }
cgWin = { name = "", dock = 0, posX = 0, posY = 0, buttons = 0, chars = {},
  visible = false, closed = false, wantClose = false }

-- A gfx call that was left behind does nothing; it says so once.
setmetatable(gfx, { __index = function(t, k)
  local f = function() return 0 end
  rawset(t, k, f)
  reaper.ShowConsoleMsg("TK ChordGun (ReaImGui): gfx." .. tostring(k) .. " is not used any more\n")
  return f
end })

-- gfx.init sizes the whole window, but gfx.w/gfx.h and the stored position
-- are the content area below the title bar. ChordGun saves and restores its
-- size and position and keeps a fixed aspect ratio, so without correction the
-- window would shrink and creep down by a title bar on every start or resize.
-- The chrome is measured each frame from inside the window and remembered for
-- the first gfx.init of the next session.
local CG_IMGUI_SECTION = "TK_ChordGun_ImGui"
local cgChrome = { dx = 0, dy = 0, dw = 0, dh = 0 }
do
  local dx, dy, dw, dh = reaper.GetExtState(CG_IMGUI_SECTION, "chrome"):match("^(-?[%d%.]+),(-?[%d%.]+),(-?[%d%.]+),(-?[%d%.]+)$")
  if dx then cgChrome = { dx = tonumber(dx), dy = tonumber(dy), dw = tonumber(dw), dh = tonumber(dh) } end
end

local function cgMeasureChrome(ctx)
  if ImGui.IsWindowDocked(ctx) then return end
  local ww, wh = ImGui.GetWindowSize(ctx)
  local dw, dh = ww - gfx.w, wh - gfx.h
  local wx, wy = ImGui.GetWindowPos(ctx)
  local nwx, nwy = ImGui.PointConvertNative(ctx, wx, wy, true)
  local ncx, ncy = ImGui.PointConvertNative(ctx, wx + dw, wy + dh, true)
  local dx, dy = ncx - nwx, ncy - nwy
  if dx ~= cgChrome.dx or dy ~= cgChrome.dy or dw ~= cgChrome.dw or dh ~= cgChrome.dh then
    cgChrome = { dx = dx, dy = dy, dw = dw, dh = dh }
    reaper.SetExtState(CG_IMGUI_SECTION, "chrome", ("%g,%g,%g,%g"):format(dx, dy, dw, dh), true)
  end
end

-- gfx.dock codes: bit 0 = docked, bits 8-11 = which REAPER docker
local function cgSetDock(v)
  if ImGui.GetConfigVar(cgWin.ctx, ImGui.ConfigVar_Flags) & ImGui.ConfigFlags_DockingEnable == 0 then return end
  cgWin.dock = v & 0xf01
  cgWin.wantDock = (v & 1) == 1 and ~(v >> 8 & 0xf) or 0
end

-- The first call creates the window. Later calls with a name only rename it
-- (as gfx2imgui); gfx.init("", w, h) resizes it.
function gfx.init(name, width, height, dockstate, xpos, ypos)
  if not cgWin.ctx then
    cgWin.name = tostring(name or "")
    local ctx = ImGui.CreateContext("TK ChordGun", ImGui.ConfigFlags_NoSavedSettings)
    cgWin.ctx = ctx
    -- no OS frame: ChordGun draws its own title bar (cgUI.titleBar)
    ImGui.SetConfigVar(ctx, ImGui.ConfigVar_ViewportsNoDecoration, 1)
    if ImGui.ConfigVar_WindowsResizeFromEdges then ImGui.SetConfigVar(ctx, ImGui.ConfigVar_WindowsResizeFromEdges, 1) end
    ImGui.SetConfigVar(ctx, ImGui.ConfigVar_DockingNoSplit, 1)
    local flags = ImGui.GetConfigVar(ctx, ImGui.ConfigVar_Flags)
    ImGui.SetConfigVar(ctx, ImGui.ConfigVar_Flags, flags & ~ImGui.ConfigFlags_NavEnableKeyboard)
    cgSetDock(math.floor(tonumber(dockstate) or 0))
  elseif name and #name > 0 then
    cgWin.name = name
    return 1
  end
  if width and height then
    -- gfx.w/gfx.h are the content at once (the window gets the chrome on top),
    -- so the rest of this frame sees the size it asked for
    gfx.w, gfx.h = math.max(16, math.floor(width)), math.max(16, math.floor(height))
    cgWin.wantSize = { w = gfx.w + cgChrome.dw, h = gfx.h + cgChrome.dh }
  end
  if xpos and ypos then
    cgWin.posX, cgWin.posY = math.floor(xpos - cgChrome.dx), math.floor(ypos - cgChrome.dy)
    cgWin.wantPos = { x = cgWin.posX, y = cgWin.posY }
  end
  return 1
end

-- gfx.dock(v[, x, y, w, h]): v >= 0 docks/undocks; returns the dock code and
-- the content's screen position and size
function gfx.dock(v, ...)
  local n = select("#", ...)
  v = math.floor(tonumber(v) or 0)
  if v >= 0 then
    if not cgWin.ctx then
      local rv = {}
      for i = 1, math.min(n + 1, 5) do rv[i] = 0 end
      return table.unpack(rv)
    end
    cgSetDock(v)
  end
  return cgWin.dock, table.unpack({ cgWin.posX, cgWin.posY, gfx.w, gfx.h }, 1, math.min(n, 4))
end

function gfx.quit()
  cgWin.closed = true
  return 0
end

-- nothing to do: the frame ends in main (cgWin.endFrame)
function gfx.update() end

-- Run callback(ctx, draw_list) with the ImGui cursor at gfx.x, gfx.y of the
-- window, as gfx2imgui did. Not while the window is hidden (a docker tab
-- behind another); the interface logic still runs then.
function gfx.imgui(callback)
  if not cgWin.visible then return 0 end
  local ctx = cgWin.ctx
  ImGui.SetCursorScreenPos(ctx, cgWin.screenX + math.floor(gfx.x), cgWin.screenY + math.floor(gfx.y))
  ImGui.BeginGroup(ctx)
  callback(ctx, cgWin.drawList)
  ImGui.EndGroup(ctx)
  return 0
end

-- gfx.getchar codes for keys that type no character (as gfx / gfx2imgui)
local CG_KEYMAP = (function()
  local function c(name)
    local char, len = 0, math.min(4, #name)
    for i = 1, len do char = char | (name:sub(i, i):byte() << (len - i) * 8) end
    return char
  end
  local a = string.byte
  local map = {
    [0x08] = { ImGui.Key_Backspace }, [0x0d] = { ImGui.Key_Enter, ImGui.Key_KeypadEnter },
    [0x1b] = { ImGui.Key_Escape }, [0x09] = { ImGui.Key_Tab },
    [c "home"] = { ImGui.Key_Home }, [c "up"] = { ImGui.Key_UpArrow }, [c "pgup"] = { ImGui.Key_PageUp },
    [c "left"] = { ImGui.Key_LeftArrow }, [c "rght"] = { ImGui.Key_RightArrow }, [c "end"] = { ImGui.Key_End },
    [c "down"] = { ImGui.Key_DownArrow }, [c "pgdn"] = { ImGui.Key_PageDown },
    [c "ins"] = { ImGui.Key_Insert }, [c "del"] = { ImGui.Key_Delete },
    [a "'"] = { ImGui.Key_Apostrophe }, [a "\\"] = { ImGui.Key_Backslash }, [a ","] = { ImGui.Key_Comma },
    [a "`"] = { ImGui.Key_GraveAccent }, [a "+"] = { ImGui.Key_KeypadAdd }, [a "*"] = { ImGui.Key_KeypadMultiply },
    [a "["] = { ImGui.Key_LeftBracket }, [a "]"] = { ImGui.Key_RightBracket }, [a ";"] = { ImGui.Key_Semicolon },
    [a " "] = { ImGui.Key_Space }, [a "="] = { ImGui.Key_Equal, ImGui.Key_KeypadEqual },
    [a "."] = { ImGui.Key_Period, ImGui.Key_KeypadDecimal }, [a "/"] = { ImGui.Key_Slash, ImGui.Key_KeypadDivide },
    [a "-"] = { ImGui.Key_Minus, ImGui.Key_KeypadSubtract },
  }
  for i = 1, 12 do map[c("f" .. i)] = { ImGui["Key_F" .. i] } end
  for i = 0, 25 do local v = a("a") + i map[v] = { ImGui["Key_" .. string.char(v):upper()] } end
  for i = 0, 9 do map[a("0") + i] = { ImGui["Key_" .. i], ImGui["Key_Keypad" .. i] } end
  return map
end)()
-- Ctrl / Ctrl+Alt / Alt + a letter: gfx's control codes
local CG_CHAR_MOD_MASK = ImGui.Mod_Ctrl | ImGui.Mod_Alt
local CG_CHAR_MOD_BASE = { [ImGui.Mod_Ctrl] = 0x001, [CG_CHAR_MOD_MASK] = 0x101, [ImGui.Mod_Alt] = 0x141 }
local CG_MOUSE_BUTTONS = { { ImGui.MouseButton_Left, 1 }, { ImGui.MouseButton_Right, 2 }, { ImGui.MouseButton_Middle, 64 } }
local CG_KEY_MODS = { { ImGui.Mod_Ctrl, 4 }, { ImGui.Mod_Shift, 8 }, { ImGui.Mod_Alt, 16 }, { ImGui.Mod_Super, 32 } }

local function cgPushChar(c)
  local q = cgWin.chars
  if #q >= 16 then table.remove(q, 1) end -- gfx2imgui kept the last 16
  q[#q + 1] = c
end

-- Begin the window and read this frame's size, position, dock state, mouse
-- and keys into gfx. main calls it first thing every frame.
function cgWin.beginFrame()
  cgWin.visible = false
  local ctx = cgWin.ctx
  if cgWin.closed or not ctx then return end
  if not reaper.EnumProjects(0) then return end -- REAPER is quitting

  if cgWin.wantDock then
    ImGui.SetNextWindowDockID(ctx, cgWin.wantDock)
    -- docking: forget a pending position and size; undocking keeps them
    if cgWin.wantDock ~= 0 then cgWin.wantPos, cgWin.wantSize = nil, nil end
    cgWin.wantDock = nil
  end
  if cgWin.wantPos then
    local x, y = ImGui.PointConvertNative(ctx, cgWin.wantPos.x, cgWin.wantPos.y)
    if CG_MACOS then y = y - (cgWin.wantSize and cgWin.wantSize.h or gfx.h) end
    ImGui.SetNextWindowPos(ctx, x, y)
    cgWin.wantPos = nil
  end
  if cgWin.wantSize then
    ImGui.SetNextWindowSize(ctx, cgWin.wantSize.w, cgWin.wantSize.h)
    cgWin.wantSize = nil
  end
  cgUI.dragNow(ctx, cgWin)
  if cgWin.movePos then -- dragged by its title bar
    ImGui.SetNextWindowPos(ctx, cgWin.movePos.x, cgWin.movePos.y)
    cgWin.movePos = nil
  end

  -- gfx.clear is a native colour (0xBBGGRR)
  local c = math.max(0, math.floor(gfx.clear or 0))
  local bg = (c >> 8 & 0xff00) | (c << 8 & 0xff0000) | (c << 24 & 0xff000000) | 0xff
  local flags = ImGui.WindowFlags_NoScrollbar | ImGui.WindowFlags_NoScrollWithMouse
  -- undocked, only ChordGun's own title bar moves it; docked, dragging the
  -- tab undocks it
  if cgWin.dock & 1 == 0 then flags = flags | ImGui.WindowFlags_NoMove | ImGui.WindowFlags_NoTitleBar end
  -- the title bar's pin: on top of other windows (floating only)
  if cgWin.topMost and cgWin.dock & 1 == 0 then flags = flags | ImGui.WindowFlags_TopMost end
  local colours = cgUI.pushWindowColours(ctx, bg)
  ImGui.PushStyleVar(ctx, ImGui.StyleVar_WindowPadding, 0, 0)
  ImGui.PushStyleVar(ctx, ImGui.StyleVar_ChildBorderSize, 0)
  local visible, open = ImGui.Begin(ctx, cgWin.name .. "###TK_ChordGun", true, flags)
  ImGui.PopStyleVar(ctx, 2)
  ImGui.PopStyleColor(ctx, colours)
  if open == false then cgWin.wantClose = true end
  if not visible then
    -- hidden: no clicks, no wheel; the logic (triggers, playback) still runs
    cgWin.buttons = 0
    gfx.mouse_cap, gfx.mouse_wheel, gfx.mouse_hwheel = 0, 0, 0
    return
  end
  cgWin.visible = true
  cgWin.drawList = ImGui.GetWindowDrawList(ctx)
  if not ImGui.IsWindowDocked(ctx) then
    if cgUI.titleBar(ctx, cgWin, "ChordGun", true, cgMainTitleButtons and cgMainTitleButtons()) then cgWin.wantClose = true end
  end

  -- size: the window minus its title bar or docker tab bar
  local ww, wh = ImGui.GetWindowSize(ctx)
  local sx, sy = ImGui.GetCursorScreenPos(ctx)
  local wx, wy = ImGui.GetWindowPos(ctx)
  cgWin.screenX, cgWin.screenY = sx, sy
  local px, py = sx, sy
  if CG_MACOS then py = py + wh end
  cgWin.posX, cgWin.posY = ImGui.PointConvertNative(ctx, px, py, true)
  gfx.w, gfx.h = ww - (sx - wx), wh - (sy - wy)
  if ImGui.IsWindowDocked(ctx) then
    cgWin.dock = 1 | (~ImGui.GetWindowDockID(ctx) << 8)
  else
    cgWin.dock = cgWin.dock & ~1 -- keep which docker it was in
  end
  cgMeasureChrome(ctx)

  -- mouse: a button counts from a press inside the window until it is up
  -- (dragging out keeps it); position relative to the content's corner
  local hovered = ImGui.IsWindowHovered(ctx, ImGui.HoveredFlags_ChildWindows)
  local mx, my = ImGui.GetMousePos(ctx)
  gfx.mouse_x, gfx.mouse_y = mx - sx, my - sy
  gfx.mouse_wheel, gfx.mouse_hwheel = 0, 0
  if hovered then
    local wv, wh2 = ImGui.GetMouseWheel(ctx)
    gfx.mouse_wheel, gfx.mouse_hwheel = (wv or 0) * 120, (wh2 or 0) * 120
  end
  for _, b in ipairs(CG_MOUSE_BUTTONS) do
    -- not on the title bar, nor when ImGui resizes the window (grip, edges)
    if hovered and my >= sy and not ImGui.IsAnyItemActive(ctx) and ImGui.IsMouseClicked(ctx, b[1]) then cgWin.buttons = cgWin.buttons | b[2] end
    if not ImGui.IsMouseDown(ctx, b[1]) then cgWin.buttons = cgWin.buttons & ~b[2] end
  end
  local cap = cgWin.buttons
  local mods = ImGui.GetKeyMods(ctx)
  for _, m in ipairs(CG_KEY_MODS) do
    if mods & m[1] ~= 0 then cap = cap | m[2] end
  end
  gfx.mouse_cap = cap

  -- keys: typed characters first; keys without a character only when none
  -- was typed this frame. The window keeps the keyboard while it has focus,
  -- so REAPER's own shortcuts (Space = play) do not fire as well.
  ImGui.SetNextFrameWantCaptureKeyboard(ctx, true)
  -- keys typed in the Circle of Fifths or Help window are their own (Esc closes them)
  if (cgFifths and cgFifths.focused) or (cgHelp and cgHelp.focused) then return end
  local typed = false
  for i = 0, 63 do
    local rv, ch = ImGui.GetInputQueueCharacter(ctx, i)
    if not rv then break end
    typed = true
    local legacy = ch
    if legacy > 255 then legacy = legacy | (string.byte("u") << 24) end
    cgPushChar(legacy | (ch << 32))
  end
  if not typed then
    if CG_MACOS and mods & ImGui.Mod_Super ~= 0 then mods = mods | ImGui.Mod_Ctrl end
    local base = CG_CHAR_MOD_BASE[mods & CG_CHAR_MOD_MASK]
    for code, keys in pairs(CG_KEYMAP) do
      for _, k in ipairs(keys) do
        if ImGui.IsKeyPressed(ctx, k) then
          local out = code
          if base and k >= ImGui.Key_A and k <= ImGui.Key_Z then out = base + (k - ImGui.Key_A) end
          cgPushChar(out)
        end
      end
    end
  end
end

-- End the window (only when Begin said it is visible: ReaImGui ends a hidden
-- one itself). The cursor goes back to the corner so ImGui does not take the
-- parts' positions as content to grow the window for.
function cgWin.endFrame()
  if not cgWin.visible then return end
  cgWin.visible = false
  local ctx = cgWin.ctx
  ImGui.SetCursorScreenPos(ctx, cgWin.screenX, cgWin.screenY)
  ImGui.Dummy(ctx, 0, 0)
  ImGui.End(ctx)
end

-- Actions from ImGui parts (a button press, a menu choice) are noticed while
-- ImGui draws, inside gfx.update. They run at the start of the next frame
-- instead (main calls cgRunLater), outside the drawing, where Classic's
-- handlers ran too: before the elements of that frame are updated.
-- Handlers read gfx.mouse_cap (Ctrl+right-click on ARP, plain right-click
-- only, ...), so each action runs with the mouse_cap of the moment it was
-- noticed, not the one of the next frame (the button may be up by then).
local cgLaterQueue = {}
function cgLater(fn, cap)
  cgLaterQueue[#cgLaterQueue + 1] = { fn = fn, cap = cap or gfx.mouse_cap }
end
function cgRunLater()
  if #cgLaterQueue == 0 then return end
  local queue = cgLaterQueue
  cgLaterQueue = {}
  local nowCap = gfx.mouse_cap
  for _, job in ipairs(queue) do
    gfx.mouse_cap = job.cap
    job.fn()
  end
  gfx.mouse_cap = nowCap
end

-- Menus. The interface code builds gfx.showmenu strings ("!checked", "#grey",
-- ">submenu", "<last in submenu", empty = separator); they are shown as ImGui
-- popups. A popup does not block like gfx.showmenu, so the code that used the
-- result runs as a callback once an item is chosen (never on dismiss; no
-- ChordGun menu acts on 0). Numbering follows REAPER: separators and submenu
-- headers do not count, grey items do.
local cgMenu = { frame = 0, closedFrame = -100 }

local function cgParseMenu(str)
  local root = {}
  local stack = { root }
  local index = 0
  for field in (str .. "|"):gmatch("(.-)|") do
    local flags, text = field:match("^([#!<>]*)(.*)$")
    local level = stack[#stack]
    if flags:find(">", 1, true) then
      local sub = { label = text, items = {}, disabled = flags:find("#", 1, true) ~= nil }
      level[#level + 1] = sub
      stack[#stack + 1] = sub.items
    else
      if text == "" then
        level[#level + 1] = { separator = true }
      else
        index = index + 1
        level[#level + 1] = { label = text, index = index,
          checked = flags:find("!", 1, true) ~= nil, disabled = flags:find("#", 1, true) ~= nil }
      end
      if flags:find("<", 1, true) and #stack > 1 then stack[#stack] = nil end
    end
  end
  return root
end

-- "##" in an ImGui label hides the rest of it (preset names, chord names)
local function cgMenuLabel(text) return (text:gsub("##", "#\u{200B}#")) end

local function cgDrawMenuItems(ctx, items)
  local first, last = 1, #items
  while last > 0 and items[last].separator do last = last - 1 end
  while first <= last and items[first].separator do first = first + 1 end
  local prevSeparator = false
  for n = first, last do
    local item = items[n]
    ImGui.PushID(ctx, n)
    if item.separator then
      if not prevSeparator then ImGui.Separator(ctx) end
      prevSeparator = true
    else
      prevSeparator = false
      if item.items then
        if ImGui.BeginMenu(ctx, cgMenuLabel(item.label), not item.disabled) then
          cgDrawMenuItems(ctx, item.items)
          ImGui.EndMenu(ctx)
        end
      elseif ImGui.MenuItem(ctx, cgMenuLabel(item.label), nil, item.checked, not item.disabled) then
        cgMenu.choice = item.index
      end
    end
    ImGui.PopID(ctx)
  end
end

local function cgMenuFrame(ctx)
  if cgMenu.pending then
    cgMenu.items, cgMenu.onSelect, cgMenu.cap = cgMenu.pending.items, cgMenu.pending.onSelect, cgMenu.pending.cap
    cgMenu.pending = nil
    ImGui.OpenPopup(ctx, "cgMenu")
  end
  if not cgMenu.items then return end
  if ImGui.BeginPopup(ctx, "cgMenu") then
    if ImGui.IsKeyPressed(ctx, ImGui.Key_Escape) then ImGui.CloseCurrentPopup(ctx) end
    cgDrawMenuItems(ctx, cgMenu.items)
    ImGui.EndPopup(ctx)
    -- closed this frame (Esc) without a choice: done now, not a frame later
    if not cgMenu.choice and not ImGui.IsPopupOpen(ctx, "cgMenu") then cgMenu.items = nil end
  else
    cgMenu.items = nil -- Esc or a click outside
  end
  if cgMenu.choice then
    local onSelect, index = cgMenu.onSelect, cgMenu.choice
    -- as after gfx.showmenu: mouse_cap still that of the click that opened it
    if onSelect then cgLater(function() onSelect(index) end, cgMenu.cap) end
    cgMenu.items, cgMenu.choice = nil, nil
  end
  if cgMenu.items then
    cgMenu.wasOpen = true
  else
    if cgMenu.wasOpen then
      -- closed by a click beside it: the gfx parts may not get that click
      -- (cgMenuMouseGuard); an item is chosen on release, so no hold then
      cgMenu.holdMouse = ImGui.IsMouseDown(ctx, ImGui.MouseButton_Left)
        or ImGui.IsMouseDown(ctx, ImGui.MouseButton_Right)
      cgMenu.wasOpen = false
    end
    cgMenu.onSelect = nil
    cgMenu.closedFrame = cgMenu.frame
  end
end

-- The window mouse (gfx.mouse_*, cgWin.beginFrame) counts a popup as part of
-- the window, as gfx2imgui did, so without this a click on a menu item also
-- reaches the polling parts under it (slots, wheel) or a chord button.
-- Classic's gfx.showmenu holds everything up; here the window mouse is gone
-- while a menu is open, and after a click beside it until the button is up.
-- main calls this at the start of every frame.
-- true while ImGui elements that act on "button down" (chord grid) must not
-- take a press either: a menu open, or the click that closed one still held
function cgMenuMouseBlocked()
  return (cgMenu.items or cgMenu.pending or cgMenu.holdMouse) and true or false
end

function cgMenuMouseGuard()
  local block = cgMenu.items or cgMenu.pending
  if not block and cgMenu.holdMouse then
    if gfx.mouse_cap & 3 == 0 then cgMenu.holdMouse = false else block = true end
  end
  if not block then return end
  gfx.mouse_cap = gfx.mouse_cap & ~3
  gfx.mouse_x, gfx.mouse_y = -100000, -100000
  gfx.mouse_wheel, gfx.mouse_hwheel = 0, 0
end

-- Replaces gfx.showmenu: opens the popup at the mouse, onSelect(index) runs
-- at the start of the next frame once an item is chosen.
function cgOpenMenu(menuString, onSelect)
  cgMenu.pending = { items = cgParseMenu(menuString), onSelect = onSelect, cap = gfx.mouse_cap }
end

-- TK_ChordGun_Core.lua opens its menus (presets, templates) through this
function cgShowMenu(menuString, onSelect)
  cgOpenMenu(menuString, onSelect)
  return 0
end

-- gfx.getchar(): the next key (0 = none, -1 = the window was closed). Keys
-- pressed in an open menu belong to the menu, as with gfx.showmenu: Esc there
-- must not close ChordGun, Space must not stop the notes.
function gfx.getchar()
  if not cgWin.ctx or cgWin.closed or cgWin.wantClose then return -1, 0 end
  local c = table.remove(cgWin.chars, 1)
  if not c then return 0, 0 end
  if cgMenu.items or cgMenu.pending or cgMenu.frame - cgMenu.closedFrame <= 2 then return 0, 0 end
  return c & 0xFFFFFFFF, c >> 32
end

-- Called once per frame from Interface:update, after the elements: the menu
-- popup, inside the window.
function cgImGuiFrame()
  cgMenu.frame = cgMenu.frame + 1
  local x, y = gfx.x, gfx.y
  gfx.x, gfx.y = 0, 0
  gfx.imgui(cgMenuFrame)
  gfx.x, gfx.y = x, y
end

local alwaysOnTopEnabled = (reaper.GetExtState("TK_ChordGun", "alwaysOnTop") == "true")
-- the title bar's pin and lock (the ImGui window flags read these)
cgWin.topMost = alwaysOnTopEnabled
cgWin.locked = reaper.GetExtState("TK_ChordGun_ImGui", "lockPosition") == "1"
package.path = debug.getinfo(1,"S").source:match[[^@?(.*[\/])[^\/]-$]] .."?.lua;".. package.path
local Data = require("TK_ChordGun_Data")



function getDynamicBaseWidth()
  return 1090
end

local fontScale = tonumber(reaper.GetExtState("TK_ChordGun", "fontScale")) or 1.25

function fontSize(value)
  return math.floor((s(value) * fontScale) + 0.5)
end



function sx(value)
	if gfx.w == 0 then
		return value * 2.0
	end
	if gfx.w ~= cgSxW then cgSxW, cgSxF = gfx.w, gfx.w / getDynamicBaseWidth() end
  return math.floor((value * cgSxF) + 0.5)
end


function sy(value)
	if gfx.h == 0 then
		return value * 2.0
	end
	if gfx.h ~= cgSyH then cgSyH, cgSyF = gfx.h, gfx.h / baseHeight end
  return math.floor((value * cgSyF) + 0.5)
end


-- Make-over (slots): each chord row gives at least 1 px to the slot row
-- (12 rows: +12 px or more), so the piano, the buttons below and the window
-- stay put. Not sy(37): at many sizes sy(37) rounds to the same pixel as
-- sy(38) (e.g. scale 0.88: both 33), and then nothing moved at all.
function cgChordRowHeight() return sy(38) - math.max(1, sy(1)) end
-- The height of the whole slot area. With two rows of slots the grid shows
-- fewer rows (cgSetSlotRows); their room is added here, so everything below
-- stays where it was.
function cgSlotHeight()
	local rowH = cgChordRowHeight()
	return sy(50) + 12 * (sy(38) - rowH) + (12 - maxVisibleRows) * (rowH + sx(2))
end

-- s/sx/sy run thousands of times a frame: the factor is worked out again
-- only when the window size changes (cgScaleW/H)
function s(value)
	if gfx.w == 0 or gfx.h == 0 then
		return value * 2.0
	end
	if gfx.w ~= cgScaleW or gfx.h ~= cgScaleH then
		cgScaleW, cgScaleH = gfx.w, gfx.h
		cgScaleX, cgScaleY = gfx.w / getDynamicBaseWidth(), gfx.h / baseHeight
		cgScaleXY = (cgScaleX + cgScaleY) / 2
	end
  return math.floor((value * cgScaleXY) + 0.5)
end



local pendingTooltips = {}

function queueTooltip(text, x, y)
	pendingTooltips = {text = text, x = x, y = y}
end

function renderPendingTooltips()
	if pendingTooltips.text then
		drawTooltip(pendingTooltips.text, pendingTooltips.x, pendingTooltips.y)
		pendingTooltips = {}
	end
end


function renderMidiLearnOverlay()
	local now = reaper.time_precise and reaper.time_precise() or 0
	local listening = midiTriggerLearnTarget ~= nil
	local confirming = midiLearnConfirmUntil ~= nil and now < midiLearnConfirmUntil

	if not listening and not confirming then
		if midiLearnConfirmUntil ~= nil and now >= midiLearnConfirmUntil then
			midiLearnConfirmUntil = nil
			midiLearnConfirmNote = nil
		end
		return
	end

	local lines = {}
	local warningFirstLine, warningLastLine
	if listening then
		local target = midiTriggerLearnTarget
		lines[#lines + 1] = "Listening for MIDI note..."
		if target.isColumn then
			lines[#lines + 1] = "Target: Column " .. tostring(target.columnIndex)
		else
			lines[#lines + 1] = "Target: Chord (degree " .. tostring(target.scaleNoteIndex) .. ")"
		end
		lines[#lines + 1] = "Press any key on your MIDI device."
		if not midiTriggerEnabled then
			lines[#lines + 1] = ""
			warningFirstLine = #lines + 1
			lines[#lines + 1] = "MIDI Trigger is currently OFF."
			-- The icon is not in the top bar; it sits in the small column at the
			-- right of the chord display, between the dice and the pin.
			lines[#lines + 1] = "Enable the connector icon to make triggers fire."
			lines[#lines + 1] = "It is right of the chord display, under the dice."
			warningLastLine = #lines
		end
		lines[#lines + 1] = ""
		lines[#lines + 1] = "(Press Esc or click to cancel)"
	else
		lines[#lines + 1] = "Assigned: " .. getMidiNoteName(midiLearnConfirmNote)
	end

	-- drawn with ImGui on top of everything, in Classic's place and colours
	local size, padding, winW, winH = fontSize(14), s(16), gfx.w, gfx.h
	local pulse = 0.5 + 0.5 * math.sin(now * 6)
	cgUI.overlay(function(ctx, dl, ox, oy)
		local maxW, lineH, widths = 0, 0, {}
		for i = 1, #lines do
			local w, h = cgUI.textSize(ctx, lines[i] ~= "" and lines[i] or " ", "Arial", size)
			widths[i] = lines[i] ~= "" and w or 0
			if w > maxW then maxW = w end
			if h > lineH then lineH = h end
		end
		local boxW = math.floor(maxW + padding * 2)
		local boxH = math.floor(lineH * #lines + padding * 2)
		local boxX = math.floor((winW - boxW) / 2)
		local boxY = math.floor((winH - boxH) / 2)

		cgUI.gfxRect(dl, ox, oy, boxX, boxY, boxW, boxH, cgUI.rgb(0, 0, 0, 0.85))
		local edge = listening and cgUI.rgb(0.35 + 0.45 * pulse, 0.65 + 0.25 * pulse, 1, 1)
			or cgUI.rgb(0.3, 0.9, 0.45, 1)
		cgUI.gfxRect(dl, ox, oy, boxX, boxY, boxW, boxH, edge, false)
		cgUI.gfxRect(dl, ox, oy, boxX + 1, boxY + 1, boxW - 2, boxH - 2, edge, false)

		for i = 1, #lines do
			if lines[i] ~= "" then
				local col
				if not listening then
					col = cgUI.rgb(0.6, 1, 0.72, 1)
				elseif warningFirstLine and i >= warningFirstLine and i <= warningLastLine then
					col = cgUI.rgb(1, 0.75, 0.3, 1)
				else
					col = cgUI.rgb(0.95, 0.95, 0.95, 1)
				end
				cgUI.drawText(ctx, dl, ox + boxX + math.floor((boxW - widths[i]) / 2),
					oy + boxY + padding + (i - 1) * lineH, lines[i], col, "Arial", size)
			end
		end
	end)

	if listening and mouseButtonIsNotPressedDown and leftMouseButtonIsHeldDown() then
		mouseButtonIsNotPressedDown = false
		midiTriggerLearnTarget = nil
	end
end

dropdownBlocksInput = false

function mouseIsHoveringOver(element)
	if dropdownBlocksInput then return false end

	local x = gfx.mouse_x
	local y = gfx.mouse_y

	local isInHorizontalRegion = (x >= element.x and x < element.x+element.width)
	local isInVerticalRegion = (y >= element.y and y < element.y+element.height)
	return isInHorizontalRegion and isInVerticalRegion
end

function drawTooltip(text, x, y)

	local padding = s(6)
	local offsetX = s(12)
	local offsetY = s(12)

	local size, winW, winH = fontSize(12), gfx.w, gfx.h

	local lines = {}
	for line in tostring(text):gmatch("([^\n]*)\n?") do
		lines[#lines + 1] = line
	end
	if #lines > 0 and lines[#lines] == "" then lines[#lines] = nil end
	if #lines == 0 then lines[1] = "" end

	-- drawn with ImGui on top of everything; same place, size and colours as
	-- Classic (beside the mouse, turned and kept inside the window)
	cgUI.overlay(function(ctx, dl, ox, oy)
		local maxW, lineH = 0, 0
		for i = 1, #lines do
			local w, h = cgUI.textSize(ctx, lines[i] ~= "" and lines[i] or " ", "Arial", size)
			if lines[i] ~= "" and w > maxW then maxW = w end
			if h > lineH then lineH = h end
		end

		local boxWidth = math.floor(maxW + padding * 2)
		local boxHeight = math.floor(lineH * #lines + padding * 2)

		local tooltipX = x + offsetX
		local tooltipY = y + offsetY
		if tooltipX + boxWidth > winW then tooltipX = x - boxWidth - offsetX end
		if tooltipY + boxHeight > winH then tooltipY = y - boxHeight - offsetY end
		if tooltipX < 0 then tooltipX = 0 end
		if tooltipY < 0 then tooltipY = 0 end
		if tooltipX + boxWidth > winW then tooltipX = winW - boxWidth end
		if tooltipY + boxHeight > winH then tooltipY = winH - boxHeight end

		cgUI.gfxRect(dl, ox, oy, tooltipX, tooltipY, boxWidth, boxHeight, cgUI.themeColor("tooltipBg"))
		cgUI.gfxRect(dl, ox, oy, tooltipX, tooltipY, boxWidth, boxHeight, cgUI.themeColor("tooltipBorder"), false)
		local col = cgUI.themeColor("tooltipText")
		for i = 1, #lines do
			if lines[i] ~= "" then
				cgUI.drawText(ctx, dl, ox + tooltipX + padding, oy + tooltipY + padding + (i - 1) * lineH,
					lines[i], col, "Arial", size)
			end
		end
	end)
end

function setPositionAtMouseCursor()

  gfx.x = gfx.mouse_x
  gfx.y = gfx.mouse_y
end

function leftMouseButtonIsHeldDown()
  return gfx.mouse_cap & 1 == 1
end

function leftMouseButtonIsNotHeldDown()
  return gfx.mouse_cap & 1 ~= 1
end

function rightMouseButtonIsHeldDown()
  return gfx.mouse_cap & 2 == 2
end


function windowIsDocked()
	return gfx.dock(-1) > 0
end

function windowIsNotDocked()
	return not windowIsDocked()
end



-- Everything that is not drawing lives in TK_ChordGun_Core.lua, shared with the ReaImGui frontend.
-- cgShowMenu (the core's menus) is defined at the top: ImGui popups.
dofile(debug.getinfo(1, "S").source:match[[^@?(.*[\/])[^\/]-$]] .. "TK_ChordGun_Core.lua")

-- 8 slots, or 16 in two rows of 8 (the 8 | 16 switch beside the slots). With
-- two rows the chord grid shows 10 rows instead of 12 and scrolls, so the
-- window keeps its size. Core goes by maxProgressionSlots; Classic stays at 8.
cgSlotRows = reaper.GetExtState("TK_ChordGun_ImGui", "slotRows") == "2" and 2 or 1
function cgApplySlotRows()
	maxProgressionSlots = 8 * cgSlotRows
	maxVisibleRows = cgSlotRows == 2 and 10 or 12
end
cgApplySlotRows()

-- Back to one row: the chords in 9-16 are kept, hidden and silent, and the
-- loop end goes to 8; two rows again brings both back.
function cgSetSlotRows(rows)
	if rows == cgSlotRows then return end
	cgSlotRows = rows
	reaper.SetExtState("TK_ChordGun_ImGui", "slotRows", tostring(rows), true)
	cgApplySlotRows()
	if rows == 1 then
		cgSlotsLongEnd = nil
		if progressionLength > 8 then
			if progressionPlaying then stopProgressionPlayback() end
			cgSlotsLongEnd, progressionLength = progressionLength, 8
			cgSlotsLongChosen, cgLoopEndChosen = cgLoopEndChosen, false
		end
		if selectedProgressionSlot and selectedProgressionSlot > 8 then selectedProgressionSlot = nil end
	else
		-- the end of the one row was no choice for 8 out of 16
		if progressionLength == 8 then
			cgLoopEndChosen = false
			for i = 9, 16 do
				if cgSlotsLongEnd and chordProgression[i] then
					progressionLength, cgLoopEndChosen = cgSlotsLongEnd, cgSlotsLongChosen
					break
				end
			end
		end
		cgSlotsLongEnd = nil
	end
	openSlotDropdown, openSlotVelocity = nil, nil
	progressionSlotRects = {}
	chordListScrollOffset = math.max(0, math.min(chordListScrollOffset, cgGridMaxRows() - maxVisibleRows))
	guiShouldBeUpdated = true
end

-- The dice fills every slot, or up to the loop end when you set one.
function cgRollDice()
	if not cgLoopEndChosen then progressionLength = maxProgressionSlots end
	randomizeProgression()
end

-- called by what fills the slots (preset, template, Import, undo): more than
-- 8 turns the second row on. Core calls it when it exists (not in Classic).
function cgSlotsNeeded(count)
	if count > 8 then cgSetSlotRows(2) end
end


local function hexToNative(hex)
    local r, g, b = hex:match('(..)(..)(..)')
    r = tonumber(r, 16)
    g = tonumber(g, 16)
    b = tonumber(b, 16)
    return reaper.ColorToNative(r, g, b)
end


local themes = {
    dark = {
        background = "242424",
        buttonNormal = "333333",
        buttonHighlight = "474747",
        buttonPressed = "FFD700",
        buttonPressedText = "1A1A1A",
        chordSelected = "474747",
        chordSelectedHighlight = "717171",
        chordSelectedScaleNote = "DCDCDC",
        chordSelectedScaleNoteHighlight = "FFFFFF",
        chordOutOfScale = "181818",
        chordOutOfScaleHighlight = "474747",
        chordSuggestionStrong = "00FF00", -- Green
        chordSuggestionSafe = "00BFFF",   -- Deep Sky Blue
        chordSuggestionSpicy = "FF8C00",  -- Dark Orange
        buttonOutline = "1D1D1D",
        textNormal = "D7D7D7",
        textHighlight = "EEEEEE",
        textSelected = "F1F1F1",
        textSelectedHighlight = "FDFDFD",
        textSelectedScaleNote = "121212",
        textSelectedScaleNoteHighlight = "000000",
        headerOutline = "2E5C8A",
        headerBackground = "4A90D9",
        headerText = "E8F4FF",
        frameOutline = "0D0D0D",
        frameBackground = "181818",
        dropdownOutline = "090909",
        dropdownBackground = "1D1D1D",
        dropdownText = "D7D7D7",
        valueBoxOutline = "090909",
        valueBoxBackground = "161616",
        valueBoxText = "9F9F9F",
        generalText = "878787",
        
        -- Progression Slots
        slotBg = "262626",
        slotFilled = "3A6EA5",
        slotFilledText = "FFFFFF",
        slotSelectedText = "FFFFFF",
        slotFilledInfoText = "D0D0D0",
        slotSelectedInfoText = "FFFFFF",
        slotSelectedArrow = "FFFFFF",
        slotPlaying = "336699",
        slotSelected = "4D804D",
        slotHover = "333333",
        slotOutlineSelected = "80B380",
        slotOutline = "4D4D4D",
        slotLengthMarker = "FF9900",
        slotText = "FFFFFF",
        slotInfoText = "B3B3B3",
        slotEmptyText = "666666",
        slotArrow = "80B0D0",
        slotArrowHover = "FFFFFF",
        slotArrowBg = "2A4A6A",
        slotArrowBgHover = "3A5A7A",
        slotValueText = "C0D8E8",
        
        -- Tooltip
        tooltipBg = "1A1A1A",
        tooltipBorder = "FFD700",
        tooltipText = "FFFFFF",
        
        -- Header Buttons
        headerButtonBg = "404040",
        headerButtonBorder = "808080",
        headerButtonText = "FFFFFF",
        
        -- Linear View
        linearViewRoot = "FFD700",
        linearViewScale = "66B3FF",
        linearViewOutOfScale = "333333",
        linearViewTextInScale = "000000",
        linearViewTextOutOfScale = "808080",
        linearViewIntervalText = "CCCCCC",
        linearViewLegendTitle = "FFFFFF",
        linearViewLegendSub = "B3B3B3",
        
        -- Wheel View
        wheelBg = "262626",
        wheelPolygon = "808080",
        wheelPolygonActive = "FFFFFF",
        wheelTonic = "FFD700",
        wheelInScale = "80C0E6",
        wheelOutOfScale = "333333",
        wheelOutOfScaleFifths = "404040",
        wheelBorderActive = "FFFFFF",
        wheelBorderInactive = "666666",
        wheelHalo = "FFD700",
        wheelText = "000000",
        wheelRelativeMinor = "000000",
        wheelLegendTitle = "FFFFFF",
        wheelLegendSub = "B3B3B3",
        wheelLegendHalo = "FFD700",
        wheelLegendText = "FFFFFF",
        wheelFooterText = "B3B3B3",
        
        -- Piano
        pianoWhite = "FFFFFF",
        pianoWhiteActive = "FFD700",
        pianoWhiteText = "000000",
        pianoBlack = "000000",
        pianoBlackActive = "FFD700",
        pianoBlackText = "FFFFFF",
        pianoBlackTextActive = "000000",
        
        -- Chord Display
        chordDisplayBg = "1A1A1A",
        chordDisplayText = "FFFFFF",
        
        -- Bottom Buttons
        bottomButtonBg = "2D2D2D",
        bottomButtonText = "D7D7D7",
        
        -- Icons
        iconColor = "CCCCCC",
        
        -- Missing Keys (Dark)
        bottomButtonBgHover = "3D3D3D",
        topButtonTextHover = "FFD700",
        topButtonText = "D7D7D7",
        bottomButtonTextActive = "FFD700",
        pianoActive = "FFD700",
        pianoWhiteGrey = "CCCCCC",
        pianoTextActive = "000000",
        pianoTextExternal = "AAAAAA",
        pianoTextNormal = "000000",
        pianoBlackGrey = "333333",
        chordDisplayRecognized = "FFD700",
        chordDisplayRecognizedOutOfScale = "FF4444",
        pianoTrigger = "FF8C00"
    },
    light = {
        background = "E0E0E0",
        buttonNormal = "C0C0C0",
        buttonHighlight = "B0B0B0",
        buttonPressed = "FFD700",
        buttonPressedText = "000000",
        chordSelected = "B0B0B0",
        chordSelectedHighlight = "A0A0A0",
        chordSelectedScaleNote = "404040",
        chordSelectedScaleNoteHighlight = "202020",
        chordOutOfScale = "F8F8F8",
        chordOutOfScaleHighlight = "E5E5E5",
        chordSuggestionStrong = "00AA00", -- Green
        chordSuggestionSafe = "0099CC",   -- Blue
        chordSuggestionSpicy = "FF8800",  -- Orange
        buttonOutline = "A0A0A0",
        textNormal = "202020",
        textHighlight = "000000",
        textSelected = "101010",
        textSelectedHighlight = "000000",
        textSelectedScaleNote = "FFFFFF",
        textSelectedScaleNoteHighlight = "FFFFFF",
        headerOutline = "2E5C8A",
        headerBackground = "4A90D9",
        headerText = "E8F4FF",
        frameOutline = "A0A0A0",
        frameBackground = "D0D0D0",
        dropdownOutline = "A0A0A0",
        dropdownBackground = "F0F0F0",
        dropdownText = "000000",
        valueBoxOutline = "A0A0A0",
        valueBoxBackground = "F0F0F0",
        valueBoxText = "000000",
        generalText = "202020",
        
        -- Progression Slots
        slotBg = "E0E0E0",
        slotFilled = "3A6EA5",
        slotFilledText = "FFFFFF",
        slotSelectedText = "FFFFFF",
        slotFilledInfoText = "D0E8FF",
        slotSelectedInfoText = "FFFFFF",
        slotSelectedArrow = "FFFFFF",
        slotPlaying = "6699CC",
        slotSelected = "80B380",
        slotHover = "D0D0D0",
        slotOutlineSelected = "4D804D",
        slotOutline = "A0A0A0",
        slotLengthMarker = "FF9900",
        slotText = "000000",
        slotInfoText = "404040",
        slotEmptyText = "808080",
        slotArrow = "FFFFFF",
        slotArrowHover = "000000",
        slotArrowBg = "B0D0F0",
        slotArrowBgHover = "90C0E0",
        slotValueText = "1A4A7A",
        
        -- Tooltip
        tooltipBg = "F0F0F0",
        tooltipBorder = "FFD700",
        tooltipText = "000000",
        
        -- Header Buttons
        headerButtonBg = "D0D0D0",
        headerButtonBorder = "A0A0A0",
        headerButtonText = "000000",
        
        -- Linear View
        linearViewRoot = "FFD700",
        linearViewScale = "66B3FF",
        linearViewOutOfScale = "E0E0E0",
        linearViewTextInScale = "000000",
        linearViewTextOutOfScale = "808080",
        linearViewIntervalText = "404040",
        linearViewLegendTitle = "000000",
        linearViewLegendSub = "404040",
        
        -- Wheel View
        wheelBg = "F0F0F0",
        wheelPolygon = "808080",
        wheelPolygonActive = "000000",
        wheelTonic = "FFD700",
        wheelInScale = "80C0E6",
        wheelOutOfScale = "E0E0E0",
        wheelOutOfScaleFifths = "D0D0D0",
        wheelBorderActive = "000000",
        wheelBorderInactive = "A0A0A0",
        wheelHalo = "FFD700",
        wheelText = "000000",
        wheelRelativeMinor = "000000",
        wheelLegendTitle = "000000",
        wheelLegendSub = "404040",
        wheelLegendHalo = "FFD700",
        wheelLegendText = "000000",
        wheelFooterText = "404040",
        
        -- Piano
        pianoWhite = "FFFFFF",
        pianoWhiteActive = "FFD700",
        pianoWhiteText = "000000",
        pianoBlack = "000000",
        pianoBlackActive = "FFD700",
        pianoBlackText = "909090",
        pianoBlackTextActive = "000000",
        
        -- Chord Display
        chordDisplayBg = "F0F0F0",
        chordDisplayText = "000000",
        
        -- Bottom Buttons
        bottomButtonBg = "B0B0B0",
        bottomButtonText = "000000",
        
        -- Icons
        iconColor = "404040",
        
        -- Missing Keys (Light)
        bottomButtonBgHover = "A0A0A0",
        topButtonTextHover = "0044AA",
        topButtonText = "202020",
        bottomButtonTextActive = "0044AA",
        pianoActive = "FFD700",
        pianoWhiteGrey = "E0E0E0",
        pianoTextActive = "000000",
        pianoTextExternal = "666666",
        pianoTextNormal = "000000",
        pianoBlackGrey = "404040",
        chordDisplayRecognized = "FFD700",
        chordDisplayRecognizedOutOfScale = "CC0000",
        pianoTrigger = "0066CC"
    },
    colorful = {
        background = "1A1A2E",
        buttonNormal = "16213E",
        buttonHighlight = "0F3460",
        buttonPressed = "E94560",
        buttonPressedText = "FFFFFF",
        chordSelected = "533483",
        chordSelectedHighlight = "7952B3",
        chordSelectedScaleNote = "00D9FF",
        chordSelectedScaleNoteHighlight = "00FFFF",
        chordOutOfScale = "0D0D1A",
        chordOutOfScaleHighlight = "1A1A2E",
        chordSuggestionStrong = "00FF88",
        chordSuggestionSafe = "00BFFF",
        chordSuggestionSpicy = "FF6B35",
        buttonOutline = "0F3460",
        textNormal = "EAEAEA",
        textHighlight = "FFFFFF",
        textSelected = "FFFFFF",
        textSelectedHighlight = "FFFFFF",
        textSelectedScaleNote = "1A1A2E",
        textSelectedScaleNoteHighlight = "000000",
        headerOutline = "E94560",
        headerBackground = "533483",
        headerText = "FFFFFF",
        frameOutline = "0F3460",
        frameBackground = "16213E",
        dropdownOutline = "533483",
        dropdownBackground = "1A1A2E",
        dropdownText = "EAEAEA",
        valueBoxOutline = "533483",
        valueBoxBackground = "16213E",
        valueBoxText = "00D9FF",
        generalText = "AAAACC",
        slotBg = "16213E",
        slotFilled = "533483",
        slotFilledText = "FFFFFF",
        slotSelectedText = "16213E",
        slotFilledInfoText = "00D9FF",
        slotSelectedInfoText = "16213E",
        slotSelectedArrow = "16213E",
        slotPlaying = "E94560",
        slotSelected = "00D9FF",
        slotHover = "0F3460",
        slotOutlineSelected = "00FFFF",
        slotOutline = "533483",
        slotLengthMarker = "FF6B35",
        slotText = "FFFFFF",
        slotInfoText = "AAAACC",
        slotEmptyText = "666699",
        slotArrow = "00D9FF",
        slotArrowHover = "FFFFFF",
        slotArrowBg = "533483",
        slotArrowBgHover = "7952B3",
        slotValueText = "00FFFF",
        tooltipBg = "16213E",
        tooltipBorder = "E94560",
        tooltipText = "FFFFFF",
        headerButtonBg = "533483",
        headerButtonBorder = "E94560",
        headerButtonText = "FFFFFF",
        linearViewRoot = "E94560",
        linearViewScale = "00D9FF",
        linearViewOutOfScale = "16213E",
        linearViewTextInScale = "FFFFFF",
        linearViewTextOutOfScale = "666699",
        linearViewIntervalText = "AAAACC",
        linearViewLegendTitle = "FFFFFF",
        linearViewLegendSub = "AAAACC",
        wheelBg = "1A1A2E",
        wheelPolygon = "533483",
        wheelPolygonActive = "E94560",
        wheelTonic = "E94560",
        wheelInScale = "00D9FF",
        wheelOutOfScale = "16213E",
        wheelOutOfScaleFifths = "0F3460",
        wheelBorderActive = "FFFFFF",
        wheelBorderInactive = "533483",
        wheelHalo = "E94560",
        wheelText = "FFFFFF",
        wheelRelativeMinor = "FFFFFF",
        wheelLegendTitle = "FFFFFF",
        wheelLegendSub = "AAAACC",
        wheelLegendHalo = "E94560",
        wheelLegendText = "FFFFFF",
        wheelFooterText = "AAAACC",
        pianoWhite = "EAEAEA",
        pianoWhiteActive = "E94560",
        pianoWhiteText = "1A1A2E",
        pianoBlack = "16213E",
        pianoBlackActive = "E94560",
        pianoBlackText = "00D9FF",
        pianoBlackTextActive = "FFFFFF",
        chordDisplayBg = "16213E",
        chordDisplayText = "FFFFFF",
        bottomButtonBg = "0F3460",
        bottomButtonText = "EAEAEA",
        iconColor = "00D9FF",
        bottomButtonBgHover = "533483",
        topButtonTextHover = "E94560",
        topButtonText = "EAEAEA",
        bottomButtonTextActive = "E94560",
        pianoActive = "E94560",
        pianoWhiteGrey = "CCCCDD",
        pianoTextActive = "FFFFFF",
        pianoTextExternal = "00D9FF",
        pianoTextNormal = "1A1A2E",
        pianoBlackGrey = "0F3460",
        chordDisplayRecognized = "E94560",
        chordDisplayRecognizedOutOfScale = "FF6B35",
        pianoTrigger = "00D9FF"
    },
    neon = {
        background = "0A0A0F",
        buttonNormal = "151520",
        buttonHighlight = "252535",
        buttonPressed = "FF00FF",
        buttonPressedText = "000000",
        chordSelected = "1A1A2A",
        chordSelectedHighlight = "2A2A3A",
        chordSelectedScaleNote = "00FFFF",
        chordSelectedScaleNoteHighlight = "00FFFF",
        chordOutOfScale = "08080C",
        chordOutOfScaleHighlight = "151520",
        chordSuggestionStrong = "39FF14",
        chordSuggestionSafe = "00FFFF",
        chordSuggestionSpicy = "FF6600",
        buttonOutline = "252535",
        textNormal = "E0E0E0",
        textHighlight = "FFFFFF",
        textSelected = "FFFFFF",
        textSelectedHighlight = "FFFFFF",
        textSelectedScaleNote = "000000",
        textSelectedScaleNoteHighlight = "000000",
        headerOutline = "FF00FF",
        headerBackground = "9900FF",
        headerText = "FFFFFF",
        frameOutline = "252535",
        frameBackground = "151520",
        dropdownOutline = "9900FF",
        dropdownBackground = "0A0A0F",
        dropdownText = "E0E0E0",
        valueBoxOutline = "9900FF",
        valueBoxBackground = "151520",
        valueBoxText = "00FFFF",
        generalText = "9999BB",
        slotBg = "151520",
        slotFilled = "9900FF",
        slotFilledText = "FFFFFF",
        slotSelectedText = "151520",
        slotFilledInfoText = "00FFFF",
        slotSelectedInfoText = "151520",
        slotSelectedArrow = "151520",
        slotPlaying = "FF00FF",
        slotSelected = "00FFFF",
        slotHover = "252535",
        slotOutlineSelected = "00FFFF",
        slotOutline = "9900FF",
        slotLengthMarker = "39FF14",
        slotText = "FFFFFF",
        slotInfoText = "9999BB",
        slotEmptyText = "555577",
        slotArrow = "00FFFF",
        slotArrowHover = "FFFFFF",
        slotArrowBg = "9900FF",
        slotArrowBgHover = "CC00FF",
        slotValueText = "39FF14",
        tooltipBg = "151520",
        tooltipBorder = "FF00FF",
        tooltipText = "FFFFFF",
        headerButtonBg = "9900FF",
        headerButtonBorder = "FF00FF",
        headerButtonText = "FFFFFF",
        linearViewRoot = "FF00FF",
        linearViewScale = "00FFFF",
        linearViewOutOfScale = "151520",
        linearViewTextInScale = "FFFFFF",
        linearViewTextOutOfScale = "555577",
        linearViewIntervalText = "9999BB",
        linearViewLegendTitle = "FFFFFF",
        linearViewLegendSub = "9999BB",
        wheelBg = "0A0A0F",
        wheelPolygon = "9900FF",
        wheelPolygonActive = "FF00FF",
        wheelTonic = "FF00FF",
        wheelInScale = "00FFFF",
        wheelOutOfScale = "151520",
        wheelOutOfScaleFifths = "252535",
        wheelBorderActive = "FFFFFF",
        wheelBorderInactive = "9900FF",
        wheelHalo = "FF00FF",
        wheelText = "FFFFFF",
        wheelRelativeMinor = "FFFFFF",
        wheelLegendTitle = "FFFFFF",
        wheelLegendSub = "9999BB",
        wheelLegendHalo = "FF00FF",
        wheelLegendText = "FFFFFF",
        wheelFooterText = "9999BB",
        pianoWhite = "E0E0E0",
        pianoWhiteActive = "FF00FF",
        pianoWhiteText = "0A0A0F",
        pianoBlack = "151520",
        pianoBlackActive = "FF00FF",
        pianoBlackText = "00FFFF",
        pianoBlackTextActive = "FFFFFF",
        chordDisplayBg = "151520",
        chordDisplayText = "FFFFFF",
        bottomButtonBg = "252535",
        bottomButtonText = "E0E0E0",
        iconColor = "00FFFF",
        bottomButtonBgHover = "9900FF",
        topButtonTextHover = "FF00FF",
        topButtonText = "E0E0E0",
        bottomButtonTextActive = "FF00FF",
        pianoActive = "FF00FF",
        pianoWhiteGrey = "CCCCDD",
        pianoTextActive = "000000",
        pianoTextExternal = "00FFFF",
        pianoTextNormal = "0A0A0F",
        pianoBlackGrey = "252535",
        chordDisplayRecognized = "FF00FF",
        chordDisplayRecognizedOutOfScale = "FF6600",
        pianoTrigger = "39FF14"
    },
    ocean = {
        background = "0D1B2A",
        buttonNormal = "1B263B",
        buttonHighlight = "274060",
        buttonPressed = "00D4AA",
        buttonPressedText = "000000",
        chordSelected = "1B3A4B",
        chordSelectedHighlight = "2D5A6B",
        chordSelectedScaleNote = "48CAE4",
        chordSelectedScaleNoteHighlight = "90E0EF",
        chordOutOfScale = "091520",
        chordOutOfScaleHighlight = "1B263B",
        chordSuggestionStrong = "00D4AA",
        chordSuggestionSafe = "48CAE4",
        chordSuggestionSpicy = "FF7F50",
        buttonOutline = "274060",
        textNormal = "CAF0F8",
        textHighlight = "FFFFFF",
        textSelected = "FFFFFF",
        textSelectedHighlight = "FFFFFF",
        textSelectedScaleNote = "0D1B2A",
        textSelectedScaleNoteHighlight = "000000",
        headerOutline = "00D4AA",
        headerBackground = "0077B6",
        headerText = "FFFFFF",
        frameOutline = "274060",
        frameBackground = "1B263B",
        dropdownOutline = "0077B6",
        dropdownBackground = "0D1B2A",
        dropdownText = "CAF0F8",
        valueBoxOutline = "0077B6",
        valueBoxBackground = "1B263B",
        valueBoxText = "48CAE4",
        generalText = "90A4AE",
        slotBg = "1B263B",
        slotFilled = "0077B6",
        slotFilledText = "FFFFFF",
        slotSelectedText = "1B263B",
        slotFilledInfoText = "90E0EF",
        slotSelectedInfoText = "1B263B",
        slotSelectedArrow = "1B263B",
        slotPlaying = "00D4AA",
        slotSelected = "48CAE4",
        slotHover = "274060",
        slotOutlineSelected = "90E0EF",
        slotOutline = "0077B6",
        slotLengthMarker = "FF7F50",
        slotText = "FFFFFF",
        slotInfoText = "90A4AE",
        slotEmptyText = "546E7A",
        slotArrow = "48CAE4",
        slotArrowHover = "FFFFFF",
        slotArrowBg = "0077B6",
        slotArrowBgHover = "00A3CC",
        slotValueText = "90E0EF",
        tooltipBg = "1B263B",
        tooltipBorder = "00D4AA",
        tooltipText = "FFFFFF",
        headerButtonBg = "0077B6",
        headerButtonBorder = "00D4AA",
        headerButtonText = "FFFFFF",
        linearViewRoot = "00D4AA",
        linearViewScale = "48CAE4",
        linearViewOutOfScale = "1B263B",
        linearViewTextInScale = "FFFFFF",
        linearViewTextOutOfScale = "546E7A",
        linearViewIntervalText = "90A4AE",
        linearViewLegendTitle = "FFFFFF",
        linearViewLegendSub = "90A4AE",
        wheelBg = "0D1B2A",
        wheelPolygon = "0077B6",
        wheelPolygonActive = "00D4AA",
        wheelTonic = "00D4AA",
        wheelInScale = "48CAE4",
        wheelOutOfScale = "1B263B",
        wheelOutOfScaleFifths = "274060",
        wheelBorderActive = "FFFFFF",
        wheelBorderInactive = "0077B6",
        wheelHalo = "00D4AA",
        wheelText = "FFFFFF",
        wheelRelativeMinor = "FFFFFF",
        wheelLegendTitle = "FFFFFF",
        wheelLegendSub = "90A4AE",
        wheelLegendHalo = "00D4AA",
        wheelLegendText = "FFFFFF",
        wheelFooterText = "90A4AE",
        pianoWhite = "CAF0F8",
        pianoWhiteActive = "00D4AA",
        pianoWhiteText = "0D1B2A",
        pianoBlack = "1B263B",
        pianoBlackActive = "00D4AA",
        pianoBlackText = "48CAE4",
        pianoBlackTextActive = "FFFFFF",
        chordDisplayBg = "1B263B",
        chordDisplayText = "FFFFFF",
        bottomButtonBg = "274060",
        bottomButtonText = "CAF0F8",
        iconColor = "48CAE4",
        bottomButtonBgHover = "0077B6",
        topButtonTextHover = "00D4AA",
        topButtonText = "CAF0F8",
        bottomButtonTextActive = "00D4AA",
        pianoActive = "00D4AA",
        pianoWhiteGrey = "B0C4DE",
        pianoTextActive = "000000",
        pianoTextExternal = "48CAE4",
        pianoTextNormal = "0D1B2A",
        pianoBlackGrey = "274060",
        chordDisplayRecognized = "00D4AA",
        chordDisplayRecognizedOutOfScale = "FF7F50",
        pianoTrigger = "FF7F50"
    },
    mono = {
        background = "1A1A1A",
        buttonNormal = "2A2A2A",
        buttonHighlight = "3A3A3A",
        buttonPressed = "FF3333",
        buttonPressedText = "FFFFFF",
        chordSelected = "3A3A3A",
        chordSelectedHighlight = "4A4A4A",
        chordSelectedScaleNote = "FFFFFF",
        chordSelectedScaleNoteHighlight = "FFFFFF",
        chordOutOfScale = "141414",
        chordOutOfScaleHighlight = "2A2A2A",
        chordSuggestionStrong = "FFFFFF",
        chordSuggestionSafe = "AAAAAA",
        chordSuggestionSpicy = "FF3333",
        buttonOutline = "3A3A3A",
        textNormal = "CCCCCC",
        textHighlight = "FFFFFF",
        textSelected = "FFFFFF",
        textSelectedHighlight = "FFFFFF",
        textSelectedScaleNote = "1A1A1A",
        textSelectedScaleNoteHighlight = "000000",
        headerOutline = "FF3333",
        headerBackground = "4A4A4A",
        headerText = "FFFFFF",
        frameOutline = "3A3A3A",
        frameBackground = "2A2A2A",
        dropdownOutline = "4A4A4A",
        dropdownBackground = "1A1A1A",
        dropdownText = "CCCCCC",
        valueBoxOutline = "4A4A4A",
        valueBoxBackground = "2A2A2A",
        valueBoxText = "FFFFFF",
        generalText = "888888",
        slotBg = "2A2A2A",
        slotFilled = "4A4A4A",
        slotFilledText = "FFFFFF",
        slotSelectedText = "2A2A2A",
        slotFilledInfoText = "CCCCCC",
        slotSelectedInfoText = "2A2A2A",
        slotSelectedArrow = "2A2A2A",
        slotPlaying = "FF3333",
        slotSelected = "FFFFFF",
        slotHover = "3A3A3A",
        slotOutlineSelected = "FFFFFF",
        slotOutline = "4A4A4A",
        slotLengthMarker = "FF3333",
        slotText = "FFFFFF",
        slotInfoText = "888888",
        slotEmptyText = "555555",
        slotArrow = "CCCCCC",
        slotArrowHover = "FFFFFF",
        slotArrowBg = "4A4A4A",
        slotArrowBgHover = "5A5A5A",
        slotValueText = "FFFFFF",
        tooltipBg = "2A2A2A",
        tooltipBorder = "FF3333",
        tooltipText = "FFFFFF",
        headerButtonBg = "4A4A4A",
        headerButtonBorder = "FF3333",
        headerButtonText = "FFFFFF",
        linearViewRoot = "FF3333",
        linearViewScale = "FFFFFF",
        linearViewOutOfScale = "2A2A2A",
        linearViewTextInScale = "1A1A1A",
        linearViewTextOutOfScale = "555555",
        linearViewIntervalText = "888888",
        linearViewLegendTitle = "FFFFFF",
        linearViewLegendSub = "888888",
        wheelBg = "1A1A1A",
        wheelPolygon = "4A4A4A",
        wheelPolygonActive = "FFFFFF",
        wheelTonic = "FF3333",
        wheelInScale = "FFFFFF",
        wheelOutOfScale = "2A2A2A",
        wheelOutOfScaleFifths = "3A3A3A",
        wheelBorderActive = "FFFFFF",
        wheelBorderInactive = "4A4A4A",
        wheelHalo = "FF3333",
        wheelText = "1A1A1A",
        wheelRelativeMinor = "1A1A1A",
        wheelLegendTitle = "FFFFFF",
        wheelLegendSub = "888888",
        wheelLegendHalo = "FF3333",
        wheelLegendText = "FFFFFF",
        wheelFooterText = "888888",
        pianoWhite = "E0E0E0",
        pianoWhiteActive = "FF3333",
        pianoWhiteText = "1A1A1A",
        pianoBlack = "2A2A2A",
        pianoBlackActive = "FF3333",
        pianoBlackText = "888888",
        pianoBlackTextActive = "FFFFFF",
        chordDisplayBg = "2A2A2A",
        chordDisplayText = "FFFFFF",
        bottomButtonBg = "3A3A3A",
        bottomButtonText = "CCCCCC",
        iconColor = "CCCCCC",
        bottomButtonBgHover = "4A4A4A",
        topButtonTextHover = "FF3333",
        topButtonText = "CCCCCC",
        bottomButtonTextActive = "FF3333",
        pianoActive = "FF3333",
        pianoWhiteGrey = "CCCCCC",
        pianoTextActive = "FFFFFF",
        pianoTextExternal = "888888",
        pianoTextNormal = "1A1A1A",
        pianoBlackGrey = "3A3A3A",
        chordDisplayRecognized = "FF3333",
        chordDisplayRecognizedOutOfScale = "FF6666",
        pianoTrigger = "888888"
    }
}

-- Studio: the look of TK GTR2MIDI (its palette and one accent colour of
-- four). Only the ImGui face has it: it keeps its theme choice under its own
-- ExtState key (7 = Studio, the default), so Classic's choice is untouched.
-- Keys Studio does not set come from the dark theme.
CG_ACCENTS = { { "Amber", "F0A43A" }, { "Red", "E5484D" }, { "Teal", "3FB7C9" }, { "Violet", "9B8CF2" } }
cgStudio = { accent = tonumber(reaper.GetExtState("TK_ChordGun_ImGui", "accent")) or 1 }
if not CG_ACCENTS[cgStudio.accent] then cgStudio.accent = 1 end

-- "RRGGBB" a..b, t = 0 gives a
-- (kept per a, b, t: pills and piano keys mix their colours every frame)
cgMixCache = {}
local function cgMixHex(a, b, t)
  local ck = a .. b .. t
  if cgMixCache[ck] then return cgMixCache[ck] end
  local out = ""
  for i = 1, 5, 2 do
    local x, y = tonumber(a:sub(i, i + 1), 16), tonumber(b:sub(i, i + 1), 16)
    out = out .. string.format("%02X", math.floor(x + (y - x) * t + 0.5))
  end
  cgMixCache[ck] = out
  return out
end

function cgStudio.build()
  local A = CG_ACCENTS[cgStudio.accent][2]
  local bg, bar, card, line, line2, field = "161719", "131416", "1D1F22", "2A2C30", "24262A", "121315"
  local pill, pillBd, pillHov, segOn, popupHi = "202226", "2E3135", "4A4D52", "2B2D31", "34373C"
  local text, text2, dim, faint, icon, onAccent = "EBE7DF", "D9D6CF", "9A9CA1", "8A8D92", "B9BBBF", "1A1306"
  local t = {}
  for k, v in pairs(themes.dark) do t[k] = v end
  local set = {
    background = bg, frameBackground = card, frameOutline = line,
    titleBarBg = bar, titleBarLine = line, titleLogo = "E5484D", accent = A,
    buttonNormal = pill, buttonHighlight = line, buttonOutline = pillBd,
    buttonPressed = A, buttonPressedText = onAccent,
    chordSelected = popupHi, chordSelectedHighlight = pillHov,
    chordSelectedScaleNote = A, chordSelectedScaleNoteHighlight = cgMixHex(A, "FFFFFF", 0.2),
    chordOutOfScale = field, chordOutOfScaleHighlight = line,
    chordSuggestionStrong = "8FD4A8", chordSuggestionSafe = "3FB7C9", chordSuggestionSpicy = "E0904A",
    textNormal = text2, textHighlight = text, textSelected = "FFFFFF", textSelectedHighlight = "FFFFFF",
    textSelectedScaleNote = onAccent, textSelectedScaleNoteHighlight = onAccent,
    headerOutline = line, headerBackground = card, headerText = A,
    dropdownOutline = line, dropdownBackground = field, dropdownText = text,
    valueBoxOutline = line, valueBoxBackground = field, valueBoxText = text2,
    generalText = dim,
    slotBg = card, slotFilled = segOn, slotFilledText = text, slotSelectedText = "FFFFFF",
    slotFilledInfoText = dim, slotSelectedInfoText = text, slotSelectedArrow = "FFFFFF",
    slotPlaying = cgMixHex(card, A, 0.45), slotSelected = cgMixHex(card, A, 0.3), slotHover = line2,
    slotOutlineSelected = A, slotOutline = line, slotLengthMarker = A,
    slotText = text, slotInfoText = dim, slotEmptyText = "5A5D62",
    slotArrow = icon, slotArrowHover = "FFFFFF", slotArrowBg = pill, slotArrowBgHover = line, slotValueText = text2,
    tooltipBg = card, tooltipBorder = pillBd, tooltipText = text,
    headerButtonBg = pill, headerButtonBorder = pillBd, headerButtonText = text,
    linearViewRoot = A, linearViewOutOfScale = pill, linearViewIntervalText = text2,
    linearViewLegendTitle = text, linearViewLegendSub = dim,
    wheelBg = bg, wheelPolygon = faint, wheelPolygonActive = text, wheelTonic = A,
    wheelOutOfScale = pill, wheelOutOfScaleFifths = line, wheelBorderActive = text, wheelBorderInactive = "5A5D62",
    wheelHalo = A, wheelLegendTitle = text, wheelLegendSub = dim, wheelLegendHalo = A, wheelLegendText = text,
    wheelFooterText = dim,
    pianoWhite = "E8E2D6", pianoWhiteActive = A, pianoWhiteText = "1A1C1F", pianoBlack = bar,
    pianoBlackActive = A, pianoBlackText = icon, pianoBlackTextActive = onAccent,
    pianoActive = A, pianoWhiteGrey = "C9C3B8", pianoBlackGrey = "3A3D42", pianoTextActive = onAccent,
    pianoTextExternal = faint, pianoTextNormal = "1A1C1F",
    chordDisplayBg = field, chordDisplayText = text, chordDisplayRecognized = A, chordDisplayRecognizedOutOfScale = "FF6B5E",
    bottomButtonBg = pill, bottomButtonText = text2, bottomButtonBgHover = line, bottomButtonTextActive = "FFFFFF",
    topButtonText = text2, topButtonTextHover = A, iconColor = icon,
    pill = pill, pillBorder = pillBd, pillHover = pillHov, pillOnBg = cgMixHex(card, A, 0.16),
    pillText = text2, pillTextHover = "FFFFFF",
  }
  for k, v in pairs(set) do t[k] = v end
  themes.studio = t
end
cgStudio.build()

themeMode = tonumber(reaper.GetExtState("TK_ChordGun_ImGui", "themeMode")) or 7
if themeMode < 1 or themeMode > 8 then themeMode = 7 end
isLightMode = (themeMode == 2)

local function getThemeColor(key)
    if themeMode == 7 then return themes.studio[key]
    elseif themeMode == 8 then return (themes.tk or themes.studio)[key]
    elseif themeMode == 6 then return themes.mono[key]
    elseif themeMode == 5 then return themes.ocean[key]
    elseif themeMode == 4 then return themes.neon[key]
    elseif themeMode == 3 then return themes.colorful[key]
    elseif themeMode == 2 then return themes.light[key]
    else return themes.dark[key]
    end
end

-- TK Theme (theme 8): the colours of the TK Theme you have loaded. Its settings window
-- writes them by role to Data/TK Theme/palette.txt and counts each change in an ExtState;
-- cgTk.follow() looks at that once a frame, so a new look, accent or colour setting shows
-- at once. Laid out like Studio, from the theme's roles, the way TK Theme's own settings
-- window uses them (cards in the theme's base, fields in its glass). Without the file,
-- or with another theme loaded and never a TK Theme, it shows Studio.
cgTk = { rev = nil, light = false }

function cgTk.read()
  local f = io.open(reaper.GetResourcePath() .. "/Data/TK Theme/palette.txt", "rb")
  if not f then return nil end
  local text = f:read("a")
  f:close()
  local p = {}
  for k, hex in text:gmatch("([%w_]+)=#(%x%x%x%x%x%x)") do p[k] = hex:upper() end
  if not (p.panel and p.base and p.raised and p.glass and p.ink and p.text and p.accent) then return nil end
  p.dim = p.dim or p.text
  p.soft = p.soft or cgMixHex(p.dim, p.ink, 0.45)
  p.danger = p.danger or "FF3B6B"
  p.light = text:match("mode=(%a+)") == "light"
  return p
end

function cgTk.lum(hex)
  local v = tonumber(hex, 16) or 0
  return (((v >> 16) & 255) * 0.299 + ((v >> 8) & 255) * 0.587 + (v & 255) * 0.114) / 255
end

function cgTk.build()
  local p = cgTk.read()
  if not p then
    themes.tk = nil
    cgTk.light = false
    return
  end
  cgTk.light = p.light
  local M = cgMixHex
  local A = p.accent
  local bg, bar = p.panel, M(p.panel, p.base, 0.5)
  local card = p.light and M(p.panel, "FFFFFF", 0.45) or p.base
  local line, line2, field = M(p.panel, p.text, 0.18), M(p.panel, p.text, 0.10), p.glass
  local pill, pillBd, pillHov = p.raised, M(p.raised, p.text, 0.18), M(p.raised, A, 0.30)
  local segOn, popupHi = M(p.raised, p.text, 0.10), M(p.raised, p.text, 0.18)
  local text, text2, dim, faint, icon = p.ink, p.text, p.soft, M(p.soft, p.panel, 0.25), p.soft
  local bright = p.ink
  local onAccent = cgTk.lum(A) > 0.6 and "101418" or "FFFFFF"
  local empty = M(p.panel, p.text, 0.4)
  local t = {}
  for k, v in pairs(themes.studio) do t[k] = v end
  local set = {
    background = bg, frameBackground = card, frameOutline = line,
    titleBarBg = bar, titleBarLine = line, accent = A,
    buttonNormal = pill, buttonHighlight = line, buttonOutline = pillBd,
    buttonPressed = A, buttonPressedText = onAccent,
    chordSelected = popupHi, chordSelectedHighlight = pillHov,
    chordSelectedScaleNote = A, chordSelectedScaleNoteHighlight = M(A, p.light and "000000" or "FFFFFF", 0.2),
    chordOutOfScale = field, chordOutOfScaleHighlight = line,
    textNormal = text2, textHighlight = text, textSelected = bright, textSelectedHighlight = bright,
    textSelectedScaleNote = onAccent, textSelectedScaleNoteHighlight = onAccent,
    headerOutline = line, headerBackground = card, headerText = A,
    dropdownOutline = line, dropdownBackground = field, dropdownText = text,
    valueBoxOutline = line, valueBoxBackground = field, valueBoxText = text2,
    generalText = dim,
    slotBg = card, slotFilled = segOn, slotFilledText = text, slotSelectedText = bright,
    slotFilledInfoText = dim, slotSelectedInfoText = text, slotSelectedArrow = bright,
    slotPlaying = M(card, A, 0.45), slotSelected = M(card, A, 0.3), slotHover = line2,
    slotOutlineSelected = A, slotOutline = line, slotLengthMarker = A,
    slotText = text, slotInfoText = dim, slotEmptyText = empty,
    slotArrow = icon, slotArrowHover = bright, slotArrowBg = pill, slotArrowBgHover = line, slotValueText = text2,
    tooltipBg = card, tooltipBorder = pillBd, tooltipText = text,
    headerButtonBg = pill, headerButtonBorder = pillBd, headerButtonText = text,
    linearViewRoot = A, linearViewOutOfScale = pill, linearViewIntervalText = text2,
    linearViewLegendTitle = text, linearViewLegendSub = dim,
    wheelBg = bg, wheelPolygon = faint, wheelPolygonActive = text, wheelTonic = A,
    wheelOutOfScale = pill, wheelOutOfScaleFifths = line, wheelBorderActive = text, wheelBorderInactive = empty,
    wheelHalo = A, wheelLegendTitle = text, wheelLegendSub = dim, wheelLegendHalo = A, wheelLegendText = text,
    wheelFooterText = dim,
    -- the keys stay keys: ivory and near-black in both looks
    pianoWhite = p.light and "FBFCFD" or "E8E2D6", pianoWhiteActive = A, pianoWhiteText = "1A1C1F",
    pianoBlack = p.light and "2B2F36" or bar,
    pianoBlackActive = A, pianoBlackText = p.light and "B9BBBF" or icon, pianoBlackTextActive = onAccent,
    pianoActive = A, pianoWhiteGrey = "C9C3B8", pianoBlackGrey = "3A3D42", pianoTextActive = onAccent,
    pianoTextExternal = faint, pianoTextNormal = "1A1C1F",
    chordDisplayBg = field, chordDisplayText = text, chordDisplayRecognized = A, chordDisplayRecognizedOutOfScale = p.danger,
    bottomButtonBg = pill, bottomButtonText = text2, bottomButtonBgHover = line, bottomButtonTextActive = bright,
    topButtonText = text2, topButtonTextHover = A, iconColor = icon,
    pill = pill, pillBorder = pillBd, pillHover = pillHov, pillOnBg = M(card, A, 0.16),
    pillText = text2, pillTextHover = bright,
  }
  for k, v in pairs(set) do t[k] = v end
  themes.tk = t
end

-- once a frame: one GetExtState, a rebuild only when the theme's colours changed
function cgTk.follow(force)
  if themeMode ~= 8 then return end
  local rev = reaper.GetExtState("TK Theme Palette", "rev")
  if not force and rev == cgTk.rev and cgTk.rev ~= nil then return end
  cgTk.rev = rev
  cgTk.build()
  gfx.clear = hexToNative(getThemeColor("background"))
  guiShouldBeUpdated = true
end

local workingDirectory = reaper.GetResourcePath() .. "/Scripts/TK Scripts/Midi/TK_ChordGun"

Docker = {}
Docker.__index = Docker

function Docker:new()

  local self = {}
  setmetatable(self, Docker)

  return self
end

local function dockWindow()

  local dockState = getDockState()
  gfx.dock(dockState)
  setWindowShouldBeDocked(true)

  guiShouldBeUpdated = true
end

function Docker:drawDockWindowContextMenu()

  setPositionAtMouseCursor()
  cgOpenMenu("dock window", function(selectedIndex)

    if selectedIndex <= 0 then
      return
    end

    dockWindow()
    gfx.mouse_cap = 0
  end)
end

local function undockWindow()

  setWindowShouldBeDocked(false)
  gfx.dock(0)
  guiShouldBeUpdated = true
end

function Docker:drawUndockWindowContextMenu()

  setPositionAtMouseCursor()
  cgOpenMenu("undock window", function(selectedIndex)

    if selectedIndex <= 0 then
      return
    end

    undockWindow()
    gfx.mouse_cap = 0
  end)
end

function Docker:update()

end

HitArea = {}
HitArea.__index = HitArea

function HitArea:new(x, y, width, height)
  local self = {}
  setmetatable(self, HitArea)

  self.x = x
  self.y = y
  self.width = width
  self.height = height

  return self
end
local workingDirectory = reaper.GetResourcePath() .. "/Scripts/TK Scripts/Midi/TK_ChordGun"

OctaveValueBox = {}
OctaveValueBox.__index = OctaveValueBox

function OctaveValueBox:new(x, y, width, height)

  local self = {}
  setmetatable(self, OctaveValueBox)

  self.x = x
  self.y = y
  self.width = width
  self.height = height

  return self
end

-- Classic works this out while the file loads, before the window exists, when
-- s() doubles: the octave arrow ends are 36 px wide at any size. Kept.
local octaveHitWidth = s(18)

function OctaveValueBox:frame(ctx, dl)
  cgUI.valueBox(self, ctx, dl, getOctave(), self.pad, octaveHitWidth, decrementOctaveAction, incrementOctaveAction)
end

function OctaveValueBox:update()
  self.pad = s(1) -- the left end starts s(1) left of the box (Classic)
  cgUI.place(self, OctaveValueBox.frame, -self.pad, -self.pad)
end
local workingDirectory = reaper.GetResourcePath() .. "/Scripts/TK Scripts/Midi/TK_ChordGun"

Label = {}
Label.__index = Label

function Label:new(x, y, width, height, getTextCallback, options)

  local self = {}
  setmetatable(self, Label)

  self.x = x
  self.y = y
  self.width = width
  self.height = height
  self.getTextCallback = getTextCallback
  self.xOffset = options and options.xOffset or 0
  self.align = options and options.align or "center"
  self.color = options and options.color

  return self
end


function Label:frame(ctx, dl)
  local x, y = ImGui.GetCursorScreenPos(ctx)
  local text = tostring(self.text or "")
  local hex = type(self.color) == "function" and self.color() or self.color
  local col = hex and cgUI.color(hex) or cgUI.themeColor("generalText")
  local tw, th = cgUI.textSize(ctx, text)
  local tx
  if self.align == "left" then
    tx = x + self.xOffset
  elseif self.align == "right" then
    tx = x + self.width - tw + self.xOffset
  else
    tx = x + (self.width - tw) / 2 + self.xOffset
  end
  cgUI.drawText(ctx, dl, tx, y + (self.height - th) / 2, text, col)
end

function Label:update()
  -- the text is fetched here, outside the drawing, as Classic does
  local text = self.getTextCallback()
  self.text = text
  cgUI.place(self, Label.frame)
end
local workingDirectory = reaper.GetResourcePath() .. "/Scripts/TK Scripts/Midi/TK_ChordGun"

Header = {}
Header.__index = Header


local function getHeaderRadius()
	return s(5)
end

function Header:new(x, y, width, height, getTextCallback, scaleNoteIndex)

  local self = {}
  setmetatable(self, Header)

  self.x = x
  self.y = y
  self.width = width
  self.height = height
  self.getTextCallback = getTextCallback
  self.scaleNoteIndex = scaleNoteIndex

  return self
end

-- Classic draws the header as a box with rounded top corners, height minus
-- one radius, in the outline colour, and the background 1 pixel inside it.
-- Make-over step 4: the same area, now a chip like the pills (rounded, s(1)
-- free left and right, a thin border in the outline colour), the numeral in
-- bold, case kept (ii = minor). The column of the selected chord is "on":
-- accent border over a faint accent fill (other themes: the header text
-- colour). The MIDI trigger mark is a small rounded square.
function Header:frame(ctx, dl)
  local x, y, hovered, press
  if self.scaleNoteIndex then
    x, y, hovered, press = cgUI.button(ctx, self) -- right-click: column trigger menu
  else
    x, y = ImGui.GetCursorScreenPos(ctx)
  end
  local w, h = self.width, self.height
  local chipH = h - getHeaderRadius()
  local x1, x2 = x + s(1), x + w - s(1)
  local bg, bd, bdAlpha = getThemeColor("headerBackground"), getThemeColor("headerOutline"), nil
  if self.isOn then
    local onHex = getThemeColor("accent") or getThemeColor("headerText")
    bg, bd = cgMixHex(bg, onHex, 0.16), onHex
  elseif self.text == "" then
    bdAlpha = 0.5
  end
  local r = math.max(2, math.min(math.floor(chipH / 2), s(4)))
  ImGui.DrawList_AddRectFilled(dl, x1, y, x2, y + chipH, cgUI.color(bg), r)
  ImGui.DrawList_AddRect(dl, x1 + 0.5, y + 0.5, x2 - 0.5, y + chipH - 0.5, cgUI.color(bd, bdAlpha), r, ImGui.DrawFlags_None or 0, 1)

  local text = tostring(self.text or "")
  if text ~= "" then
    local face, size, flags = cgUI.defaultFont()
    if face == "UI" then face = "UIBold" end
    local tw, th = cgUI.textSize(ctx, text, face, size, flags)
    cgUI.drawText(ctx, dl, x + (w - tw) / 2, y + (chipH - th) / 2, text, cgUI.themeColor("headerText"), face, size, flags)
  end

  if self.hasTrigger then
    local squareSize = 8
    local sx, sy = x2 - squareSize - s(3), y + s(3)
    ImGui.DrawList_AddRectFilled(dl, sx, sy, sx + squareSize, sy + squareSize, cgUI.rgb(1, 0.85, 0.2, 1), 2)
  end

  -- Classic: any press that includes the right button
  if press == "right" or (press == "left" and ImGui.IsMouseDown(ctx, ImGui.MouseButton_Right)) then
    mouseButtonIsNotPressedDown = false
    cgLater(function() self:onRightClick() end)
  end
end

function Header:update()
  self.text = self.getTextCallback()
  self.isOn = self.scaleNoteIndex ~= nil and self.text ~= "" and getSelectedScaleNote() == self.scaleNoteIndex
  self.hasTrigger = self.scaleNoteIndex and midiTriggerEnabled and midiTriggerMode == 2
    and getMidiTriggerNoteForColumn(self.scaleNoteIndex) ~= nil
  cgUI.place(self, Header.frame)
end

function Header:onRightClick()
  if not self.scaleNoteIndex then return end
  
  local existingTrigger = getMidiTriggerNoteForColumn(self.scaleNoteIndex)
  local triggerLabel = existingTrigger and ("Clear Column Trigger (" .. getMidiNoteName(existingTrigger) .. ")") or "Assign Column Trigger..."
  
  local menu = triggerLabel
  
  gfx.x, gfx.y = gfx.mouse_x, gfx.mouse_y
  cgOpenMenu(menu, function(selection)
  
    if selection == 1 then
      if existingTrigger then
        clearMidiTriggerColumnMapping(self.scaleNoteIndex)
      else
        midiTriggerLearnTarget = {isColumn = true, columnIndex = self.scaleNoteIndex}
      end
    end
  end)
end
local workingDirectory = reaper.GetResourcePath() .. "/Scripts/TK Scripts/Midi/TK_ChordGun"

Frame = {}
Frame.__index = Frame


local function getFrameRadius()
	return s(10)
end

function Frame:new(x, y, width, height)

  local self = {}
  setmetatable(self, Frame)

  self.getX = type(x) == "function" and x or function() return x end
  self.getY = type(y) == "function" and y or function() return y end
  self.getWidth = type(width) == "function" and width or function() return width end
  self.getHeight = type(height) == "function" and height or function() return height end
  self.x = x
  self.y = y
  self.width = width
  self.height = height

  return self
end

function Frame:updateDimensions()
  if type(self.getWidth) == "function" then
    self.width = self.getWidth()
  end
  if type(self.getHeight) == "function" then
    self.height = self.getHeight()
  end
  if type(self.getX) == "function" then
    self.x = self.getX()
  end
  if type(self.getY) == "function" then
    self.y = self.getY()
  end
end

-- Classic: a box with all corners rounded in the outline colour, the
-- background 1 pixel inside it.
function Frame:frame(ctx, dl)
  local x, y = ImGui.GetCursorScreenPos(ctx)
  local w, h, r = self.width, self.height, getFrameRadius()
  ImGui.DrawList_AddRectFilled(dl, x, y, x + w, y + h + 1, cgUI.themeColor("frameOutline"), r)
  ImGui.DrawList_AddRectFilled(dl, x + 1, y + 1, x + w - 1, y + h, cgUI.themeColor("frameBackground"), r)
end

function Frame:update()
  self:updateDimensions()
  cgUI.place(self, Frame.frame)
end
local workingDirectory = reaper.GetResourcePath() .. "/Scripts/TK Scripts/Midi/TK_ChordGun"

Dropdown = {}
Dropdown.__index = Dropdown

function Dropdown:new(x, y, width, height, options, defaultOptionIndex, onSelectionCallback)

  local self = {}
  setmetatable(self, Dropdown)

  self.x = x
  self.y = y
  self.width = width
  self.height = height
  self.options = options
  self.selectedIndex = defaultOptionIndex
  self.onSelectionCallback = onSelectionCallback
  self.dropdownList = {}
  self:updateDropdownList()
  return self
end

-- The shown option, cut to fit with "..." as Classic does (width minus 25:
-- 7 left padding, 14 icon, 4 spare). Remembered until text or font changes.
function Dropdown:displayText(ctx)
  local text = tostring(self.options[self.selectedIndex] or "")
  local face, size = cgUI.defaultFont()
  local key = text .. "|" .. face .. "|" .. size .. "|" .. self.width
  if self.shownKey == key then return self.shownText end
  local available = self.width - 25
  -- a prefix ("Style: ") only while the whole text fits; else the choice alone
  if self.prefix and cgUI.textSize(ctx, self.prefix .. text) <= available then text = self.prefix .. text end
  if cgUI.textSize(ctx, text) > available then
    local ellipsisWidth = cgUI.textSize(ctx, "...")
    while #text > 0 and cgUI.textSize(ctx, text) + ellipsisWidth > available do
      text = text:sub(1, -2)
    end
    text = text .. "..."
  end
  self.shownKey, self.shownText = key, text
  return text
end

function Dropdown:frame(ctx, dl)
  local x, y, hovered, press = cgUI.button(ctx, self)
  local w, h = self.width, self.height
  cgUI.field(dl, x, y, w, h, "dropdown", hovered)

  local text = self:displayText(ctx)
  local _, th = cgUI.textSize(ctx, text)
  cgUI.drawText(ctx, dl, x + 7, y + (h - th) / 2, text, cgUI.themeColor("dropdownText"))

  -- the caret, in the 18 px the shown text leaves free at the right
  local isz = math.max(8, math.min(s(12), h - 2))
  cgUI.icon(dl, "caret", x + w - isz - s(4), y + math.floor((h - isz) / 2), isz, cgUI.iconColour(hovered, "dropdownText"))

  if press == "left" then
    -- Classic: a left press with any modifier opens the list. Opened right
    -- away (the popup shows this very frame), not a frame later, so that a
    -- rebuild from the previous choice cannot slip in between.
    mouseButtonIsNotPressedDown = false
    self:openMenu()
  elseif press == "right" and self.onRightClick then
    -- Classic: only a plain right-click (gfx.mouse_cap == 2)
    local ctrl, shift, alt = cgUI.mods(ctx)
    if not (ctrl or shift or alt) and not ImGui.IsMouseDown(ctx, ImGui.MouseButton_Left) then
      mouseButtonIsNotPressedDown = false
      cgLater(self.onRightClick)
    end
  end
end

function Dropdown:updateDropdownList()

	self.dropdownList = {}

	for index, option in pairs(self.options) do

		if (self.selectedIndex == index) then
			table.insert(self.dropdownList, "!" .. option)
		else
			table.insert(self.dropdownList, option)
		end
	end
end

-- The list opens at the mouse. Unlike gfx.showmenu the popup does not wait,
-- so the interface may be rebuilt while it is open (window resized...); this
-- dropdown is then an old copy, and the new one still shows the old choice:
-- rebuild once more after the choice so it shows the new one.
function Dropdown:openMenu()
	local generation = cgUI.generation
	cgOpenMenu(table.concat(self.dropdownList,"|"), function(selectedIndex)

		if selectedIndex <= 0 then
			return
		end

		self.selectedIndex = selectedIndex
		self.onSelectionCallback(selectedIndex)
		self:updateDropdownList()
		if cgUI.generation ~= generation then guiShouldBeUpdated = true end
	end)
end

function Dropdown:update()
  cgUI.place(self, Dropdown.frame)
end
local workingDirectory = reaper.GetResourcePath() .. "/Scripts/TK Scripts/Midi/TK_ChordGun"

ChordInversionValueBox = {}
ChordInversionValueBox.__index = ChordInversionValueBox

function ChordInversionValueBox:new(x, y, width, height)

  local self = {}
  setmetatable(self, ChordInversionValueBox)

  self.x = x
  self.y = y
  self.width = width
  self.height = height

  return self
end

local function shiftModifierIsHeldDown()
  return gfx.mouse_cap & 8 == 8
end

function ChordInversionValueBox:onLeftButtonPress()
  decrementChordInversion()
  previewScaleChord()
end

function ChordInversionValueBox:onLeftButtonShiftPress()
  decrementChordInversionAction()
end

function ChordInversionValueBox:onRightButtonPress()
  incrementChordInversion()
  previewScaleChord()
end

function ChordInversionValueBox:onRightButtonShiftPress()
  incrementChordInversionAction()
end

-- the shown value: "0n" for an inversion, -1 as is (Classic)
function ChordInversionValueBox:text()
  return cgInversionName(getChordInversionState(getSelectedScaleNote()))
end

-- make-over labels: an inversion by name - Root, 1st, 2nd, 3rd ... 8th (past
-- the chord's own notes = up an octave), below root -1 ... -8 (notes moved
-- down); Classic shows 00, 01 ... and -1
function cgInversionName(n)
  n = tonumber(n) or 0
  if n == 0 then return "Root" end
  if n < 0 then return tostring(n) end
  local suffix = ({ "st", "nd", "rd" })[n] or "th"
  return n .. suffix
end

function ChordInversionValueBox:frame(ctx, dl)
  -- Shift is read when the action runs (cgLater gives it the press's mouse_cap)
  cgUI.valueBox(self, ctx, dl, self:text(), 1, 18,
    function()
      if shiftModifierIsHeldDown() then self:onLeftButtonShiftPress() else self:onLeftButtonPress() end
    end,
    function()
      if shiftModifierIsHeldDown() then self:onRightButtonShiftPress() else self:onRightButtonPress() end
    end)
end

function ChordInversionValueBox:update()
  cgUI.place(self, ChordInversionValueBox.frame, -1, -1)
end
local workingDirectory = reaper.GetResourcePath() .. "/Scripts/TK Scripts/Midi/TK_ChordGun"

ChordButton = {}
ChordButton.__index = ChordButton



local currentlyHeldButton = nil

CHORD_DRAG_THRESHOLD = 8
chordDragState = { active = false, button = nil, startX = 0, startY = 0 }
progressionSlotRects = {}

function ChordButton:new(text, x, y, width, height, scaleNoteIndex, chordTypeIndex, chordIsInScale)

  local self = {}
  setmetatable(self, ChordButton)

  self.text = text
  self.getX = type(x) == "function" and x or function() return x end
  self.getY = type(y) == "function" and y or function() return y end
  self.getWidth = type(width) == "function" and width or function() return width end
  self.getHeight = type(height) == "function" and height or function() return height end
  self.x = x
  self.y = y
  self.width = width
  self.height = height
  self.scaleNoteIndex = scaleNoteIndex
  self.chordTypeIndex = chordTypeIndex
  self.chordIsInScale = chordIsInScale

  return self
end

function ChordButton:updateDimensions()
  if type(self.getWidth) == "function" then
    self.width = self.getWidth()
  end
  if type(self.getHeight) == "function" then
    self.height = self.getHeight()
  end
  if type(self.getX) == "function" then
    self.x = self.getX()
  end
  if type(self.getY) == "function" then
    self.y = self.getY()
  end
end

function ChordButton:isSelectedChordType()

	local selectedScaleNote = getSelectedScaleNote()
	local selectedChordType = getSelectedChordType(self.scaleNoteIndex)

	local chordTypeIsSelected = (tonumber(self.chordTypeIndex) == tonumber(selectedChordType))
	local scaleNoteIsNotSelected = (tonumber(self.scaleNoteIndex) ~= tonumber(selectedScaleNote))

	return chordTypeIsSelected and scaleNoteIsNotSelected
end

function ChordButton:isSelectedChordTypeAndSelectedScaleNote()

	local selectedScaleNote = getSelectedScaleNote()
	local selectedChordType = getSelectedChordType(self.scaleNoteIndex)

	local chordTypeIsSelected = (tonumber(self.chordTypeIndex) == tonumber(selectedChordType))
	local scaleNoteIsSelected = (tonumber(self.scaleNoteIndex) == tonumber(selectedScaleNote))

	return chordTypeIsSelected and scaleNoteIsSelected
end

function ChordButton:matchesCurrentlyPlayingChord()
	if not currentlyPlayingChord then return false end
	if not scaleChords[self.scaleNoteIndex] then return false end
	if not scaleChords[self.scaleNoteIndex][self.chordTypeIndex] then return false end
	
	local myChord = scaleChords[self.scaleNoteIndex][self.chordTypeIndex]
	local myRoot = scaleNotes[self.scaleNoteIndex]
	
	return (myRoot % 12) == (currentlyPlayingChord.rootNote % 12) and myChord.code == currentlyPlayingChord.chordCode
end


-- Background and text colour as Classic picks them (theme keys)
function ChordButton:colors(hovered)
  local bg
  if currentlyHeldButton == self then
    bg = "buttonPressed"
  elseif currentlyPlayingChord and self:matchesCurrentlyPlayingChord() then
    bg = "chordSelectedScaleNote"
  elseif currentlyPlayingChord then
    bg = hovered and "buttonHighlight" or (self.chordIsInScale and "buttonNormal" or "chordOutOfScale")
  elseif self:isSelectedChordTypeAndSelectedScaleNote() then
    bg = hovered and "chordSelectedScaleNoteHighlight" or "chordSelectedScaleNote"
  elseif self:isSelectedChordType() then
    bg = hovered and "chordSelectedHighlight" or "chordSelected"
  else
    bg = hovered and "buttonHighlight" or (self.chordIsInScale and "buttonNormal" or "chordOutOfScale")
  end

  local fg
  if currentlyHeldButton == self then
    fg = "buttonPressedText"
  elseif self:isSelectedChordTypeAndSelectedScaleNote() then
    fg = hovered and "textSelectedScaleNoteHighlight" or "textSelectedScaleNote"
  elseif self:isSelectedChordType() then
    fg = hovered and "textSelectedHighlight" or "textSelected"
  else
    fg = hovered and "textHighlight" or "textNormal"
  end
  return cgUI.themeColor(bg), cgUI.themeColor(fg), bg
end


local suggestionColorKeys = { strong = "chordSuggestionStrong", safe = "chordSuggestionSafe", spicy = "chordSuggestionSpicy" }

function ChordButton:draw(ctx, dl, x, y, hovered)
  local w, h = self.width, self.height
  local bg, fg, bgKey = self:colors(hovered)
  local x2, y2 = cgUI.card(dl, x, y, w, h, bg, bgKey, hovered)

  -- Harmonic Compass: a coloured dot bottom right (Classic: a square)
  local suggestionType = getSuggestionType(self.scaleNoteIndex)
  if showHarmonicCompass and suggestionType and self.chordIsInScale and #scaleNotes == 7 then
    local key = suggestionColorKeys[suggestionType]
    if key then
      ImGui.DrawList_AddCircleFilled(dl, x2 - s(7), y2 - s(7), math.max(2, s(3)), cgUI.themeColor(key))
    end
  end

  -- MIDI trigger set for this chord (trigger mode 1): yellow mark top left
  if midiTriggerEnabled and midiTriggerMode == 1 and getMidiTriggerNoteForChord(self.scaleNoteIndex, self.chordTypeIndex) then
    ImGui.DrawList_AddRectFilled(dl, x + s(3), y + s(3), x + s(3) + 8, y + s(3) + 8, cgUI.rgb(1, 0.85, 0.2, 1), 2)
  end

  cgUI.drawTextCentered(ctx, dl, x, y, x2 - x, y2 - y, tostring(self.text), fg)
end

function ChordButton:onPress()

	previewScaleChord()
end

function ChordButton:onCtrlPress()
	local chord = scaleChords[self.scaleNoteIndex][self.chordTypeIndex]
	if not chord then return end

	setSelectedScaleNote(self.scaleNoteIndex)
	setSelectedChordType(self.scaleNoteIndex, self.chordTypeIndex)

	local noteCount = 0
	if chord.pattern then
		for n = 1, #chord.pattern do
			if chord.pattern:sub(n, n) == '1' then noteCount = noteCount + 1 end
		end
	end
	if noteCount < 1 then noteCount = 4 end

	local nextInv = getChordInversionState(self.scaleNoteIndex) + 1
	if nextInv < 0 or nextInv >= noteCount then nextInv = 0 end
	setChordInversionState(self.scaleNoteIndex, nextInv)

	local root = scaleNotes[self.scaleNoteIndex]
	local octave = getOctave()
	local notes = getChordNotesArray(root, chord, octave)
	notes = applyArpPattern(notes)
	playScaleChord(notes)
	setNotesThatArePlaying(notes)
	updateChordText(root, chord, notes)
end

function ChordButton:onCtrlShiftPress()
	self:onShiftPress()
end

function ChordButton:onShiftPress()

	local chord = scaleChords[self.scaleNoteIndex][self.chordTypeIndex]
	if not chord then return end
	local actionDescription = "scale chord " .. self.scaleNoteIndex .. "  (" .. chord.code .. ")"
	playOrInsertScaleChord(actionDescription)
end

function ChordButton:onCtrlAltPress()
	self:onAltPress()
end

function ChordButton:onAltPress()


	local chord = scaleChords[self.scaleNoteIndex][self.chordTypeIndex]
	if not chord then return end
	addChordToProgression(self.scaleNoteIndex, self.chordTypeIndex, self.text, selectedProgressionSlot, getOctave(), getChordInversionState(self.scaleNoteIndex))
	

	setSelectedScaleNote(self.scaleNoteIndex)
	setSelectedChordType(self.scaleNoteIndex, self.chordTypeIndex)
	
	local root = scaleNotes[self.scaleNoteIndex]
	local octave = getOctave()
	local notes = getChordNotesArray(root, chord, octave)
	
	playScaleChord(notes)
	setNotesThatArePlaying(notes)
	updateChordText(root, chord, notes)
end


function ChordButton:onRightClick()
    local checkCompass = showHarmonicCompass and "!" or ""
    local existingTrigger = getMidiTriggerNoteForChord(self.scaleNoteIndex, self.chordTypeIndex)
    local triggerLabel = existingTrigger and ("Clear MIDI Trigger (" .. getMidiNoteName(existingTrigger) .. ")") or "Assign MIDI Trigger..."
    
    local menu = "Add to Progression (Alt+Click)|Insert to MIDI (Shift+Click)|Preview (Click)|"
    menu = menu .. "|" .. triggerLabel .. "|"
    menu = menu .. "|>Generate Leading Chords|"
    menu = menu .. "Add Diatonic ii-V-I to Progression|"
    menu = menu .. "Insert Diatonic ii-V-I to MIDI|"
    menu = menu .. "Insert Tritone Sub (ii-bII-I) to MIDI|<|"
    menu = menu .. checkCompass .. "Show Harmonic Compass (Suggestions)"
    
    gfx.x, gfx.y = gfx.mouse_x, gfx.mouse_y
    cgOpenMenu(menu, function(selection)
    
      if selection == 1 then
          self:onAltPress()
      elseif selection == 2 then
          self:onShiftPress()
      elseif selection == 3 then
          self:onPress()
      elseif selection == 4 then
          if existingTrigger then
              clearMidiTriggerMapping(self.scaleNoteIndex, self.chordTypeIndex)
          else
              midiTriggerLearnTarget = {scaleNoteIndex = self.scaleNoteIndex, chordTypeIndex = self.chordTypeIndex}
          end
      elseif selection == 5 then
          generateLeadingChords(self.scaleNoteIndex, 1, false)
      elseif selection == 6 then
          generateLeadingChords(self.scaleNoteIndex, 1, true)
      elseif selection == 7 then
          generateLeadingChords(self.scaleNoteIndex, 2, true)
      elseif selection == 8 then
          showHarmonicCompass = not showHarmonicCompass
          setPersistentValue(ConfigKeys.showHarmonicCompass, tostring(showHarmonicCompass))
      end
    end)
end

local function shiftModifierIsHeldDown()
	return gfx.mouse_cap & 8 == 8
end

local function ctrlModifierIsHeldDown()
	return gfx.mouse_cap & 4 == 4
end

local function altModifierIsHeldDown()
	return gfx.mouse_cap & 16 == 16
end

-- The actions, Classic's code: they run at the start of a frame (cgLater),
-- with the mouse_cap of the moment and the mouse position in window (gfx)
-- coordinates.
function ChordButton:press(mx, my)
	currentlyHeldButton = self
	lastPlayedChord = self

	setSelectedScaleNote(self.scaleNoteIndex)
	setSelectedChordType(self.scaleNoteIndex, self.chordTypeIndex)
	currentlyPlayingChord = nil

	if ctrlModifierIsHeldDown() and shiftModifierIsHeldDown() then
		self:onCtrlShiftPress()
	elseif ctrlModifierIsHeldDown() and altModifierIsHeldDown() then
		self:onCtrlAltPress()
	elseif ctrlModifierIsHeldDown() then
		self:onCtrlPress()
	elseif shiftModifierIsHeldDown() then
		self:onShiftPress()
	elseif altModifierIsHeldDown() then
		self:onAltPress()
	else
		chordDragState.active = false
		chordDragState.button = self
		chordDragState.startX = mx
		chordDragState.startY = my
		self:onPress()
	end
end

function ChordButton:startDrag()
	chordDragState.active = true
	stopAllNotesFromPlaying()
	lastPlayedChord = nil
end

function ChordButton:release(mx, my)
	if currentlyHeldButton ~= self then return end

	if chordDragState.button == self and chordDragState.active then
		local dropSlot = nil
		for i = 1, maxProgressionSlots do
			local r = progressionSlotRects[i]
			if r and mx >= r.x and mx <= r.x + r.w
			   and my >= r.y and my <= r.y + r.h then
				dropSlot = i
				break
			end
		end
		if dropSlot then
			addChordToProgression(self.scaleNoteIndex, self.chordTypeIndex, self.text, dropSlot, getOctave(), getChordInversionState(self.scaleNoteIndex))
			selectedProgressionSlot = dropSlot
		end
		stopAllNotesFromPlaying()
		lastPlayedChord = nil
	elseif not holdModeEnabled then
		stopAllNotesFromPlaying()
		lastPlayedChord = nil
	end

	if chordDragState.button == self then
		chordDragState.active = false
		chordDragState.button = nil
	end

	currentlyHeldButton = nil
end

-- Input as Classic: a press counts whenever the button is down over the chord
-- and nothing has taken this press yet (so sliding onto a chord with the button
-- held from empty space plays it, as before); hover is by position, also
-- while another item is held. Dragging past CHORD_DRAG_THRESHOLD without
-- modifiers starts a drag to the slots; letting go ends the press.
function ChordButton:frame(ctx, dl)
  local x, y = ImGui.GetCursorScreenPos(ctx)
  ImGui.InvisibleButton(ctx, "##" .. tostring(self), math.max(1, math.floor(self.width)), math.max(1, math.floor(self.height)),
    ImGui.ButtonFlags_MouseButtonLeft | ImGui.ButtonFlags_MouseButtonRight)
  local hovered = ImGui.IsItemHovered(ctx, ImGui.HoveredFlags_AllowWhenBlockedByActiveItem) and not dropdownBlocksInput
  self:draw(ctx, dl, x, y, hovered)
  -- make-over: ghost notes on the piano for the chord under the mouse
  if hovered then cgGhostHover = { sni = self.scaleNoteIndex, cti = self.chordTypeIndex, t = reaper.time_precise() } end

  -- the mouse in window coordinates, like progressionSlotRects
  local mx, my = ImGui.GetMousePos(ctx)
  mx, my = mx - (x - self.x), my - (y - self.y)
  -- the window's own button state (gfx.mouse_cap, as Classic): only a press
  -- that began in this window. ImGui.IsMouseDown also saw a press in another
  -- window, e.g. dragging the Circle of Fifths window over the chords: it
  -- trails the mouse by a frame, so the mouse got over a chord button with
  -- the button down and the chord played.
  local leftDown = (gfx.mouse_cap & 1) == 1

  if mouseButtonIsNotPressedDown and hovered and leftDown and not cgMenuMouseBlocked() then
    mouseButtonIsNotPressedDown = false
    cgLater(function() self:press(mx, my) end)
  end

  if currentlyHeldButton == self and leftDown and chordDragState.button == self and not chordDragState.active then
    local ctrl, shift, alt = cgUI.mods(ctx)
    if not (ctrl or shift or alt) then
      local dx, dy = mx - chordDragState.startX, my - chordDragState.startY
      if (dx * dx + dy * dy) > (CHORD_DRAG_THRESHOLD * CHORD_DRAG_THRESHOLD) then
        cgLater(function() self:startDrag() end)
      end
    end
  end

  if currentlyHeldButton == self and not leftDown then
    cgLater(function() self:release(mx, my) end)
  end

  if mouseButtonIsNotPressedDown and hovered and (gfx.mouse_cap & 2) == 2 and not cgMenuMouseBlocked() then
    mouseButtonIsNotPressedDown = false
    cgLater(function() self:onRightClick() end)
  end
end

function ChordButton:update()

	self:updateDimensions()
	cgUI.place(self, ChordButton.frame)

	-- tooltip from the gfx hover test, until tooltips are replaced
	if tooltipsEnabled and mouseIsHoveringOver(self) then
		local tooltip = "Click: Preview\nShift+Click: Insert\nAlt+Click: Add to slot\nCtrl+Click: Cycle inversion\nDrag: Drop on slot"
		
		local triggerNote = getMidiTriggerNoteForChord(self.scaleNoteIndex, self.chordTypeIndex)
		if triggerNote then
		    tooltip = tooltip .. "\nMIDI Trigger: " .. getMidiNoteName(triggerNote)
		end
		
        if showHarmonicCompass and self.chordIsInScale and #scaleNotes == 7 then
            local suggestionType = getSuggestionType(self.scaleNoteIndex)
            if suggestionType then
                local suggestionText = ""
                if suggestionType == "strong" then
                    suggestionText = "Strong Resolution (Green)"
                elseif suggestionType == "safe" then
                    suggestionText = "Safe Step (Blue)"
                elseif suggestionType == "spicy" then
                    suggestionText = "Spicy/Deceptive (Orange)"
                end
                tooltip = tooltip .. "\nSuggestion: " .. suggestionText
            end
        end

		local currentScale = scales[getScaleType()]
		if currentScale.isCustom then
			local chord = scaleChords[self.scaleNoteIndex][self.chordTypeIndex]
			if chord then
				local stepIntervals, cumulativeIntervals = getChordIntervals(chord)
				if stepIntervals then
					tooltip = tooltip .. "\n" .. self.text .. " intervals: " .. stepIntervals .. " (steps) | " .. cumulativeIntervals .. " (from root)"
				end
			end
		end
		
		queueTooltip(tooltip, gfx.mouse_x, gfx.mouse_y)
	end
end


--------------------------------------------------------------------------------
-- Real ReaImGui parts, replacing the gfx ones kind by kind (see PARITY.md).
-- An element keeps its gfx-space rectangle (x, y, width, height). Its update()
-- hands a callback to gfx.imgui at the element's corner; the callback draws
-- with the ImGui draw list and puts an invisible ImGui button on top for the
-- mouse. Clicks act on press, as in Classic: one action per press
-- (mouseButtonIsNotPressedDown), nothing while a slot panel is open
-- (dropdownBlocksInput). The action runs at the start of the next frame (cgLater).
cgUI = { fonts = {}, attachedTo = {} }

-- "RRGGBB" (theme and custom colours) -> ImGui 0xRRGGBBAA
-- (opaque colours are kept per hex: every card and pill asks every frame)
cgColorCache = {}
function cgUI.color(hex, alpha)
  if alpha == nil or alpha == 1 then
    local v = cgColorCache[hex]
    if not v then
      v = ((tonumber(hex, 16) or 0) << 8) | 0xFF
      cgColorCache[hex] = v
    end
    return v
  end
  return ((tonumber(hex, 16) or 0) << 8) | (math.floor(alpha * 255 + 0.5) & 0xFF)
end

function cgUI.c255(v) return math.floor(math.max(0, math.min(1, v)) * 255 + 0.5) end
function cgUI.rgb(r, g, b, a)
  local c = cgUI.c255
  return (c(r) << 24) | (c(g) << 16) | (c(b) << 8) | c(a or 1)
end

function cgUI.themeColor(key, alpha) return cgUI.color(getThemeColor(key), alpha) end

-- the default face, size and flags (Classic's applyDefaultFont)
-- The ImGui face's Font button has its own setting (off = Barlow, the
-- default; on = JetBrains Mono), so Classic's monospace choice is untouched.
-- read once and kept (defaultFont asks for it for every text drawn)
cgUI.mono = reaper.GetExtState("TK_ChordGun_ImGui", "useMonospaceFont") == "1"
function cgUI.useMono() return cgUI.mono end
function cgUI.toggleMono()
  cgUI.mono = not cgUI.mono
  reaper.SetExtState("TK_ChordGun_ImGui", "useMonospaceFont", cgUI.mono and "1" or "0", true)
end

function cgUI.defaultFont()
  if cgUI.useMono() then return "Mono", fontSize(14), ImGui.FontFlags_None end
  return "UI", fontSize(15), ImGui.FontFlags_None
end

-- The fonts ChordGun ships in its Fonts folder (as TK GTR2MIDI: Barlow Semi
-- Condensed for the interface, JetBrains Mono for the Font button; SIL Open
-- Font Licence). Arial asked anywhere becomes Barlow, bold its SemiBold
-- face. A missing file falls back to the system font asked for.
CG_FONT_DIR = (debug.getinfo(1, "S").source:match("@?(.*)") or ""):match("(.+)[/\\]") or "."
CG_FONT_DIR = CG_FONT_DIR .. "/Fonts/"
CG_FONT_FILES = {
  UI     = { "BarlowSemiCondensed-Medium.ttf", "BarlowSemiCondensed-SemiBold.ttf", fallback = "Arial" },
  UIBold = { "BarlowSemiCondensed-Bold.ttf", "BarlowSemiCondensed-Bold.ttf", fallback = "Arial" },
  Mono   = { "JetBrainsMono-Medium.ttf", "JetBrainsMono-Medium.ttf", fallback = "Consolas", synthBold = true },
}
CG_FONT_FILES.Arial = CG_FONT_FILES.UI

-- One ImGui font per face and style, attached to the window's context once.
-- A gfx font size is used as the ImGui size unchanged, as gfx2imgui does,
-- so replaced parts look the same as the gfx parts next to them.
function cgUI.font(ctx, face, flags)
  local key = face .. "|" .. flags
  local font = cgUI.fonts[key]
  if not font or not ImGui.ValidatePtr(font, "ImGui_Font*") then
    local files = CG_FONT_FILES[face]
    local bold = flags & ImGui.FontFlags_Bold ~= 0
    local path = files and (CG_FONT_DIR .. files[bold and 2 or 1])
    if path and reaper.file_exists(path) then
      local extra = (files.synthBold and bold) and ImGui.FontFlags_Bold or ImGui.FontFlags_None
      font = ImGui.CreateFontFromFile(path, 0, extra)
    end
    if not font then font = ImGui.CreateFont(files and files.fallback or face, flags) end
    cgUI.fonts[key], cgUI.attachedTo[key] = font, nil
  end
  if cgUI.attachedTo[key] ~= ctx then
    ImGui.Attach(ctx, font)
    cgUI.attachedTo[key] = ctx
  end
  return font
end

-- width and height of text (gfx.measurestr); default font unless face/size given
function cgUI.textSize(ctx, text, face, size, flags)
  if not face then face, size, flags = cgUI.defaultFont() end
  flags = flags or ImGui.FontFlags_None
  ImGui.PushFont(ctx, cgUI.font(ctx, face, flags), size)
  local tw, th = ImGui.CalcTextSize(ctx, text)
  ImGui.PopFont(ctx)
  return tw, th
end

-- text with its top-left corner at x, y in the default font (gfx.drawstr;
-- gfx2imgui floors text positions too)
function cgUI.drawText(ctx, dl, x, y, text, col, face, size, flags)
  if not face then face, size, flags = cgUI.defaultFont() end
  flags = flags or ImGui.FontFlags_None
  ImGui.DrawList_AddTextEx(dl, cgUI.font(ctx, face, flags), size, math.floor(x), math.floor(y), col, text)
end

-- text centred in a box, in the default font; with maxW, a text wider than
-- that is drawn smaller until it fits (make-over labels; never below 8 px)
function cgUI.drawTextCentered(ctx, dl, x, y, w, h, text, col, maxW)
  local tw, th = cgUI.textSize(ctx, text)
  if maxW and tw > maxW and maxW > 0 then
    local face, size, flags = cgUI.defaultFont()
    while size > 8 and tw > maxW do
      size = size - 1
      tw, th = cgUI.textSize(ctx, text, face, size, flags)
    end
    cgUI.drawText(ctx, dl, x + (w - tw) / 2, y + (h - th) / 2, text, col, face, size, flags)
    return
  end
  cgUI.drawText(ctx, dl, x + (w - tw) / 2, y + (h - th) / 2, text, col)
end

-- gfx.rect(x, y, w, h, filled) at window position x, y (ox, oy = the window
-- origin on screen). gfx cuts each value to a whole pixel, so this does too.
function cgUI.gfxRect(dl, ox, oy, x, y, w, h, col, filled)
  local fx, fy, fw, fh = ox + math.floor(x), oy + math.floor(y), math.floor(w), math.floor(h)
  if fw <= 0 or fh <= 0 then return end
  if filled == false or filled == 0 then
    ImGui.DrawList_AddRect(dl, fx + 0.5, fy + 0.5, fx + fw - 0.5, fy + fh - 0.5, col)
  else
    ImGui.DrawList_AddRectFilled(dl, fx, fy, fx + fw, fy + fh, col)
  end
end

-- Draw on top of everything drawn so far, in window coordinates:
-- fn(ctx, draw_list, ox, oy) with ox, oy the window origin on screen.
function cgUI.overlay(fn)
  local gx, gy = gfx.x, gfx.y
  gfx.x, gfx.y = 0, 0
  gfx.imgui(function(ctx, dl)
    local ox, oy = ImGui.GetCursorScreenPos(ctx)
    fn(ctx, dl, ox, oy)
  end)
  gfx.x, gfx.y = gx, gy
end

-- gfx.rect(x, y, w, h, 0): a 1-pixel outline on the outer pixels of the box
function cgUI.outline(dl, x, y, w, h, col)
  ImGui.DrawList_AddRect(dl, x + 0.5, y + 0.5, x + w - 0.5, y + h - 0.5, col)
end

-- The element's invisible button. Returns its screen corner, whether it is
-- hovered (never while a slot panel is open, like mouseIsHoveringOver) and the
-- press that may act this frame: "left", "right" or nil.
function cgUI.button(ctx, element)
  local x, y = ImGui.GetCursorScreenPos(ctx)
  local w, h = math.max(1, math.floor(element.width)), math.max(1, math.floor(element.height))
  ImGui.InvisibleButton(ctx, "##" .. tostring(element), w, h,
    ImGui.ButtonFlags_MouseButtonLeft | ImGui.ButtonFlags_MouseButtonRight)
  local hovered = ImGui.IsItemHovered(ctx) and not dropdownBlocksInput
  local press
  if hovered and mouseButtonIsNotPressedDown then
    if ImGui.IsItemClicked(ctx, ImGui.MouseButton_Left) then press = "left"
    elseif ImGui.IsItemClicked(ctx, ImGui.MouseButton_Right) then press = "right" end
  end
  return x, y, hovered, press
end

function cgUI.mods(ctx)
  local mods = ImGui.GetKeyMods(ctx)
  return mods & ImGui.Mod_Ctrl ~= 0, mods & ImGui.Mod_Shift ~= 0, mods & ImGui.Mod_Alt ~= 0
end

-- Run frame(element, ctx, draw_list) inside the ImGui window at the element's
-- corner (moved by dx, dy when given).
function cgUI.place(element, frame, dx, dy)
  local gx, gy = gfx.x, gfx.y
  gfx.x, gfx.y = element.x + (dx or 0), element.y + (dy or 0)
  gfx.imgui(function(ctx, dl) frame(element, ctx, dl) end)
  gfx.x, gfx.y = gx, gy
end

-- Make-over step 3: dropdowns and value boxes are fields as in GTR2MIDI: a
-- rounded box (Studio: the pill colours; other themes: the dropdown or value
-- box colours) with a thin border that lights up on hover, and line icons.
-- kind "dropdown" or "valueBox". Draws inside x..x+w, y..y+h.
function cgUI.field(dl, x, y, w, h, kind, hovered)
  local bg, bd, bdAlpha
  if getThemeColor("pill") then
    bg, bd = getThemeColor("pill"), getThemeColor(hovered and "pillHover" or "pillBorder")
  else
    bg = getThemeColor(kind .. "Background")
    if hovered then
      bd, bdAlpha = getThemeColor(kind .. "Text"), 0.55
    else
      bd = getThemeColor(kind .. "Outline")
    end
  end
  local r = math.max(2, math.min(math.floor(h / 2), s(4)))
  ImGui.DrawList_AddRectFilled(dl, x, y, x + w, y + h, cgUI.color(bg), r)
  ImGui.DrawList_AddRect(dl, x + 0.5, y + 0.5, x + w - 0.5, y + h - 0.5, cgUI.color(bd, bdAlpha), r, ImGui.DrawFlags_None or 0, 1)
end

-- GTR2MIDI's line icons on a 24-unit grid: "caret" (down), "left", "right"
function cgUI.icon(dl, name, x, y, size, col)
  local k = size / 24
  local th = math.max(1.2, 2 * k)
  local function L(a, b, c, d) ImGui.DrawList_AddLine(dl, x + a * k, y + b * k, x + c * k, y + d * k, col, th) end
  if name == "caret" then L(6, 9, 12, 15); L(12, 15, 18, 9)
  elseif name == "left" then L(15, 6, 9, 12); L(9, 12, 15, 18)
  elseif name == "right" then L(9, 6, 15, 12); L(15, 12, 9, 18)
  elseif name == "plus" then L(12, 6, 12, 18); L(6, 12, 18, 12)
  elseif name == "up" then L(6, 15, 12, 9); L(12, 9, 18, 15)
  elseif name == "close" then L(7, 7, 17, 17); L(17, 7, 7, 17)
  elseif name == "pin" then -- TK GTR2MIDI's pin
    L(8, 3, 16, 3); L(9, 3, 9, 10); L(15, 3, 15, 10); L(9, 10, 5, 15); L(15, 10, 19, 15); L(5, 15, 19, 15); L(12, 15, 12, 22)
  elseif name == "lock" then -- TK GTR2MIDI's lock
    ImGui.DrawList_AddRect(dl, x + 4 * k, y + 11 * k, x + 20 * k, y + 21 * k, col, 2 * k, ImGui.DrawFlags_None or 0, th)
    if ImGui.DrawList_PathArcTo then
      ImGui.DrawList_PathArcTo(dl, x + 12 * k, y + 8 * k, 4.5 * k, math.pi, 2 * math.pi, 12)
      ImGui.DrawList_PathStroke(dl, col, 0, th)
    end
    L(7.5, 8, 7.5, 11); L(16.5, 8, 16.5, 11)
  elseif name == "undo" or name == "redo" then -- a U-turn arrow
    local m = name == "redo" and function(v) return 24 - v end or function(v) return v end
    local function A(cx, cy, r, a1, a2)
      if ImGui.DrawList_PathArcTo then
        ImGui.DrawList_PathArcTo(dl, x + cx * k, y + cy * k, r * k, a1, a2, 12)
        ImGui.DrawList_PathStroke(dl, col, 0, th)
      else
        L(cx + r, cy - r, cx + r, cy + r)
      end
    end
    L(m(5), 8, m(14), 8); L(m(14), 18, m(9), 18)
    if name == "redo" then A(10, 13, 5, 1.5 * math.pi, 0.5 * math.pi) else A(14, 13, 5, -0.5 * math.pi, 0.5 * math.pi) end
    L(m(5), 8, m(9), 4); L(m(5), 8, m(9), 12)
  elseif name == "import" then -- an arrow down into a tray
    L(4, 14, 4, 20); L(4, 20, 20, 20); L(20, 20, 20, 14)
    L(12, 3, 12, 15); L(7.5, 10.5, 12, 15); L(16.5, 10.5, 12, 15)
  elseif name == "gear" then -- a ring, a hub and eight teeth
    ImGui.DrawList_AddCircle(dl, x + 12 * k, y + 12 * k, 6.5 * k, col, 0, th)
    ImGui.DrawList_AddCircle(dl, x + 12 * k, y + 12 * k, 2.6 * k, col, 0, th)
    for i = 0, 7 do
      local a = i * math.pi / 4
      local c, s = math.cos(a), math.sin(a)
      ImGui.DrawList_AddLine(dl, x + (12 + 6.5 * c) * k, y + (12 + 6.5 * s) * k, x + (12 + 9.5 * c) * k, y + (12 + 9.5 * s) * k, col, th * 1.6)
    end
  elseif name == "help" then -- a question mark in a ring
    ImGui.DrawList_AddCircle(dl, x + 12 * k, y + 12 * k, 9.5 * k, col, 0, th)
    if ImGui.DrawList_PathArcTo then
      ImGui.DrawList_PathArcTo(dl, x + 12 * k, y + 9.5 * k, 3 * k, math.pi, 2.5 * math.pi, 12)
      ImGui.DrawList_PathStroke(dl, col, 0, th)
    else
      L(9, 9.5, 12, 6.5); L(12, 6.5, 15, 9.5)
    end
    L(12, 12.5, 12, 14.6)
    ImGui.DrawList_AddCircleFilled(dl, x + 12 * k, y + 17.6 * k, math.max(0.9, 1.2 * k), col)
  elseif name == "fifths" then -- a ring with the twelve keys as dots
    ImGui.DrawList_AddCircle(dl, x + 12 * k, y + 12 * k, 9.5 * k, col, 0, th)
    for i = 0, 11 do
      local a = i * math.pi / 6
      ImGui.DrawList_AddCircleFilled(dl, x + (12 + 5.2 * math.sin(a)) * k, y + (12 - 5.2 * math.cos(a)) * k, math.max(0.8, (i == 0 and 1.7 or 1.05) * k), col)
    end
  end
end

-- the icon colour: dim, brighter on hover (Studio: GTR2MIDI's dim / white)
function cgUI.iconColour(hovered, textKey)
  if getThemeColor("pill") then return cgUI.color(hovered and "FFFFFF" or "9A9CA1") end
  return cgUI.themeColor(hovered and textKey or "iconColor")
end

-- Octave and inversion boxes. Classic: background, outline 1 px outside on the
-- left/top, an arrow at each end, the value centred. A left press (any
-- modifier) on an arrow end runs onLeft or onRight: the left end is hitWidth
-- wide from x - pad, y - pad; the right end hitWidth wide up to x + w, from
-- y - 1 (left wins where they overlap). The invisible button covers all of it
-- and is placed at x - pad, y - pad (update passes -pad to cgUI.place).
function cgUI.valueBox(box, ctx, dl, text, pad, hitWidth, onLeft, onRight)
  local bx, by = ImGui.GetCursorScreenPos(ctx)
  local w, h = box.width, box.height
  ImGui.InvisibleButton(ctx, "##" .. tostring(box), math.max(1, math.floor(w + pad)), math.max(1, math.floor(h + pad)),
    ImGui.ButtonFlags_MouseButtonLeft)
  local hovered = ImGui.IsItemHovered(ctx) and not dropdownBlocksInput
  local x, y = bx + pad, by + pad

  -- a field with a chevron at each end; the end under the mouse lights up
  -- (the ends are the click zones below)
  local mx = ImGui.GetMousePos(ctx)
  local overLeft = hovered and mx < x - pad + hitWidth
  local overRight = hovered and not overLeft and mx >= x + w - hitWidth
  cgUI.field(dl, x, y, w, h, "valueBox", hovered)
  local isz = math.max(8, math.min(s(12), h - 2))
  local iy = y + math.floor((h - isz) / 2)
  cgUI.icon(dl, "left", x + s(1), iy, isz, cgUI.iconColour(overLeft, "valueBoxText"))
  cgUI.icon(dl, "right", x + w - isz - s(1), iy, isz, cgUI.iconColour(overRight, "valueBoxText"))
  cgUI.drawTextCentered(ctx, dl, x, y, w, h, tostring(text), cgUI.themeColor("valueBoxText"), w - 2 * (isz + s(2)))

  if hovered and mouseButtonIsNotPressedDown and ImGui.IsItemClicked(ctx, ImGui.MouseButton_Left) then
    local mx, my = ImGui.GetMousePos(ctx)
    if mx < x - pad + hitWidth then
      mouseButtonIsNotPressedDown = false
      cgLater(onLeft)
    elseif mx >= x + w - hitWidth and my >= y - 1 then
      mouseButtonIsNotPressedDown = false
      cgLater(onRight)
    end
  end
end

-- Classic queues tooltips from the gfx hover test while updating; kept as is
-- until tooltips themselves are replaced.
function cgUI.queueTooltip(element)
  if tooltipsEnabled and element.getTooltip and mouseIsHoveringOver(element) then
    local tooltip = element.getTooltip()
    if tooltip then queueTooltip(tooltip, gfx.mouse_x, gfx.mouse_y) end
  end
end

-- Make-over step 2: every text button is a GTR2MIDI-style pill, in every
-- theme: rounded, a fill and a thin border; hover lights the border and the
-- text; "on" is the accent (outline, text, a faint accent fill); held down it
-- darkens. Studio has its own pill colours; the other themes use their
-- button colours. kind "top": Classic's borderless second-row buttons (they
-- sit 1 px apart, so the pill keeps s(2) free left and right); "bottom":
-- Classic's bordered buttons (s(1) free all round); "bar": a bordered
-- button in the top bar (Sync, Vel), as high as the fields beside it (s(1)
-- free left and right only). custom: a background
-- colour (hex) the button asks for. The hit area stays the element's.
-- Returns the text colour to use.
function cgUI.pill(ctx, dl, x, y, w, h, hovered, held, on, kind, custom)
  local function hex(key, fallback) return getThemeColor(key) or getThemeColor(fallback) end
  local top = kind == "top"
  local ix, iy = top and s(2) or s(1), (top or kind == "bar") and 0 or s(1)
  local x1, y1, x2, y2 = x + ix, y + iy, x + w - ix, y + h - iy
  if x2 - x1 < 6 or y2 - y1 < 6 then x1, y1, x2, y2 = x, y, x + w, y + h end
  local studio = getThemeColor("pill") ~= nil
  local bg = custom or ((hovered and not studio) and hex("bottomButtonBgHover", "bottomButtonBg")) or hex("pill", "bottomButtonBg")
  local bd = studio and hex(hovered and "pillHover" or "pillBorder", "pillBorder") or nil
  local text = hex(hovered and "pillTextHover" or "pillText", top and (hovered and "topButtonTextHover" or "topButtonText") or "bottomButtonText")
  local bdAlpha
  if not bd then
    -- the other themes: a border in the text colour, faint, brighter on hover
    bd, bdAlpha = hex(top and "topButtonText" or "bottomButtonText", "textNormal"), hovered and 0.55 or 0.22
  end
  if on then
    local onHex = getThemeColor("accent") or getThemeColor(top and "topButtonTextHover" or "bottomButtonTextActive")
    bg, bd, bdAlpha, text = cgMixHex(bg, onHex, 0.16), onHex, nil, onHex
  end
  if held and hovered then bg = cgMixHex(bg, "000000", 0.3) end
  local r = math.max(2, math.min(math.floor((y2 - y1) / 2), s(4)))
  ImGui.DrawList_AddRectFilled(dl, x1, y1, x2, y2, cgUI.color(bg), r)
  ImGui.DrawList_AddRect(dl, x1 + 0.5, y1 + 0.5, x2 - 0.5, y2 - 0.5, cgUI.color(bd, bdAlpha), r, ImGui.DrawFlags_None or 0, 1)
  return cgUI.color(text)
end

-- Make-over step 5: a chord button is a card as in GTR2MIDI. It fills its
-- cell less s(2) at the right and bottom (the grid's 2 px spacing becomes a
-- 4 px gap, and the cards line up with the header chips), rounded, a 1 px
-- border inside: the outline colour, lighter on hover; an accent-filled card
-- (the selected chord, the playing chord, a held button) gets a border in
-- its own colour. Returns the card's corners.
function cgUI.card(dl, x, y, w, h, bg, bgKey, hovered)
  local x2, y2 = x + w - s(2), y + h - s(2)
  local r = math.max(2, math.min(math.floor((y2 - y) / 2), s(4)))
  ImGui.DrawList_AddRectFilled(dl, x, y, x2, y2, bg, r)
  local bd
  if bgKey == "buttonPressed" or bgKey == "chordSelectedScaleNote" or bgKey == "chordSelectedScaleNoteHighlight" then
    bd = bg
  elseif getThemeColor("pill") then
    bd = cgUI.themeColor(hovered and "pillHover" or "buttonOutline")
  else
    bd = hovered and cgUI.themeColor("textHighlight", 0.45) or cgUI.themeColor("buttonOutline")
  end
  ImGui.DrawList_AddRect(dl, x + 0.5, y + 0.5, x2 - 0.5, y2 - 0.5, bd, r, ImGui.DrawFlags_None or 0, 1)
  return x2, y2
end

-- the panel under a slot (settings, velocity): a rounded card as wide as
-- the slot card above it
function cgUI.slotPanel(dl, ox, oy, x, y, w, h)
  local x1, y1 = ox + x, oy + y
  local x2, y2 = x1 + math.floor(w) - s(2), y1 + math.floor(h)
  local r = math.max(2, math.min(math.floor((y2 - y1) / 2), s(5)))
  ImGui.DrawList_AddRectFilled(dl, x1, y1, x2, y2, cgUI.themeColor("slotArrowBg"), r)
  local bd = getThemeColor("pill") and cgUI.themeColor("pillBorder") or cgUI.themeColor("slotOutline")
  ImGui.DrawList_AddRect(dl, x1 + 0.5, y1 + 0.5, x2 - 0.5, y2 - 0.5, bd, r, ImGui.DrawFlags_None or 0, 1)
end

SimpleButton = {}
SimpleButton.__index = SimpleButton

function SimpleButton:new(text, x, y, width, height, onClick, onRightClick, getTooltip, drawBorder, customColorFn, customTextColorFn)
	local self = {}
	setmetatable(self, SimpleButton)
	self.text = text
	self.getText = type(text) == "function" and text or function() return text end
	self.x = x
	self.y = y
	self.width = width
	self.height = height
	self.onClick = onClick
	self.onRightClick = onRightClick
	self.getTooltip = getTooltip
  self.drawBorder = drawBorder
  self.customColorFn = customColorFn
  self.customTextColorFn = customTextColorFn
	return self
end

function SimpleButton:draw(ctx, dl, x, y, hovered, held)
  local w, h = self.width, self.height
  local textColor
  local displayText = self.getText()
  if displayText == "" and self.drawBorder then
    -- an empty cell of the chord grid, not a button: a faint card
    local x2, y2 = x + w - s(2), y + h - s(2)
    local r = math.max(2, math.min(math.floor((y2 - y) / 2), s(4)))
    ImGui.DrawList_AddRectFilled(dl, x, y, x2, y2, cgUI.themeColor("bottomButtonBg", 0.35), r)
    ImGui.DrawList_AddRect(dl, x + 0.5, y + 0.5, x2 - 0.5, y2 - 0.5, cgUI.themeColor("buttonOutline", 0.35), r, ImGui.DrawFlags_None or 0, 1)
    return
  end
  local customColor = self.customColorFn and self.customColorFn()
  textColor = cgUI.pill(ctx, dl, x, y, w, h, hovered, held, false, self.pillKind or (self.drawBorder and "bottom" or "top"), customColor)
  local customTextColor = self.customTextColorFn and self.customTextColorFn()
  if customTextColor then textColor = cgUI.color(customTextColor) end

  if displayText == "__ARROW_UP__" or displayText == "__ARROW_DOWN__" then
    local cx, cy = x + w / 2, y + h / 2
    local s = math.min(w, h) / 4
    local d = displayText == "__ARROW_UP__" and 1 or -1
    ImGui.DrawList_AddTriangleFilled(dl, cx, cy - s * d, cx - s, cy + s * d, cx + s, cy + s * d, textColor)
  else
    cgUI.drawTextCentered(ctx, dl, x, y, w, h, tostring(displayText or ""), textColor, w - s(6))
  end
end

function SimpleButton:frame(ctx, dl)
  local x, y, hovered, press = cgUI.button(ctx, self)
  self:draw(ctx, dl, x, y, hovered, ImGui.IsItemActive(ctx))
  if press == "right" then
    -- Classic: only a plain right-click (gfx.mouse_cap == 2) opens it
    local ctrl, shift, alt = cgUI.mods(ctx)
    if self.onRightClick and not (ctrl or shift or alt) and not ImGui.IsMouseDown(ctx, ImGui.MouseButton_Left) then
      mouseButtonIsNotPressedDown = false
      cgLater(self.onRightClick)
    end
  elseif press == "left" then
    mouseButtonIsNotPressedDown = false
    if self.onClick then cgLater(self.onClick) end
  end
end

function SimpleButton:update()
  cgUI.queueTooltip(self)
  cgUI.place(self, SimpleButton.frame)
end


ToggleButton = {}
ToggleButton.__index = ToggleButton

function ToggleButton:new(text, x, y, width, height, getState, onToggle, onRightClick, getTooltip, drawBorder)
	local self = {}
	setmetatable(self, ToggleButton)
	self.text = text
	self.x = x
	self.y = y
	self.width = width
	self.height = height
	self.getState = getState
	self.onToggle = onToggle
	self.onRightClick = onRightClick
	self.getTooltip = getTooltip
  self.drawBorder = drawBorder
	return self
end

function ToggleButton:draw(ctx, dl, x, y, hovered, held)
  local w, h = self.width, self.height
  local isActive = self.getState() and true or false
  local textColor = cgUI.pill(ctx, dl, x, y, w, h, hovered, held, isActive, self.drawBorder and "bottom" or "top")
  cgUI.drawTextCentered(ctx, dl, x, y, w, h, self.text, textColor, w - s(6))
end

-- MIDI Trigger as a pill (make-over; was a socket icon in the chord
-- display): on while MIDI trigger is on; while learning, its border pulses.
-- Click toggles, right-click (or Ctrl+click) opens its settings.
function cgTriggerPill(x, y, w, h, onClick, getTooltip, onRightClick)
  local b = ToggleButton:new("Trigger", x, y, w, h, function() return midiTriggerEnabled end, onClick, onRightClick, getTooltip)
  b.draw = function(self, ctx, dl, bx, by, hovered, held)
    ToggleButton.draw(self, ctx, dl, bx, by, hovered, held)
    if midiTriggerLearnTarget ~= nil then
      local now = reaper.time_precise and reaper.time_precise() or 0
      local pulse = 0.5 + 0.5 * math.sin(now * 6)
      local r = math.max(2, math.min(math.floor(self.height / 2), s(4)))
      ImGui.DrawList_AddRect(dl, bx + 0.5, by + 0.5, bx + self.width - 0.5, by + self.height - 0.5,
        cgUI.rgb(0.35 + 0.45 * pulse, 0.65 + 0.25 * pulse, 1, 1), r, ImGui.DrawFlags_None or 0, 2)
    end
  end
  return b
end

function ToggleButton:frame(ctx, dl)
  local x, y, hovered, press = cgUI.button(ctx, self)
  self:draw(ctx, dl, x, y, hovered, ImGui.IsItemActive(ctx))
  if press == "left" then
    mouseButtonIsNotPressedDown = false
    -- Ctrl+click opens what right-click opens (the settings menu)
    if self.onRightClick and (cgUI.mods(ctx)) then
      cgLater(self.onRightClick)
    else
      cgLater(self.onToggle)
    end
  elseif press == "right" then
    mouseButtonIsNotPressedDown = false
    if self.onRightClick then cgLater(self.onRightClick) end
  end
end

function ToggleButton:update()
  cgUI.queueTooltip(self)
  cgUI.place(self, ToggleButton.frame)
end


CycleButton = {}
CycleButton.__index = CycleButton

function CycleButton:new(x, y, width, height, options, getCurrentIndex, onCycle, drawBorder)
	local self = {}
	setmetatable(self, CycleButton)
	self.x = x
	self.y = y
	self.width = width
	self.height = height
	self.options = options
	self.getCurrentIndex = getCurrentIndex
	self.onCycle = onCycle
	self.drawBorder = drawBorder
	return self
end

function CycleButton:draw(ctx, dl, x, y, hovered, held)
  local w, h = self.width, self.height
  local currentIndex = self.getCurrentIndex()
  local textColor = cgUI.pill(ctx, dl, x, y, w, h, hovered, held, self.drawBorder and currentIndex > 1, self.drawBorder and "bottom" or "top")
  cgUI.drawTextCentered(ctx, dl, x, y, w, h, self.options[currentIndex] or "?", textColor)
end

function CycleButton:frame(ctx, dl)
  local x, y, hovered, press = cgUI.button(ctx, self)
  self:draw(ctx, dl, x, y, hovered, ImGui.IsItemActive(ctx))
  if press == "left" then
    mouseButtonIsNotPressedDown = false
    cgLater(function()
      self.onCycle((self.getCurrentIndex() % #self.options) + 1)
    end)
  end
end

function CycleButton:update()
  cgUI.place(self, CycleButton.frame)
end


local helpWindowOpen = false

-- ChordGun's own title bar. The windows have no OS frame (the context sets
-- ViewportsNoDecoration); each undocked window draws this bar itself, in the
-- theme's colours: the title ("TK" in the accent colour for ChordGun
-- itself), a line in the accent colour, a close button. Dragging the bar
-- moves the window (the windows are NoMove, so a drag elsewhere, e.g. over
-- a slot, never moves them). ImGui's resize grip and edges size the window.
function cgUI.titleBarFont() return "UIBold", math.max(12, fontSize(13)), ImGui.FontFlags_None end

-- a theme colour that only some themes have (Studio), else another key
function cgUI.themeColorOr(key, fallback, alpha)
  return cgUI.color(getThemeColor(key) or getThemeColor(fallback), alpha)
end

function cgUI.titleBarHeight(ctx)
  local face, size, flags = cgUI.titleBarFont()
  local _, th = cgUI.textSize(ctx, "TK", face, size, flags)
  return math.floor(th) + 2 * math.floor(th * 0.55 + 0.5)
end

-- the colours every ChordGun window pushes around its Begin (returns how many)
function cgUI.pushWindowColours(ctx, bg)
  ImGui.PushStyleColor(ctx, ImGui.Col_WindowBg, bg)
  ImGui.PushStyleColor(ctx, ImGui.Col_Border, cgUI.themeColor("frameOutline"))
  ImGui.PushStyleColor(ctx, ImGui.Col_ResizeGrip, cgUI.themeColor("generalText", 0.25))
  ImGui.PushStyleColor(ctx, ImGui.Col_ResizeGripHovered, cgUI.themeColor("headerBackground", 0.7))
  ImGui.PushStyleColor(ctx, ImGui.Col_ResizeGripActive, cgUI.themeColor("headerBackground"))
  return 5
end

-- Draw the bar at the top of the current window, right after Begin, and
-- leave the cursor below it. win keeps the drag (win.dragOff) and asks for
-- the new place (win.movePos, ImGui coordinates, used before the next
-- Begin). Returns true when the close button was clicked, and the height.
function cgUI.titleBar(ctx, win, title, brand, buttons)
  local dl = ImGui.GetWindowDrawList(ctx)
  local wx, wy = ImGui.GetWindowPos(ctx)
  local ww = (ImGui.GetWindowSize(ctx))
  local face, size, flags = cgUI.titleBarFont()
  local h = cgUI.titleBarHeight(ctx)
  local line = math.max(1, math.floor(h / 14))
  local focused = ImGui.IsWindowFocused(ctx)
  local alpha = focused and 1 or 0.6

  ImGui.DrawList_AddRectFilled(dl, wx, wy, wx + ww, wy + h, cgUI.themeColorOr("titleBarBg", "frameBackground"))
  ImGui.DrawList_AddRectFilled(dl, wx, wy + h - line, wx + ww, wy + h, cgUI.themeColorOr("titleBarLine", "headerBackground", focused and 1 or 0.5))

  local _, th = cgUI.textSize(ctx, "TK", face, size, flags)
  local x, ty = wx + math.floor(h * 0.45), wy + math.floor((h - line - th) / 2)
  -- as GTR2MIDI: "TK" in the logo colour, the name in letter-spaced capitals
  local spacing = math.max(1, math.floor(size * 0.12 + 0.5))
  if brand then
    cgUI.drawText(ctx, dl, x, ty, "TK", cgUI.themeColorOr("titleLogo", "headerBackground", alpha), face, size, flags)
    x = x + cgUI.textSize(ctx, "TK", face, size, flags) + math.floor(size * 0.45)
  end
  local textCol = cgUI.themeColor("textHighlight", alpha)
  for ch in title:upper():gmatch(".") do
    cgUI.drawText(ctx, dl, x, ty, ch, textCol, face, size, flags)
    x = x + cgUI.textSize(ctx, ch, face, size, flags) + spacing
  end

  -- close button (acts on release over it, like a window's own X)
  local bw = h + math.floor(h * 0.3)
  local bx = wx + ww - bw
  ImGui.SetCursorScreenPos(ctx, bx, wy)
  local closed = ImGui.InvisibleButton(ctx, "##cgTitleClose", math.max(1, bw), math.max(1, h - line))
  local hover = ImGui.IsItemHovered(ctx)
  if hover then
    ImGui.DrawList_AddRectFilled(dl, bx, wy, bx + bw, wy + h - line, cgUI.rgb(0.77, 0.17, 0.11))
  end
  local cx, cy = bx + bw / 2, wy + (h - line) / 2
  local s = math.max(3, math.floor(h * 0.17))
  local xCol = hover and cgUI.rgb(1, 1, 1) or cgUI.themeColor("textNormal", alpha)
  ImGui.DrawList_AddLine(dl, cx - s, cy - s, cx + s, cy + s, xCol, 1.5)
  ImGui.DrawList_AddLine(dl, cx - s, cy + s, cx + s, cy - s, xCol, 1.5)

  -- icon buttons left of the close button (as TK GTR2MIDI), right to left:
  -- { icon, on, tip, onClick, sep = a divider before it }
  local dragRight = bx
  if buttons and #buttons > 0 then
    local ib = math.max(10, math.floor((h - line) * 0.8))
    local by = wy + math.floor(((h - line) - ib) / 2)
    local gap = math.max(1, math.floor(ib / 12))
    local rx = bx - math.floor(h * 0.25)
    local divCol = cgUI.themeColorOr("pillBorder", "frameOutline", alpha)
    ImGui.DrawList_AddLine(dl, rx, wy + h * 0.28, rx, wy + h - line - h * 0.28, divCol, 1)
    rx = rx - math.floor(h * 0.25)
    for i, b in ipairs(buttons) do
      if b.sep then
        rx = rx - math.floor(h * 0.2)
        ImGui.DrawList_AddLine(dl, rx, wy + h * 0.28, rx, wy + h - line - h * 0.28, divCol, 1)
        rx = rx - math.floor(h * 0.2)
      end
      rx = rx - ib
      ImGui.SetCursorScreenPos(ctx, rx, by)
      local clicked = ImGui.InvisibleButton(ctx, "##cgTitleBtn" .. i, ib, ib)
      local hov = ImGui.IsItemHovered(ctx)
      if b.on or hov then
        ImGui.DrawList_AddRectFilled(dl, rx, by, rx + ib, by + ib, cgUI.themeColorOr("pill", "bottomButtonBg", alpha), math.max(2, math.floor(ib / 5)))
      end
      local isz = math.floor(ib * 0.62)
      cgUI.icon(dl, b.icon, rx + (ib - isz) / 2, by + (ib - isz) / 2, isz, cgUI.iconButtonColour(hov, b.on))
      if hov and tooltipsEnabled and b.tip then
        local mx, my = ImGui.GetMousePos(ctx)
        queueTooltip(b.tip, mx - wx, my - (wy + h))
      end
      if clicked and b.onClick then b.onClick() end
      rx = rx - gap
    end
    dragRight = rx
  end

  -- the rest of the bar moves the window (not while the lock is on)
  ImGui.SetCursorScreenPos(ctx, wx, wy)
  ImGui.InvisibleButton(ctx, "##cgTitleDrag", math.max(1, dragRight - wx), math.max(1, h))
  local mx, my = ImGui.GetMousePos(ctx)
  if ImGui.IsItemActivated(ctx) and not win.locked then win.dragOff = { mx - wx, my - wy } end
  if win.dragOff then
    if ImGui.IsItemActive(ctx) then
      local nx, ny = mx - win.dragOff[1], my - win.dragOff[2]
      if nx ~= wx or ny ~= wy then win.movePos = { x = nx, y = ny } end
    else
      win.dragOff = nil
    end
  end

  ImGui.SetCursorScreenPos(ctx, wx, wy + h)
  return closed, h
end

-- Before Begin: while a title-bar drag is on, the window goes where the
-- mouse is now. The bar itself only sees the mouse after Begin, so its
-- place came one frame late (the window trailed the mouse when moved).
function cgUI.dragNow(ctx, win)
  if win.dragOff and ImGui.IsMouseDown(ctx, ImGui.MouseButton_Left) then
    local mx, my = ImGui.GetMousePos(ctx)
    win.movePos = { x = mx - win.dragOff[1], y = my - win.dragOff[2] }
  end
end

-- Where a side window (Help, Circle of Fifths) was left: saved native
-- position under section/imguiX, imguiY, kept on a screen (a monitor may be
-- gone since). nil = never saved: the caller centres the window.
function cgUI.savedPlace(section, w, h)
	local x = tonumber(reaper.GetExtState(section, "imguiX"))
	local y = tonumber(reaper.GetExtState(section, "imguiY"))
	if not (x and y) then return nil end
	if not CG_MACOS then
		local l, t, r, b = reaper.my_getViewport(0, 0, 0, 0, x, y, x + w, y + h, true)
		x = math.max(l, math.min(x, r - w))
		y = math.max(t, math.min(y, b - h))
	end
	return { x = x, y = y }
end

function cgUI.savePlace(section, x, y)
	if not x then return end
	reaper.SetExtState(section, "imguiX", tostring(math.floor(x)), true)
	reaper.SetExtState(section, "imguiY", tostring(math.floor(y)), true)
end

-- Before Begin of a side window: its first place (saved, else centred on
-- REAPER's window) and a size asked for (w x content height).
function cgUI.placeSideWindow(ctx, win)
	if win.wantPos then
		local x, y = ImGui.PointConvertNative(ctx, win.wantPos.x, win.wantPos.y)
		ImGui.SetNextWindowPos(ctx, x, y)
		win.wantPos = nil
	elseif win.centre then
		local cx, cy = ImGui.Viewport_GetCenter(ImGui.GetMainViewport(ctx))
		ImGui.SetNextWindowPos(ctx, cx, cy, ImGui.Cond_Always, 0.5, 0.5)
		win.centre = false
	end
	cgUI.dragNow(ctx, win)
	if win.movePos then -- dragged by its title bar
		ImGui.SetNextWindowPos(ctx, win.movePos.x, win.movePos.y)
		win.movePos = nil
	end
	if win.wantW then
		ImGui.SetNextWindowSize(ctx, win.wantW, win.wantH + (win.titleH or cgUI.titleBarHeight(ctx)))
		win.wantW, win.wantH = nil, nil
	end
end

-- Help: a third ImGui window of ChordGun's own context (Classic starts the
-- separate gfx script TK_ChordGun_Help.lua). The text is read from that
-- script, so there is one copy of it. Same tabs, colours, sizes and
-- scrollbar as Classic; the scrollbar can be dragged, the wheel moves three
-- lines, Up/Down/Page Up/Page Down/Home/End scroll, Esc or the X closes it.
-- Clicking Help while it is open brings it to the front. Its place is
-- remembered under TK_ChordGun_Help/imguiX, imguiY.
cgHelp = { tab = 1, scroll = 0, focused = false }

function cgHelp.loadText()
	if cgHelp.tabs then return end
	local dir = (debug.getinfo(1, "S").source:match("@?(.*)") or ""):match("(.+)[/\\]") or "."
	local tabs, content
	local fh = io.open(dir .. "/TK_ChordGun_Help.lua", "rb")
	if fh then
		local src = fh:read("a")
		fh:close()
		-- the tab names and the text: plain tables, run without access to anything
		local a = src:find("local tabs = {", 1, true)
		local b = src:find("\nlocal helpLines", a or 1, true)
		if a and b then
			local fn = load(src:sub(a, b) .. "\nreturn tabs, helpContent", "TK_ChordGun_Help text", "t", {})
			if fn then
				local ok, t, c = pcall(fn)
				if ok and type(t) == "table" and type(c) == "table" then tabs, content = t, c end
			end
		end
	end
	cgHelp.tabs = tabs or { "Help" }
	cgHelp.content = content or { { "The help text could not be read from TK_ChordGun_Help.lua." } }
end

function showHelpWindow()
	cgHelp.loadText()
	if helpWindowOpen then
		cgHelp.focus = true
		return
	end
	helpWindowOpen = true
	-- first size from ChordGun's size, as Classic: 800 x 650 at scale 1
	local uiScale = (gfx.w / getDynamicBaseWidth() + gfx.h / baseHeight) / 2
	local w, h = math.floor(800 * uiScale), math.floor(650 * uiScale)
	cgHelp.wantW, cgHelp.wantH, cgHelp.focus = w, h, true
	-- Classic's text size until the window is resized: 18 on 24
	cgHelp.lastW, cgHelp.lastH, cgHelp.fontSize, cgHelp.lineHeight = w, h, 18, 24
	cgHelp.wantPos = cgUI.savedPlace("TK_ChordGun_Help", w, h)
	cgHelp.centre = cgHelp.wantPos == nil
	cgHelp.drag = nil
end

function cgHelp.close()
	if not helpWindowOpen then return end
	helpWindowOpen = false
	cgHelp.focused, cgHelp.drag = false, nil
	cgUI.savePlace("TK_ChordGun_Help", cgHelp.posX, cgHelp.posY)
end

function cgHelp.frame()
	if not helpWindowOpen then return end
	local ctx = cgWin.ctx
	if cgWin.closed or not ctx then return end

	cgUI.placeSideWindow(ctx, cgHelp)
	if cgHelp.focus then
		ImGui.SetNextWindowFocus(ctx)
		cgHelp.focus = nil
	end
	local titleH = cgHelp.titleH or cgUI.titleBarHeight(ctx)
	ImGui.SetNextWindowSizeConstraints(ctx, 200, 120 + titleH, 1e5, 1e5)
	local colours = cgUI.pushWindowColours(ctx, cgUI.rgb(0.15, 0.15, 0.15))
	ImGui.PushStyleVar(ctx, ImGui.StyleVar_WindowPadding, 0, 0)
	local flags = ImGui.WindowFlags_NoScrollbar | ImGui.WindowFlags_NoScrollWithMouse
		| ImGui.WindowFlags_NoCollapse | ImGui.WindowFlags_NoDocking
		| ImGui.WindowFlags_NoTitleBar | ImGui.WindowFlags_NoMove
	local visible, open = ImGui.Begin(ctx, "ChordGun Help###TK_ChordGun_Help", true, flags)
	ImGui.PopStyleVar(ctx)
	ImGui.PopStyleColor(ctx, colours)
	if not visible then
		if open == false then cgHelp.close() end
		return
	end

	local dl = ImGui.GetWindowDrawList(ctx)
	local closeClicked = cgUI.titleBar(ctx, cgHelp, "Help")
	local ox, oy = ImGui.GetCursorScreenPos(ctx)
	local wx, wy = ImGui.GetWindowPos(ctx)
	local ww, wh = ImGui.GetWindowSize(ctx)
	cgHelp.titleH = oy - wy
	cgHelp.posX, cgHelp.posY = ImGui.PointConvertNative(ctx, wx, wy, true)
	cgHelp.focused = ImGui.IsWindowFocused(ctx)
	local W, H = math.floor(ww), math.floor(wh - (oy - wy))
	if W ~= cgHelp.lastW or H ~= cgHelp.lastH then
		-- Classic: the text follows the height once the window is resized
		cgHelp.lastW, cgHelp.lastH = W, H
		cgHelp.fontSize = math.max(14, math.floor(H / 32))
		cgHelp.lineHeight = math.floor(cgHelp.fontSize * 1.3)
	end
	local fontSize, lineHeight = cgHelp.fontSize, cgHelp.lineHeight
	local tabs = cgHelp.tabs
	local lines = cgHelp.content[cgHelp.tab] or {}
	local tabHeight = 30
	local maxScroll = math.max(0, #lines * lineHeight - (H - tabHeight) + 40)
	local function R(x, y, w, h, c, filled) cgUI.gfxRect(dl, ox, oy, x, y, w, h, c, filled) end
	local function clampScroll() cgHelp.scroll = math.max(0, math.min(cgHelp.scroll, maxScroll)) end

	-- wheel and keys (before drawing, as Classic handles input first)
	if ImGui.IsWindowHovered(ctx) then
		local wheel = ImGui.GetMouseWheel(ctx)
		if wheel and wheel ~= 0 then cgHelp.scroll = cgHelp.scroll - wheel * 3 * lineHeight end
	end
	local page = math.max(lineHeight, H - tabHeight - lineHeight)
	if cgHelp.focused then
		if ImGui.IsKeyPressed(ctx, ImGui.Key_DownArrow) then cgHelp.scroll = cgHelp.scroll + lineHeight end
		if ImGui.IsKeyPressed(ctx, ImGui.Key_UpArrow) then cgHelp.scroll = cgHelp.scroll - lineHeight end
		if ImGui.IsKeyPressed(ctx, ImGui.Key_PageDown) then cgHelp.scroll = cgHelp.scroll + page end
		if ImGui.IsKeyPressed(ctx, ImGui.Key_PageUp) then cgHelp.scroll = cgHelp.scroll - page end
		if ImGui.IsKeyPressed(ctx, ImGui.Key_Home) then cgHelp.scroll = 0 end
		if ImGui.IsKeyPressed(ctx, ImGui.Key_End) then cgHelp.scroll = maxScroll end
	end
	clampScroll()

	-- the scrollbar's place (Classic's sizes)
	local sb
	if maxScroll > 0 then
		sb = {}
		sb.w = math.max(10, math.floor(W * 0.02))
		local pad = math.floor(H * 0.025)
		sb.x = W - sb.w - pad
		sb.y = tabHeight + pad
		sb.h = H - tabHeight - pad * 2
		sb.thumbH = math.max(40, sb.h * ((H - tabHeight) / (#lines * lineHeight)))
	end

	-- one invisible button over everything: tabs and scrollbar on press, and
	-- a drag inside does not move the window
	ImGui.SetCursorScreenPos(ctx, ox, oy)
	ImGui.InvisibleButton(ctx, "##help", math.max(1, W), math.max(1, H))
	local mx, my = ImGui.GetMousePos(ctx)
	mx, my = mx - ox, my - oy
	if ImGui.IsItemActivated(ctx) then
		if my <= tabHeight then
			local clicked = math.floor(mx / (W / #tabs)) + 1
			if clicked >= 1 and clicked <= #tabs and clicked ~= cgHelp.tab then
				cgHelp.tab, cgHelp.scroll = clicked, 0
				lines = cgHelp.content[clicked] or {}
				maxScroll = math.max(0, #lines * lineHeight - (H - tabHeight) + 40)
				sb = nil -- drawn from the next frame on
			end
		elseif sb and mx >= sb.x and mx <= sb.x + sb.w and my >= sb.y and my <= sb.y + sb.h then
			local thumbY = sb.y + (cgHelp.scroll / maxScroll) * (sb.h - sb.thumbH)
			if my >= thumbY and my <= thumbY + sb.thumbH then
				cgHelp.drag = { y = my, scroll = cgHelp.scroll }
			else
				-- a click beside the thumb: a page that way
				cgHelp.scroll = cgHelp.scroll + (my < thumbY and -page or page)
				clampScroll()
			end
		end
	end
	if cgHelp.drag then
		if ImGui.IsItemActive(ctx) and sb and sb.h > sb.thumbH then
			cgHelp.scroll = cgHelp.drag.scroll + (my - cgHelp.drag.y) * maxScroll / (sb.h - sb.thumbH)
			clampScroll()
		else
			cgHelp.drag = nil
		end
	end

	-- text (below the tabs; the tabs are drawn over it, as Classic)
	R(0, 0, W, H, cgUI.rgb(0.15, 0.15, 0.15), true)
	local textCol = cgUI.rgb(0.9, 0.9, 0.9)
	local padding = math.floor(W * 0.025)
	local yPos = tabHeight + padding - cgHelp.scroll
	for _, line in ipairs(lines) do
		if yPos > tabHeight - lineHeight and yPos < H then
			cgUI.drawText(ctx, dl, ox + padding, oy + yPos, line, textCol, "Arial", fontSize, ImGui.FontFlags_None)
		end
		yPos = yPos + lineHeight
	end

	-- tabs
	local tabWidth = W / #tabs
	local tabFontSize = math.max(14, math.floor(W / 50))
	for i, name in ipairs(tabs) do
		local x = (i - 1) * tabWidth
		local active = i == cgHelp.tab
		R(x, 0, tabWidth, tabHeight, active and cgUI.rgb(0.25, 0.25, 0.25) or cgUI.rgb(0.18, 0.18, 0.18), true)
		R(x, 0, tabWidth, tabHeight, cgUI.rgb(0.4, 0.4, 0.4), false)
		local tw, th = cgUI.textSize(ctx, name, "Arial", tabFontSize, ImGui.FontFlags_Bold)
		cgUI.drawText(ctx, dl, ox + x + (tabWidth - tw) / 2, oy + (tabHeight - th) / 2, name,
			active and cgUI.rgb(1.0, 0.84, 0.0) or cgUI.rgb(0.7, 0.7, 0.7), "Arial", tabFontSize, ImGui.FontFlags_Bold)
	end
	R(0, tabHeight, W, 1, cgUI.rgb(0.5, 0.5, 0.5), true)

	-- scrollbar
	if sb then
		local thumbY = sb.y + (cgHelp.scroll / maxScroll) * (sb.h - sb.thumbH)
		R(sb.x, sb.y, sb.w, sb.h, cgUI.rgb(0.25, 0.25, 0.25), true)
		R(sb.x, thumbY, sb.w, sb.thumbH, cgHelp.drag and cgUI.rgb(0.6, 0.6, 0.6) or cgUI.rgb(0.5, 0.5, 0.5), true)
	end

	local esc = cgHelp.focused and ImGui.IsKeyPressed(ctx, ImGui.Key_Escape, false)
	ImGui.End(ctx)
	if open == false or esc or closeClicked then cgHelp.close() end
end


local fifthWheelWindowOpen = false

-- Circle of Fifths / Modes: a second ImGui window of ChordGun's own context.
-- Classic writes a temporary gfx script and talks to it through ExtState;
-- here the window is drawn by ChordGun itself every frame (main calls
-- cgFifths.frame after the main window), reads the scale directly and sets
-- the tonic directly. Same five views, same buttons, same clicks (on press),
-- Esc or the X closes it, it stays square. Colours follow ChordGun's theme
-- (all themes, not only dark/light). Its place is remembered under
-- TK_ChordGun_FifthWheel/imguiX, imguiY (Classic keeps windowX, windowY).
cgFifths = { size = 400, focused = false }

local CG_FIFTHS_NOTES = { "C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B" }
local CG_FIFTHS_FLATS = { "C", "Db", "D", "Eb", "E", "F", "Gb", "G", "Ab", "A", "Bb", "B" }
local CG_FIFTHS_ORDER = { { 1, 8, 3, 10, 5, 12, 7, 2, 9, 4, 11, 6 }, { 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12 } }

function showFifthWheel()
	if fifthWheelWindowOpen then return end
	fifthWheelWindowOpen = true
	-- first size from ChordGun's size, as Classic: 400 x 400 at scale 1
	local uiScale = (gfx.w / baseWidth + gfx.h / baseHeight) / 2
	local size = math.floor(400 * uiScale + 0.5)
	cgFifths.size, cgFifths.lastW, cgFifths.lastH = size, size, size
	cgFifths.wantW, cgFifths.wantH = size, size
	cgFifths.useFlats, cgFifths.viewMode = cgFifths.useFlats or false, cgFifths.viewMode or 1
	cgFifths.wantPos = cgUI.savedPlace("TK_ChordGun_FifthWheel", size, size)
	cgFifths.centre = cgFifths.wantPos == nil
end

function cgFifths.close()
	if not fifthWheelWindowOpen then return end
	fifthWheelWindowOpen = false
	cgFifths.focused = false
	cgUI.savePlace("TK_ChordGun_FifthWheel", cgFifths.posX, cgFifths.posY)
end

-- Classic's tonic change from the wheel (it ran in checkFifthWheelUpdates)
function cgFifths.setTonic(noteIndex)
	setScaleTonicNote(noteIndex)
	setSelectedScaleNote(1)
	setChordText("")
	resetSelectedChordTypes()
	resetChordInversionStates()
	updateScaleData()
	updateScaleDegreeHeaders()
end

-- The window, one frame. Drawing mirrors Classic's gfx script call by call:
-- R = gfx.rect, L = gfx.line, C = gfx.circle, T = gfx.drawstr at x, y.
function cgFifths.frame()
	if not fifthWheelWindowOpen then return end
	local ctx = cgWin.ctx
	if cgWin.closed or not ctx then return end

	local bgHex = getThemeColor("wheelBg")
	cgUI.placeSideWindow(ctx, cgFifths)
	local titleH = cgFifths.titleH or cgUI.titleBarHeight(ctx)
	ImGui.SetNextWindowSizeConstraints(ctx, 150, 150 + titleH, 1e5, 1e5)
	local colours = cgUI.pushWindowColours(ctx, cgUI.color(bgHex))
	ImGui.PushStyleVar(ctx, ImGui.StyleVar_WindowPadding, 0, 0)
	local flags = ImGui.WindowFlags_NoScrollbar | ImGui.WindowFlags_NoScrollWithMouse
		| ImGui.WindowFlags_NoCollapse | ImGui.WindowFlags_NoDocking
		| ImGui.WindowFlags_NoTitleBar | ImGui.WindowFlags_NoMove
	local visible, open = ImGui.Begin(ctx, "Circle of Fifths / Modes###TK_ChordGun_Fifths", true, flags)
	ImGui.PopStyleVar(ctx)
	ImGui.PopStyleColor(ctx, colours)
	if not visible then
		if open == false then cgFifths.close() end
		return
	end

	local dl = ImGui.GetWindowDrawList(ctx)
	local closeClicked = cgUI.titleBar(ctx, cgFifths, "Circle of Fifths / Modes")
	local ox, oy = ImGui.GetCursorScreenPos(ctx)
	local wx, wy = ImGui.GetWindowPos(ctx)
	local ww, wh = ImGui.GetWindowSize(ctx)
	cgFifths.titleH = oy - wy
	cgFifths.posX, cgFifths.posY = ImGui.PointConvertNative(ctx, wx, wy, true)
	cgFifths.focused = ImGui.IsWindowFocused(ctx)
	local windowW, windowH = math.floor(ww), math.floor(wh - (oy - wy))

	-- square: follow the side that changed (Classic re-inits the gfx window)
	if windowW ~= cgFifths.lastW or windowH ~= cgFifths.lastH then
		local w, h = windowW, windowH
		if w ~= cgFifths.lastW then h = w else w = h end
		if w ~= windowW or h ~= windowH then cgFifths.wantW, cgFifths.wantH = w, w end
		cgFifths.lastW, cgFifths.lastH = w, h
	end

	local uiScale = windowW / 400
	local function s(v) return math.floor(v * uiScale + 0.5) end
	local centerX, centerY = windowW / 2, windowH / 2
	local radius, noteRadius = s(140), s(28)
	local B, N = ImGui.FontFlags_Bold, ImGui.FontFlags_None
	local function col(key) return cgUI.themeColor(key) end
	local function R(x, y, w, h, c, filled) cgUI.gfxRect(dl, ox, oy, x, y, w, h, c, filled) end
	local function L(x1, y1, x2, y2, c) ImGui.DrawList_AddLine(dl, ox + x1 + 0.5, oy + y1 + 0.5, ox + x2 + 0.5, oy + y2 + 0.5, c) end
	local function C(x, y, r, c, filled)
		if filled then ImGui.DrawList_AddCircleFilled(dl, ox + x + 0.5, oy + y + 0.5, r + 0.5, c)
		else ImGui.DrawList_AddCircle(dl, ox + x + 0.5, oy + y + 0.5, r, c) end
	end
	local function M(text, size, flags) return cgUI.textSize(ctx, text, "Arial", size, flags) end
	local function T(x, y, text, c, size, flags, face) cgUI.drawText(ctx, dl, ox + x, oy + y, text, c, face or "Arial", size, flags) end
	local function luminance(hex)
		local r, g, b = (tonumber(hex, 16) or 0) >> 16 & 0xFF, (tonumber(hex, 16) or 0) >> 8 & 0xFF, (tonumber(hex, 16) or 0) & 0xFF
		return (0.299 * r + 0.587 * g + 0.114 * b) / 255
	end
	-- Classic's "light mode" = a light wheel background in the current theme
	local isLight = luminance(bgHex) > 0.5
	local black, white = cgUI.rgb(0, 0, 0), cgUI.rgb(1, 1, 1)
	local hits = {} -- clickable places of this frame, first match wins (Classic's order)

	R(0, 0, windowW, windowH, col("wheelBg"), true)

	-- the two header buttons
	local useFlats, viewMode = cgFifths.useFlats, cgFifths.viewMode
	local toggleText = useFlats and "b" or "#"
	local toggleW = M(toggleText, s(16), B)
	local bx, by, bw, bh = s(10), s(10), s(24), s(24)
	R(bx, by, bw, bh, col("headerButtonBg"), true)
	R(bx, by, bw, bh, col("headerButtonBorder"), false)
	T(bx + (bw - toggleW) / 2, by + (bh - s(16)) / 2, toggleText, col("headerButtonText"), s(16), B)
	local viewText = ({ "Fifths", "Chromatic", "Linear", "Score", "Guitar" })[viewMode]
	local orderW = M(viewText, s(16), B)
	local orderButtonW = orderW + s(20)
	local orderX = windowW - orderButtonW - s(10)
	R(orderX, by, orderButtonW, bh, col("headerButtonBg"), true)
	R(orderX, by, orderButtonW, bh, col("headerButtonBorder"), false)
	T(orderX + (orderButtonW - orderW) / 2, by + (bh - s(16)) / 2, viewText, col("headerButtonText"), s(16), B)

	local currentTonic = getScaleTonicNote()
	local currentScale = scales[getScaleType()]
	local isCustomScale = currentScale and currentScale.isCustom == true
	local scalePat = {}
	for i = 1, 12 do scalePat[i] = scalePattern and scalePattern[i] or false end
	local displayNotes = useFlats and CG_FIFTHS_FLATS or CG_FIFTHS_NOTES

	if viewMode == 3 then
		-- Linear
		local keyWidth = windowW / 14
		local keyHeight = s(120)
		local startY = centerY - keyHeight / 2
		local startX = (windowW - keyWidth * 12) / 2
		local intervals = { "R", "b2", "2", "b3", "3", "4", "b5", "5", "b6", "6", "b7", "7" }
		for i = 0, 11 do
			local noteIndex = ((currentTonic - 1 + i) % 12) + 1
			local x = startX + i * keyWidth
			local inScale = scalePat[noteIndex]
			local fill = inScale and (i == 0 and "linearViewRoot" or "linearViewScale") or "linearViewOutOfScale"
			R(x, startY, keyWidth - s(2), keyHeight, col(fill), true)
			local name = displayNotes[noteIndex]
			local nw, nh = M(name, s(16), B)
			T(x + (keyWidth - s(2) - nw) / 2, startY + keyHeight - nh - s(10), name,
				col(inScale and "linearViewTextInScale" or "linearViewTextOutOfScale"), s(16), B)
			if inScale then
				local iw = M(intervals[i + 1], s(12), N)
				T(x + (keyWidth - s(2) - iw) / 2, startY + keyHeight + s(5), intervals[i + 1], col("linearViewIntervalText"), s(12), N)
			end
			hits[#hits + 1] = { x1 = x, y1 = startY, x2 = x + keyWidth - s(2), y2 = startY + keyHeight, note = noteIndex }
		end
		local legendY = startY - s(40)
		local tw = M("Linear Interval View", s(13), N)
		T(centerX - tw / 2, legendY, "Linear Interval View", col("linearViewLegendTitle"), s(13), N)
		local sub = "Shows scale structure relative to Root"
		tw = M(sub, s(13), N)
		T(centerX - tw / 2, legendY + s(18), sub, col("linearViewLegendSub"), s(13), N)

	elseif viewMode == 4 then
		-- Score
		local staffWidth = windowW - s(40)
		local staffX, staffY = s(20), centerY
		local lineSpacing = s(10)
		for i = -2, 2 do L(staffX, staffY + i * lineSpacing, staffX + staffWidth, staffY + i * lineSpacing, col("wheelBorderInactive")) end
		T(staffX + s(10), staffY - s(25), "G", col("textNormal"), s(40), B, "Times New Roman")
		local activeNotes = {}
		for i = 0, 11 do
			local noteIndex = ((currentTonic - 1 + i) % 12) + 1
			if scalePat[noteIndex] then
				activeNotes[#activeNotes + 1] = { index = noteIndex, octave = noteIndex < currentTonic and 1 or 0 }
			end
		end
		local mapSharp = { 0, 0, 1, 1, 2, 3, 3, 4, 4, 5, 5, 6 }
		local mapFlat = { 0, 1, 1, 2, 2, 3, 4, 4, 5, 5, 6, 6 }
		local white = { true, false, true, false, true, true, false, true, false, true, false, true }
		local noteSpacing = (staffWidth - s(60)) / math.max(1, #activeNotes)
		local startNoteX = staffX + s(50)
		for i, nd in ipairs(activeNotes) do
			local idx = nd.index
			local stepIndex = (useFlats and mapFlat or mapSharp)[idx]
			local accidental = white[idx] and "" or (useFlats and "b" or "#")
			local totalStep = stepIndex + nd.octave * 7
			local noteY = staffY + 2 * lineSpacing - (totalStep - 2) * (lineSpacing / 2)
			local noteX = startNoteX + (i - 1) * noteSpacing
			if totalStep == 0 or totalStep == 12 then
				L(noteX - s(8), noteY, noteX + s(8), noteY, col("wheelBorderInactive"))
			end
			local r = s(5)
			C(noteX, noteY, r, col(i == 1 and "wheelTonic" or "wheelInScale"), true)
			if totalStep < 6 then L(noteX + r, noteY, noteX + r, noteY - s(25), col("textNormal"))
			else L(noteX - r, noteY, noteX - r, noteY + s(25), col("textNormal")) end
			if accidental ~= "" then
				local _, ah = M(accidental, s(18), B)
				T(noteX - s(15), noteY - ah / 2, accidental, col("textNormal"), s(18), B)
			end
			local name = (useFlats and CG_FIFTHS_FLATS or CG_FIFTHS_NOTES)[idx]
			local nw = M(name, s(12), N)
			T(noteX - nw / 2, staffY + 3 * lineSpacing + s(10), name, col("textNormal"), s(12), N)
		end
		local tw = M("Score View", s(13), N)
		T(centerX - tw / 2, staffY - s(60), "Score View", col("wheelLegendTitle"), s(13), N)

	elseif viewMode == 5 then
		-- Guitar
		local fbX, fbY = s(40), s(80)
		local fbW, fbH = windowW - s(60), s(160)
		local numStrings, numFrets = 6, 12
		local stringSpacing = fbH / (numStrings - 1)
		local fretSpacing = fbW / (numFrets + 1)
		for _, fret in ipairs({ 3, 5, 7, 9, 12 }) do
			local x = fbX + fret * fretSpacing - fretSpacing / 2
			local y = fbY + fbH / 2
			if fret == 12 then
				C(x, y - s(15), s(4), col("wheelBorderInactive"), true)
				C(x, y + s(15), s(4), col("wheelBorderInactive"), true)
			else
				C(x, y, s(4), col("wheelBorderInactive"), true)
			end
		end
		for i = 0, numFrets do
			local x = fbX + i * fretSpacing
			if i == 0 then R(x - s(2), fbY, s(4), fbH, col("textNormal"), true)
			else L(x, fbY, x, fbY + fbH, col("textNormal")) end
			if i > 0 then
				local nw = M(tostring(i), s(10), N)
				T(x - fretSpacing / 2 - nw / 2, fbY + fbH + s(5), tostring(i), col("textNormal"), s(10), N)
			end
		end
		local tuning = { 64, 59, 55, 50, 45, 40 }
		for i = 1, numStrings do
			local y = fbY + (i - 1) * stringSpacing
			L(fbX, y, fbX + numFrets * fretSpacing, y, col("textNormal"))
			local stringName = displayNotes[(tuning[i] % 12) + 1]
			local _, sh = M(stringName, s(12), N)
			T(fbX - s(25), y - sh / 2, stringName, col("textNormal"), s(12), N)
			for fret = 0, numFrets do
				local noteIndex = ((tuning[i] + fret) % 12) + 1
				if scalePat[noteIndex] then
					local cx = fbX + fret * fretSpacing
					if fret > 0 then cx = cx - fretSpacing / 2 end
					local r = s(9)
					C(cx, y, r, col(noteIndex == currentTonic and "wheelTonic" or "wheelInScale"), true)
					C(cx, y, r, col("textNormal"), false)
					local name = displayNotes[noteIndex]
					local nw, nh = M(name, s(10), B)
					T(cx - nw / 2, y - nh / 2, name, black, s(10), B)
				end
			end
		end
		local title = "Guitar Fretboard (Standard Tuning)"
		local tw = M(title, s(13), N)
		T(centerX - tw / 2, fbY - s(40), title, col("wheelLegendTitle"), s(13), N)

	else
		-- Fifths (1) and Chromatic (2)
		local noteOrder = CG_FIFTHS_ORDER[viewMode]
		local symmetry = {}
		if viewMode == 2 then
			local active = {}
			for i = 1, 12 do if scalePat[i] then active[#active + 1] = i end end
			if #active > 0 then
				for shift = 1, 11 do
					local matches = 0
					for _, n in ipairs(active) do
						if scalePat[((n - 1 + shift) % 12) + 1] then matches = matches + 1 end
					end
					if matches == #active then symmetry[((currentTonic - 1 + shift) % 12) + 1] = true end
				end
			end
		end
		local function distanceColour(noteIndex)
			local pos1, pos2
			for i = 1, 12 do
				if CG_FIFTHS_ORDER[1][i] == noteIndex then pos1 = i end
				if CG_FIFTHS_ORDER[1][i] == currentTonic then pos2 = i end
			end
			local diff = pos1 - pos2
			local dist = math.min(math.abs(diff), 12 - math.abs(diff))
			if dist == 0 then return { 1.0, 0.84, 0.0 }
			elseif dist == 1 then return ((diff == 1) or (diff == -11)) and { 0.4, 0.85, 0.4 } or { 0.9, 0.4, 0.8 }
			elseif dist == 2 then return { 0.5, 0.9, 0.9 }
			elseif dist == 3 then return { 1.0, 0.6, 0.2 }
			elseif dist == 4 then return { 0.85, 0.5, 0.35 }
			else return { 0.5, 0.3, 0.3 } end
		end
		local function point(i, r)
			local angle = (i - 1) * (math.pi * 2 / 12) - (math.pi / 2)
			return centerX + math.cos(angle) * r, centerY + math.sin(angle) * r
		end

		if viewMode == 2 then
			C(centerX, centerY, radius, col("wheelPolygon"), false)
		else
			local activeIdx = {}
			for i = 1, 12 do if scalePat[noteOrder[i]] then activeIdx[#activeIdx + 1] = i end end
			if #activeIdx > 1 then
				for i = 1, #activeIdx do
					local x1, y1 = point(activeIdx[i], radius)
					local x2, y2 = point(activeIdx[(i % #activeIdx) + 1], radius)
					L(x1, y1, x2, y2, col("wheelPolygonActive"))
				end
			end
		end

		local minorHex = getThemeColor("wheelRelativeMinor")
		for i = 1, 12 do
			local noteIndex = noteOrder[i]
			local x, y = point(i, radius)
			local isTonic = noteIndex == currentTonic
			local inScale = scalePat[noteIndex]
			local nr, drawName = noteRadius, true
			if viewMode == 2 and not inScale then nr, drawName = s(5), false end

			local fill
			if isTonic then fill = col("wheelTonic")
			elseif isCustomScale or viewMode == 2 then
				fill = col(inScale and "wheelInScale" or "wheelOutOfScale")
			elseif inScale then
				local c = distanceColour(noteIndex)
				fill = cgUI.rgb(c[1] * 1.2, c[2] * 1.2, c[3] * 1.2)
			else fill = col("wheelOutOfScaleFifths") end
			C(x, y, nr, fill, true)

			if isTonic or inScale then
				C(x, y, nr, col("wheelBorderActive"), false)
				C(x, y, nr - 1, col("wheelBorderActive"), false)
				if not (isCustomScale or viewMode == 2) then C(x, y, nr - 2, col("wheelBorderActive"), false) end
			else
				C(x, y, nr, col("wheelBorderInactive"), false)
			end
			if symmetry[noteIndex] and not isTonic then
				for r = 4, 7 do C(x, y, nr + s(r), col("wheelHalo"), false) end
			end

			if drawName then
				local textCol = (not isLight and not inScale) and white or col("wheelText")
				local name = displayNotes[noteIndex]
				local tw, th = M(name, s(16), B)
				T(x - tw / 2, y - th / 2 - (viewMode == 1 and s(6) or 0), name, textCol, s(16), B)
				if viewMode == 1 then
					local minorName = displayNotes[((noteIndex + 8) % 12) + 1] .. "m"
					local mw, mh = M(minorName, s(13), N)
					local hex = (not isLight and not inScale) and "808080" or minorHex
					T(x - mw / 2, y - mh / 2 + s(8), minorName, luminance(hex) > 0.5 and white or black, s(13), N)
				end
			end
			hits[#hits + 1] = { cx = x, cy = y, r = noteRadius, note = noteIndex }
		end

		local legendY = centerY - s(20)
		if viewMode == 2 then
			for k, line in ipairs({ { "Chromatic Order", "wheelLegendTitle" }, { "Visualizes symmetry", "wheelLegendSub" },
					{ "Halo: Equivalent Tonic", "wheelLegendHalo" } }) do
				local tw = M(line[1], s(13), N)
				T(centerX - tw / 2, legendY + (k - 1) * s(18), line[1], col(line[2]), s(13), N)
			end
		else
			local tw = M("Color Legend:", s(13), N)
			T(centerX - tw / 2, legendY - s(60), "Color Legend:", col("wheelLegendTitle"), s(13), N)
			local startY, lineHeight = legendY - s(40), s(18)
			local items = isCustomScale and {
				{ { 1.0, 0.84, 0.0 }, "Tonic (root note)" }, { { 0.5, 0.75, 0.9 }, "In scale" }, { { 0.2, 0.2, 0.2 }, "Out of scale" }
			} or {
				{ { 1.0, 0.84, 0.0 }, "Tonic" }, { { 0.4, 0.85, 0.4 }, "+1 Fifth up" }, { { 0.9, 0.4, 0.8 }, "-1 Fifth down" },
				{ { 0.5, 0.9, 0.9 }, "+2 Fifths up" }, { { 1.0, 0.6, 0.2 }, "+3 Fifths up" }, { { 0.85, 0.5, 0.35 }, "+4 Fifths up" },
				{ { 0.5, 0.3, 0.3 }, "+5/6 Fifths (Tritone)" }
			}
			for _, item in ipairs(items) do
				local boxSize, boxX = s(12), centerX - s(50)
				R(boxX, startY, boxSize, boxSize, cgUI.rgb(item[1][1], item[1][2], item[1][3]), true)
				T(boxX + boxSize + s(6), startY, item[2], col("wheelLegendText"), s(13), N)
				startY = startY + lineHeight
			end
		end
	end

	local footer = "Click a note to change tonic - ESC to close"
	local fw = M(footer, s(18), N)
	T((windowW - fw) / 2, windowH - s(20), footer, col("wheelFooterText"), s(18), N)
	hits[#hits + 1] = { x1 = bx, y1 = by, x2 = bx + bw, y2 = by + bh, flats = true }
	hits[#hits + 1] = { x1 = orderX, y1 = by, x2 = orderX + orderButtonW, y2 = by + bh, view = true }

	-- one invisible button over the whole content: a press there is a click
	-- (on press, as Classic) and does not start moving the window
	ImGui.SetCursorScreenPos(ctx, ox, oy)
	ImGui.InvisibleButton(ctx, "##fifths", math.max(1, windowW), math.max(1, windowH))
	if ImGui.IsItemActivated(ctx) then
		local mx, my = ImGui.GetMousePos(ctx)
		mx, my = mx - ox, my - oy
		for _, h in ipairs(hits) do
			local hit
			if h.r then hit = math.sqrt((mx - h.cx) ^ 2 + (my - h.cy) ^ 2) < h.r
			else hit = mx >= h.x1 and mx <= h.x2 and my >= h.y1 and my <= h.y2 end
			if hit then
				if h.note then cgFifths.setTonic(h.note)
				elseif h.flats then cgFifths.useFlats = not cgFifths.useFlats
				else cgFifths.viewMode = (cgFifths.viewMode % 5) + 1 end
				break
			end
		end
	end
	local esc = cgFifths.focused and ImGui.IsKeyPressed(ctx, ImGui.Key_Escape, false)
	ImGui.End(ctx)
	if open == false or esc or closeClicked then cgFifths.close() end
end


PianoKeyboard = {}
PianoKeyboard.__index = PianoKeyboard

function PianoKeyboard:new(x, y, width, height, startNote, numOctaves)
	local self = {}
	setmetatable(self, PianoKeyboard)
	self.getX = type(x) == "function" and x or function() return x end
	self.getY = type(y) == "function" and y or function() return y end
	self.getWidth = type(width) == "function" and width or function() return width end
	self.getHeight = type(height) == "function" and height or function() return height end
	self.x = x
	self.y = y
	self.width = width
	self.height = height
	self.numOctaves = numOctaves or 2
	self.blackKeyPattern = {1, 1, 0, 1, 1, 1, 0}
	self:updateDimensions()
	return self
end

function PianoKeyboard:updateDimensions()
	if type(self.getWidth) == "function" then
		self.width = self.getWidth()
	end
	if type(self.getHeight) == "function" then
		self.height = self.getHeight()
	end
	if type(self.getX) == "function" then
		self.x = self.getX()
	end
	if type(self.getY) == "function" then
		self.y = self.getY()
	end
	self.numWhiteKeys = self.numOctaves * 7
	self.whiteKeyWidth = self.width / self.numWhiteKeys
	self.blackKeyWidth = self.whiteKeyWidth * 0.6
	self.blackKeyHeight = self.height * 0.6
end

local currentlyHeldSlot = nil
openSlotDropdown = nil -- not local: cgSetSlotRows closes it
openSlotVelocity = nil
slotVelocityDragActive = false
local slotDropdownData = nil

currentSlotVelocityOverride = nil

ProgressionSlots = {}
ProgressionSlots.__index = ProgressionSlots

function ProgressionSlots:new(x, y, width, height)
	local self = {}
	setmetatable(self, ProgressionSlots)
	self.x = x
	self.y = y
	self.width = width
	self.height = height
	return self
end

function handleSlotDropdownInput()
	dropdownBlocksInput = false
	if not openSlotDropdown or not chordProgression[openSlotDropdown] or not progressionSlotRects[openSlotDropdown] then
		return
	end
	
	local i = openSlotDropdown
	local slotWidth = slotDropdownData.slotWidth
	local slotHeight = slotDropdownData.slotHeight
	local dropdownHeight = s(36)
	local blockMargin = s(25)
	
	local x, y = progressionSlotRects[i].x, progressionSlotRects[i].y
	local dropY = y + slotHeight + s(2)
	
	local isHoveringDropdown = gfx.mouse_x >= x and gfx.mouse_x <= x + slotWidth and
	                           gfx.mouse_y >= dropY and gfx.mouse_y <= dropY + dropdownHeight
	
	local isNearDropdown = gfx.mouse_x >= x - blockMargin and gfx.mouse_x <= x + slotWidth + blockMargin and
	                       gfx.mouse_y >= dropY - blockMargin and gfx.mouse_y <= dropY + dropdownHeight + blockMargin
	
	if isNearDropdown then
		dropdownBlocksInput = true
	end
	
	if not isHoveringDropdown then
		return
	end
	
	local beats = chordProgression[i].beats or 1
	local repeats = chordProgression[i].repeats or 1
	local octave = chordProgression[i].octave or getOctave()
	local inversion = chordProgression[i].inversion
	if not inversion then
		inversion = getChordInversionState(chordProgression[i].scaleNoteIndex)
	end
	
	local arrowH = s(12)
	local arrowSpacing = s(6)
	local totalH = arrowH + arrowSpacing + arrowH
	local startY = dropY + (dropdownHeight - totalH) / 2
	local innerPadding = s(8)
	local innerWidth = slotWidth - (innerPadding * 2)
	local colSpacing = s(4)
	local totalSpacing = colSpacing * 3
	local colW = (innerWidth - totalSpacing) / 4
	
	local controls = {
		{value = beats, min = 0.5, max = 8, values = {0.5, 1, 2, 4, 8}, key = "beats"},
		{value = repeats, min = 1, max = 4, key = "repeats"},
		{value = octave, min = -1, max = 8, key = "octave"},
		{value = inversion, min = 0, max = 4, key = "inversion"}
	}
	
	for c, ctrl in ipairs(controls) do
		local colX = x + innerPadding + (c - 1) * (colW + colSpacing)
		
		local upY = startY
		local downY = startY + arrowH + arrowSpacing
		
		local mouseInCol = gfx.mouse_x >= colX and gfx.mouse_x <= colX + colW
		local mouseOnUp = mouseInCol and gfx.mouse_y >= upY and gfx.mouse_y < upY + arrowH
		local mouseOnDown = mouseInCol and gfx.mouse_y >= downY and gfx.mouse_y < downY + arrowH
		
		if mouseButtonIsNotPressedDown and gfx.mouse_cap & 1 == 1 then
			if mouseOnUp then
				mouseButtonIsNotPressedDown = false
				local newVal
				if ctrl.values then
					local idx = 1
					for vi, v in ipairs(ctrl.values) do
						if v == ctrl.value then idx = vi break end
					end
					if idx < #ctrl.values then
						newVal = ctrl.values[idx + 1]
					end
				else
					if ctrl.value < ctrl.max then
						newVal = ctrl.value + 1
					end
				end
				if newVal then
					chordProgression[i][ctrl.key] = newVal
				end
			elseif mouseOnDown then
				mouseButtonIsNotPressedDown = false
				local newVal
				if ctrl.values then
					local idx = 1
					for vi, v in ipairs(ctrl.values) do
						if v == ctrl.value then idx = vi break end
					end
					if idx > 1 then
						newVal = ctrl.values[idx - 1]
					end
				else
					if ctrl.value > ctrl.min then
						newVal = ctrl.value - 1
					end
				end
				if newVal then
					chordProgression[i][ctrl.key] = newVal
				end
			end
		end

		-- "I want this for every chord" is a thought you have with the beats
		-- arrows under the cursor, not while looking at a dice icon, so the
		-- default for new chords is set from right here.
		if ctrl.key == "beats" and mouseButtonIsNotPressedDown and mouseInCol and gfx.mouse_cap & 2 == 2 then
			mouseButtonIsNotPressedDown = false
			dropdownBlocksInput = true

			local currentDefault = getDefaultChordBeats()
			local beatsLabels = {"0.5 beat", "1 beat", "2 beats", "4 beats (1 bar)", "8 beats (2 bars)"}
			local beatsMenu = ""
			for bi, value in ipairs(chordBeatsValues) do
				beatsMenu = beatsMenu .. ((currentDefault == value) and "!" or "") .. beatsLabels[bi] .. "|"
			end

			gfx.x, gfx.y = gfx.mouse_x, gfx.mouse_y
			cgOpenMenu(
				">Default For New Chords|" .. beatsMenu .. "<|" ..
				"Use This Slot's Length As Default|" ..
				"Apply Default Length To All Slots", function(selection)

				local beatsCount = #chordBeatsValues

				if selection >= 1 and selection <= beatsCount then
					setDefaultChordBeats(chordBeatsValues[selection])
				elseif selection == beatsCount + 1 then
					setDefaultChordBeats(chordProgression[i].beats or 1)
				elseif selection == beatsCount + 2 then
					applyDefaultChordBeatsToAllSlots()
				end
			end)
		end
	end

	if tooltipsEnabled and isHoveringDropdown then
		queueTooltip("Beats / Repeats / Octave / Inversion\nRight-Click the beats column: default length for new chords", gfx.mouse_x, gfx.mouse_y)
	end

	if isHoveringDropdown and mouseButtonIsNotPressedDown and gfx.mouse_cap & 1 == 1 then
		mouseButtonIsNotPressedDown = false
	end
end

-- The slots: Classic's input code, unchanged (window mouse, gfx.mouse_*);
-- what it found under the mouse is kept per slot in self.view and the slots
-- are drawn by ProgressionSlots.frame with ImGui.
function ProgressionSlots:update()
  if currentlyHeldSlot and (gfx.mouse_cap & 1 == 0) then
    stopAllNotesFromPlaying()
    currentlyHeldSlot = nil
  end

	local slotWidth = (self.width - s(14)) / 8
	local rowGap = s(4)
	local slotHeight = cgSlotRows == 2 and math.floor((self.height - rowGap) / 2) or self.height
	-- the panel of a slot in the first row lies over the second row: those
	-- slots do not see the mouse on (or just beside) it
	local openSlot = openSlotDropdown or openSlotVelocity
	local rowTwoCovered = dropdownBlocksInput and openSlot and openSlot <= 8

	local dropdownHandled = false

	slotDropdownData = {
		x = self.x,
		y = self.y,
		slotWidth = slotWidth,
		slotHeight = slotHeight
	}

	local view = {}

	for i = 1, maxProgressionSlots do
		local col, row = (i - 1) % 8, i > 8 and 1 or 0
		local x = self.x + (col * slotWidth) + (col * s(2))
		local y = self.y + row * (slotHeight + rowGap)
		local covered = row == 1 and rowTwoCovered

		progressionSlotRects[i] = { x = x, y = y, w = slotWidth, h = slotHeight }

		local isHovering = not covered and gfx.mouse_x >= x and gfx.mouse_x <= x + slotWidth and
		                   gfx.mouse_y >= y and gfx.mouse_y <= y + slotHeight
		local slotView = { x = x, y = y, hovering = isHovering }
		view[i] = slotView

		if chordProgression[i] then
			local plusSize = s(20)
			local plusX = x + slotWidth - plusSize
			local plusY = y
			local hoveringPlus = not covered and gfx.mouse_x >= plusX and gfx.mouse_x <= plusX + plusSize and
			                     gfx.mouse_y >= plusY and gfx.mouse_y <= plusY + plusSize
			slotView.plusHover = hoveringPlus or openSlotDropdown == i

			if mouseButtonIsNotPressedDown and hoveringPlus and gfx.mouse_cap & 1 == 1 then
				if openSlotDropdown == i then
					openSlotDropdown = nil
				else
					openSlotDropdown = i
					openSlotVelocity = nil
				end
				mouseButtonIsNotPressedDown = false
				dropdownHandled = true
			end

			local velSize = s(20)
			local velX = x
			local velY = y
			local hoveringVel = not covered and gfx.mouse_x >= velX and gfx.mouse_x <= velX + velSize and
			                    gfx.mouse_y >= velY and gfx.mouse_y <= velY + velSize
			slotView.velHover = hoveringVel or openSlotVelocity == i

			if mouseButtonIsNotPressedDown and hoveringVel and gfx.mouse_cap & 1 == 1 then
				if openSlotVelocity == i then
					openSlotVelocity = nil
				else
					openSlotVelocity = i
					openSlotDropdown = nil
				end
				mouseButtonIsNotPressedDown = false
				dropdownHandled = true
			end
		end

		if not dropdownHandled then
			if mouseButtonIsNotPressedDown and isHovering and gfx.mouse_cap & 1 == 1 and shiftModifierIsHeldDown() then
				progressionLength = i
				cgLoopEndChosen = true
				mouseButtonIsNotPressedDown = false
			elseif mouseButtonIsNotPressedDown and chordProgression[i] and isHovering and gfx.mouse_cap & 1 == 1 and not altModifierIsHeldDown() and not shiftModifierIsHeldDown() and not ctrlModifierIsHeldDown() then
				selectedProgressionSlot = i
				playChordFromSlot(i)
				currentlyHeldSlot = i
				mouseButtonIsNotPressedDown = false
			elseif mouseButtonIsNotPressedDown and not chordProgression[i] and isHovering and gfx.mouse_cap & 1 == 1 and not altModifierIsHeldDown() and not shiftModifierIsHeldDown() and not ctrlModifierIsHeldDown() then
				if selectedProgressionSlot == i then
					selectedProgressionSlot = nil
				else
					selectedProgressionSlot = i
				end
				mouseButtonIsNotPressedDown = false
			end
		end

		if mouseButtonIsNotPressedDown and isHovering and gfx.mouse_cap & 2 == 2 then
			if shiftModifierIsHeldDown() and chordProgression[i] then
				removeChordFromProgression(i)
				mouseButtonIsNotPressedDown = false
			elseif not shiftModifierIsHeldDown() then
				selectedProgressionSlot = nil
				mouseButtonIsNotPressedDown = false
			end
		end

		if tooltipsEnabled and isHovering and openSlotDropdown ~= i then
			local tooltip
			if chordProgression[i] then
				tooltip = "Click: Preview | [V]: Velocity | [+]: Beats/repeats/octave/inversion | Shift+Click: Loop end | Right-Click: Deselect | Shift+Right-Click: Clear"
			else
				tooltip = "Click: Select slot | Shift+Click: Set loop endpoint | Right-Click: Deselect"
			end
			queueTooltip(tooltip, gfx.mouse_x, gfx.mouse_y)
		end
	end

	self.view, self.slotWidth, self.slotHeight = view, slotWidth, slotHeight
	-- the label that follows the mouse while a chord is dragged to a slot
	self.ghost = nil
	if chordDragState.active and chordDragState.button then
		self.ghost = { label = chordDragState.button.text or "", x = gfx.mouse_x + s(10), y = gfx.mouse_y + s(10) }
	end
	cgUI.place(self, ProgressionSlots.frame)
end

-- The slots, drawn after the input of the frame. Make-over: each slot is a
-- rounded card (s(2) narrower than its hit area, so a 4 px gap as in the
-- chord grid); selected = 2 px border in slotOutlineSelected; the loop end
-- (progressionLength) a rounded bar inside the right edge; [V] and [+] are
-- drawn in their 20 px hit squares in the top corners, the name bold in the
-- middle, beats/repeats/octave/inversion small along the bottom.
function ProgressionSlots:frame(ctx, dl)
	local ox, oy = ImGui.GetCursorScreenPos(ctx)
	ox, oy = ox - self.x, oy - self.y
	local slotWidth, slotHeight = self.slotWidth, self.slotHeight
	local T = cgUI.themeColor
	local function rect(x, y, w, h, col, filled) cgUI.gfxRect(dl, ox, oy, x, y, w, h, col, filled) end
	local function text(x, y, str, col, size, face) cgUI.drawText(ctx, dl, ox + x, oy + y, str, col, face or "Arial", size) end
	local function size(str, fsize, face) return cgUI.textSize(ctx, str, face or "Arial", fsize) end
	local studio = getThemeColor("pill") ~= nil
	local bold = cgUI.useMono() and "Mono" or "UIBold"

	-- make-over: the empty slot the next Alt+Click (or a drop) fills gets a
	-- hint: the selected slot when it is empty, else the first empty one
	-- (Alt+Click replaces a filled selected slot, so then no hint)
	local hintSlot
	if selectedProgressionSlot then
		if not chordProgression[selectedProgressionSlot] then hintSlot = selectedProgressionSlot end
	else
		for i = 1, maxProgressionSlots do
			if not chordProgression[i] then hintSlot = i break end
		end
	end

	for i = 1, maxProgressionSlots do
		local v = self.view[i]
		local x, y = v.x, v.y
		local isSelected = (selectedProgressionSlot == i)
		local chord = chordProgression[i]
		local dragOver = chordDragState.active and v.hovering

		local bg
		if currentProgressionIndex == i and progressionPlaying then bg = "slotPlaying"
		elseif isSelected then bg = "slotSelected"
		elseif v.hovering then bg = "slotHover"
		elseif chord then bg = "slotFilled"
		else bg = "slotBg" end

		local x1, y1 = ox + x, oy + y
		local x2, y2 = x1 + math.floor(slotWidth) - s(2), y1 + math.floor(slotHeight)
		local r = math.max(2, math.min(math.floor((y2 - y1) / 2), s(5)))
		local none = ImGui.DrawFlags_None or 0
		ImGui.DrawList_AddRectFilled(dl, x1, y1, x2, y2, T(bg, chord and 1 or 0.6), r)
		if dragOver then ImGui.DrawList_AddRectFilled(dl, x1, y1, x2, y2, T("slotSelected", 0.45), r) end
		if isSelected or dragOver then
			ImGui.DrawList_AddRect(dl, x1 + 1, y1 + 1, x2 - 1, y2 - 1, T("slotOutlineSelected"), r, none, 2)
		else
			local bd = (v.hovering and studio) and T("pillHover") or T("slotOutline", chord and 1 or 0.6)
			ImGui.DrawList_AddRect(dl, x1 + 0.5, y1 + 0.5, x2 - 0.5, y2 - 0.5, bd, r, none, 1)
		end

		if i == progressionLength then
			local mw = math.max(2, s(3))
			local mx = x2 - mw - s(3)
			-- below the [+] square, which sits in the same corner
			ImGui.DrawList_AddRectFilled(dl, mx, y1 + s(22), mx + mw, y2 - s(6), T("slotLengthMarker"), mw)
		end

		if chord then
			local name = tostring(chord.text)
			local nameCol = T(isSelected and "slotSelectedText" or "slotFilledText")
			local nameSize = fontSize(16)
			local nameW, nameH = size(name, nameSize, bold)
			if nameW > (x2 - x1) - s(8) then
				nameSize = fontSize(13)
				nameW, nameH = size(name, nameSize, bold)
			end

			local inversion = chord.inversion
			if not inversion then inversion = getChordInversionState(chord.scaleNoteIndex) end
			local infoItems = {
				(chord.beats or 1) .. "b",
				"x" .. (chord.repeats or 1),
				"o" .. (chord.octave or getOctave()),
				"i" .. inversion
			}
			local infoSize = fontSize(11)
			local _, infoH = size("0", infoSize)
			local infoY = y + slotHeight - infoH - s(5)
			local colW = (slotWidth - s(2) - s(8)) / 4
			local infoCol = T(isSelected and "slotSelectedInfoText" or "slotFilledInfoText")
			for c, txt in ipairs(infoItems) do
				local colX = x + s(4) + (c - 1) * colW
				text(colX + (colW - size(txt, infoSize)) / 2, infoY, txt, infoCol, infoSize)
			end

			-- the name in the middle of the space between the icons and the info line
			local top = y + s(16)
			text(x + ((x2 - x1) - nameW) / 2, top + (infoY - top - nameH) / 2, name, nameCol, nameSize, bold)

			local arrowKey = isSelected and "slotSelectedArrow" or "slotArrow"
			local hit = s(20)
			local isz = math.max(8, s(12))
			local plusCol = T(v.plusHover and "slotArrowHover" or arrowKey)
			cgUI.icon(dl, "plus", ox + x + slotWidth - hit + (hit - isz) / 2 - s(2), oy + y + (hit - isz) / 2, isz, plusCol)

			local velFont = fontSize(11)
			local velW, velH = size("V", velFont, bold)
			text(x + (hit - velW) / 2, y + (hit - velH) / 2, "V",
				T(v.velHover and "slotArrowHover" or arrowKey), velFont, bold)
		elseif i == hintSlot and not chordDragState.active then
			-- the number small at the top left, two dim lines in the middle;
			-- smaller type, then one line, when the slot is narrow
			local numSize = fontSize(11)
			local _, numH = size("0", numSize)
			text(x + s(6), y + s(4), tostring(i), T("slotEmptyText"), numSize)
			local lines = { "Drag a chord here", "or Alt+Click one" }
			local hs = fontSize(12)
			local room = (x2 - x1) - s(10)
			local function widest() return math.max(size(lines[1], hs), lines[2] and size(lines[2], hs) or 0) end
			while widest() > room and hs > 9 do hs = hs - 1 end
			if widest() > room then lines = { "Drag a chord" } end
			local _, lh = size("0", hs)
			local top = y + s(4) + numH
			local block = #lines * lh + (#lines - 1) * s(2)
			local ty = top + ((y + slotHeight - s(4)) - top - block) / 2
			for n, line in ipairs(lines) do
				text(x + ((x2 - x1) - size(line, hs)) / 2, ty + (n - 1) * (lh + s(2)), line, T("slotEmptyText", 0.75), hs)
			end
		else
			local num, numSize = tostring(i), fontSize(13)
			local textW, textH = size(num, numSize)
			text(x + ((x2 - x1) - textW) / 2, y + (slotHeight - textH) / 2, num, T("slotEmptyText"), numSize)
		end
	end

	local g = self.ghost
	if g then
		local ghostSize = fontSize(13)
		local tw, th = size(g.label, ghostSize)
		local padX, padY = s(6), s(3)
		rect(g.x, g.y, tw + padX * 2, th + padY * 2, T("slotSelected"), true)
		rect(g.x, g.y, tw + padX * 2, th + padY * 2, T("slotOutlineSelected"), false)
		text(g.x + padX, g.y + padY, g.label, T("slotSelectedText"), ghostSize)
	end
end

-- The beats/repeats/octave/inversion panel under a slot. Classic's input
-- code unchanged; drawn with ImGui on top of everything (cgUI.overlay).
function drawSlotSettingsDropdown()
	if not openSlotDropdown or not chordProgression[openSlotDropdown] or not progressionSlotRects[openSlotDropdown] then
		return
	end

	local i = openSlotDropdown
	local slotWidth = slotDropdownData.slotWidth
	local slotHeight = slotDropdownData.slotHeight
	local dropdownHeight = s(36)

	local x, y = progressionSlotRects[i].x, progressionSlotRects[i].y
	local dropY = y + slotHeight + s(2)

	local beats = chordProgression[i].beats or 1
	local repeats = chordProgression[i].repeats or 1
	local octave = chordProgression[i].octave or getOctave()
	local inversion = chordProgression[i].inversion
	if not inversion then
		inversion = getChordInversionState(chordProgression[i].scaleNoteIndex)
	end

	local arrowH = s(12)
	local arrowSpacing = s(6)
	local totalH = arrowH + arrowSpacing + arrowH
	local startY = dropY + (dropdownHeight - totalH) / 2
	local innerPadding = s(8)
	local innerWidth = slotWidth - (innerPadding * 2)
	local colSpacing = s(4)
	local totalSpacing = colSpacing * 3
	local colW = (innerWidth - totalSpacing) / 4

	local controls = {
		{value = beats, min = 0.5, max = 8, values = {0.5, 1, 2, 4, 8}, key = "beats"},
		{value = repeats, min = 1, max = 4, key = "repeats"},
		{value = octave, min = -1, max = 8, key = "octave"},
		{value = inversion, min = 0, max = 4, key = "inversion"}
	}

	local isHoveringDropdown = gfx.mouse_x >= x and gfx.mouse_x <= x + slotWidth and
	                           gfx.mouse_y >= dropY and gfx.mouse_y <= dropY + dropdownHeight

	local arrows = {} -- for the drawing: column x, up/down hovered

	for c, ctrl in ipairs(controls) do
		local colX = x + innerPadding + (c - 1) * (colW + colSpacing)

		local upY = startY
		local downY = startY + arrowH + arrowSpacing

		local mouseInCol = gfx.mouse_x >= colX and gfx.mouse_x <= colX + colW
		local mouseOnUp = mouseInCol and gfx.mouse_y >= upY and gfx.mouse_y < upY + arrowH
		local mouseOnDown = mouseInCol and gfx.mouse_y >= downY and gfx.mouse_y < downY + arrowH
		arrows[c] = { x = colX, up = mouseOnUp, down = mouseOnDown }

		if mouseButtonIsNotPressedDown and gfx.mouse_cap & 1 == 1 then
			if mouseOnUp then
				local newVal
				if ctrl.values then
					local idx = 1
					for vi, v in ipairs(ctrl.values) do
						if v == ctrl.value then idx = vi break end
					end
					if idx < #ctrl.values then
						newVal = ctrl.values[idx + 1]
					end
				else
					if ctrl.value < ctrl.max then
						newVal = ctrl.value + 1
					end
				end
				if newVal then
					chordProgression[i][ctrl.key] = newVal
					mouseButtonIsNotPressedDown = false
				end
			elseif mouseOnDown then
				local newVal
				if ctrl.values then
					local idx = 1
					for vi, v in ipairs(ctrl.values) do
						if v == ctrl.value then idx = vi break end
					end
					if idx > 1 then
						newVal = ctrl.values[idx - 1]
					end
				else
					if ctrl.value > ctrl.min then
						newVal = ctrl.value - 1
					end
				end
				if newVal then
					chordProgression[i][ctrl.key] = newVal
					mouseButtonIsNotPressedDown = false
				end
			end
		end
	end

	cgUI.overlay(function(ctx, dl, ox, oy)
		cgUI.slotPanel(dl, ox, oy, x, dropY, slotWidth, dropdownHeight)
		-- line chevrons in the arrows' hit squares (arrowH high, colW wide)
		for _, a in ipairs(arrows) do
			for _, part in ipairs({ { "up", startY, a.up }, { "caret", startY + arrowH + arrowSpacing, a.down } }) do
				cgUI.icon(dl, part[1], ox + a.x + (colW - arrowH) / 2, oy + part[2], arrowH,
					cgUI.themeColor(part[3] and "slotArrowHover" or "slotArrow"))
			end
		end
	end)

	if mouseButtonIsNotPressedDown and gfx.mouse_cap & 1 == 1 and not isHoveringDropdown then
		local plusSize = s(12)
		local plusX = x + slotWidth - plusSize - s(2)
		local plusY = y + s(2)
		local hoveringPlus = gfx.mouse_x >= plusX and gfx.mouse_x <= plusX + plusSize and
		                     gfx.mouse_y >= plusY and gfx.mouse_y <= plusY + plusSize
		if not hoveringPlus then
			openSlotDropdown = nil
		end
	end
end

function handleSlotVelocityInput()
	if not openSlotVelocity or not chordProgression[openSlotVelocity] or not progressionSlotRects[openSlotVelocity] then
		return
	end

	local i = openSlotVelocity
	local slotWidth = slotDropdownData.slotWidth
	local slotHeight = slotDropdownData.slotHeight
	local panelHeight = s(36)
	local blockMargin = s(25)

	local x, y = progressionSlotRects[i].x, progressionSlotRects[i].y
	local panelY = y + slotHeight + s(2)

	local isHoveringPanel = gfx.mouse_x >= x and gfx.mouse_x <= x + slotWidth and
	                        gfx.mouse_y >= panelY and gfx.mouse_y <= panelY + panelHeight

	local isNearPanel = gfx.mouse_x >= x - blockMargin and gfx.mouse_x <= x + slotWidth + blockMargin and
	                    gfx.mouse_y >= panelY - blockMargin and gfx.mouse_y <= panelY + panelHeight + blockMargin

	if isNearPanel then
		dropdownBlocksInput = true
	end
end

-- The velocity panel under a slot. Classic's input code unchanged; drawn with
-- ImGui on top of everything, with the values from before this frame's input
-- (as Classic, which drew first).
function drawSlotVelocityDropdown()
	if not openSlotVelocity or not chordProgression[openSlotVelocity] or not progressionSlotRects[openSlotVelocity] then
		slotVelocityDragActive = false
		return
	end

	local i = openSlotVelocity
	local slotWidth = slotDropdownData.slotWidth
	local slotHeight = slotDropdownData.slotHeight
	local panelHeight = s(36)

	local x, y = progressionSlotRects[i].x, progressionSlotRects[i].y
	local panelY = y + slotHeight + s(2)

	local innerPadding = s(8)
	local resetSize = s(14)
	local labelW = s(34)
	local sliderX = x + innerPadding + labelW + s(4)
	local sliderRight = x + slotWidth - innerPadding - resetSize - s(4)
	local sliderW = sliderRight - sliderX
	local sliderY = panelY + (panelHeight / 2) - s(2)
	local sliderH = s(4)
	local resetX = x + slotWidth - innerPadding - resetSize
	local resetY = panelY + (panelHeight - resetSize) / 2

	local slotVel = chordProgression[i].velocity
	local effective = slotVel
	if not effective or effective <= 0 then
		if defaultVelocityValue and defaultVelocityValue > 0 then
			effective = defaultVelocityValue
		else
			effective = 96
		end
	end
	local hasOwn = slotVel and slotVel > 0
	local labelText = hasOwn and ("Vel:" .. slotVel) or "Vel:--"

	local fillRatio = (effective - 1) / 126
	if fillRatio < 0 then fillRatio = 0 end
	if fillRatio > 1 then fillRatio = 1 end
	local fillW = math.floor(sliderW * fillRatio + 0.5)
	local thumbR = s(6)

	local hoveringReset = gfx.mouse_x >= resetX and gfx.mouse_x <= resetX + resetSize and
	                      gfx.mouse_y >= resetY and gfx.mouse_y <= resetY + resetSize

	cgUI.overlay(function(ctx, dl, ox, oy)
		local T = cgUI.themeColor
		cgUI.slotPanel(dl, ox, oy, x, panelY, slotWidth, panelHeight)

		local labelSize = fontSize(11)
		local _, lh = cgUI.textSize(ctx, labelText, "Arial", labelSize)
		cgUI.drawText(ctx, dl, ox + x + innerPadding, oy + panelY + (panelHeight - lh) / 2, labelText, T("slotFilledText"), "Arial", labelSize)

		local sx1, sy1 = ox + sliderX, oy + sliderY
		ImGui.DrawList_AddRectFilled(dl, sx1, sy1, sx1 + sliderW, sy1 + sliderH, T("slotArrow", 0.45), sliderH / 2)
		if fillW > 0 then
			ImGui.DrawList_AddRectFilled(dl, sx1, sy1, sx1 + fillW, sy1 + sliderH, T(hasOwn and "slotOutlineSelected" or "slotArrowHover"), sliderH / 2)
		end
		local tx, ty = ox + sliderX + fillW, oy + sliderY + sliderH / 2
		ImGui.DrawList_AddCircleFilled(dl, tx, ty, thumbR, T(hasOwn and "slotSelectedText" or "slotArrow"))
		ImGui.DrawList_AddCircle(dl, tx, ty, thumbR, T("slotOutlineSelected"))

		cgUI.icon(dl, "close", ox + resetX, oy + resetY, resetSize, T(hoveringReset and "slotArrowHover" or "slotArrow"))
	end)

	local sliderHitTop = sliderY - s(8)
	local sliderHitBottom = sliderY + sliderH + s(8)
	local sliderHitLeft = sliderX - s(4)
	local sliderHitRight = sliderX + sliderW + s(4)
	local hoveringSlider = gfx.mouse_x >= sliderHitLeft and gfx.mouse_x <= sliderHitRight and
	                       gfx.mouse_y >= sliderHitTop and gfx.mouse_y <= sliderHitBottom

	local mouseDown = (gfx.mouse_cap & 1 == 1)

	if not mouseDown then
		slotVelocityDragActive = false
	end

	if mouseButtonIsNotPressedDown and mouseDown and hoveringReset then
		chordProgression[i].velocity = nil
		mouseButtonIsNotPressedDown = false
	elseif mouseButtonIsNotPressedDown and mouseDown and hoveringSlider then
		slotVelocityDragActive = true
		mouseButtonIsNotPressedDown = false
	end

	if slotVelocityDragActive and mouseDown then
		local rel = (gfx.mouse_x - sliderX) / sliderW
		if rel < 0 then rel = 0 end
		if rel > 1 then rel = 1 end
		local v = math.floor(1 + rel * 126 + 0.5)
		if v < 1 then v = 1 end
		if v > 127 then v = 127 end
		chordProgression[i].velocity = v
	end

	local isHoveringPanel = gfx.mouse_x >= x and gfx.mouse_x <= x + slotWidth and
	                        gfx.mouse_y >= panelY and gfx.mouse_y <= panelY + panelHeight

	if mouseButtonIsNotPressedDown and mouseDown and not isHoveringPanel and not slotVelocityDragActive then
		local velSize = s(20)
		local velX = x
		local velY = y
		local hoveringVel = gfx.mouse_x >= velX and gfx.mouse_x <= velX + velSize and
		                    gfx.mouse_y >= velY and gfx.mouse_y <= velY + velSize
		if not hoveringVel then
			openSlotVelocity = nil
		end
	end
end

function PianoKeyboard:getStartNote()

	local currentOctave = getOctave()
	return (currentOctave * 12)
end

function PianoKeyboard:getNoteFromPosition(noteNumber)

	local startNote = self:getStartNote()
	local relativeNote = noteNumber - startNote
	if relativeNote < 0 or relativeNote >= (self.numOctaves * 12) then
		return nil
	end
	
	local octave = math.floor(relativeNote / 12)
	local noteInOctave = relativeNote % 12
	

	local whiteKeyMap = {0, 0, 1, 1, 2, 3, 3, 4, 4, 5, 5, 6}
	local isBlack = {false, true, false, true, false, false, true, false, true, false, true, false}
	
	local whiteKeyIndex = whiteKeyMap[noteInOctave + 1] + (octave * 7)
	
	return {
		whiteKeyIndex = whiteKeyIndex,
		isBlack = isBlack[noteInOctave + 1],
		noteInOctave = noteInOctave
	}
end

function PianoKeyboard:getActiveNotes()

	local activeNotes = {}
	
	local notesThatArePlaying = getNotesThatArePlaying()
	if #notesThatArePlaying > 0 then
		return notesThatArePlaying
	end

	local activeButton = currentlyHeldButton or lastPlayedChord
	
	if activeButton then
		local selectedScaleNote = getSelectedScaleNote()
		local selectedChordType = getSelectedChordType(selectedScaleNote)
		
		if selectedScaleNote and selectedChordType then
			if scaleChords[selectedScaleNote] and scaleChords[selectedScaleNote][selectedChordType] then
				local root = scaleNotes[selectedScaleNote]
				local chord = scaleChords[selectedScaleNote][selectedChordType]
				local octave = getOctave()
				
				local inversionOverride = nil
				if voiceLeadingEnabled then
					inversionOverride = getBestVoiceLeadingInversion(root, chord, octave)
				end

				activeNotes = getChordNotesArray(root, chord, octave, inversionOverride)
			end
		end
	end
	
	return activeNotes
end

-- the key colour as Classic: trigger and chord note at once = split in two.
-- Make-over: keys rounded at the bottom only, a border a shade darker than
-- the key instead of pure black; white keys get a soft shadow under the
-- top edge (the key bed), black keys a lighter front edge.
local function pianoKeyFill(dl, x, y, w, h, isActive, isExternalActive, isTrigger, inScale, normalKey, greyKey, isGhost)
  local black = normalKey == "pianoBlack"
  local r = math.max(2, black and s(2) or s(3))
  local bottom = ImGui.DrawFlags_RoundCornersBottom or 0
  local key
  if isTrigger and not isActive then key = "pianoTrigger"
  elseif isActive or isExternalActive then key = "pianoActive"
  elseif inScale then key = normalKey
  else key = greyKey end
  local hexFill = getThemeColor(key) or "808080"
  if isTrigger and isActive then
    local mid = y + math.floor(h / 2)
    ImGui.DrawList_AddRectFilled(dl, x, y, x + w, mid, cgUI.themeColor("pianoTrigger"))
    ImGui.DrawList_AddRectFilled(dl, x, mid, x + w, y + h, cgUI.themeColor("pianoActive"), r, bottom)
  else
    ImGui.DrawList_AddRectFilled(dl, x, y, x + w, y + h, cgUI.color(hexFill), r, bottom)
  end
  if black and h > s(10) then
    -- the front of the key: a lighter strip just above the rounded end
    local fy = y + h - math.max(3, s(5))
    ImGui.DrawList_AddRectFilled(dl, x + s(1), fy, x + w - s(1), y + h - s(1), cgUI.color(cgMixHex(hexFill, "FFFFFF", 0.12)), math.max(1, r - 1), bottom)
  elseif not black and ImGui.DrawList_AddRectFilledMultiColor then
    local shade, clear = cgUI.rgb(0, 0, 0, 0.16), cgUI.rgb(0, 0, 0, 0)
    ImGui.DrawList_AddRectFilledMultiColor(dl, x, y, x + w, y + math.max(3, s(6)), shade, shade, clear, clear)
  end
  local border = cgMixHex(hexFill, "000000", black and 0.45 or 0.3)
  ImGui.DrawList_AddRect(dl, x + 0.5, y + 0.5, x + w - 0.5, y + h - 0.5, cgUI.color(border), r, bottom, 1)
  -- make-over: a ghost note (what the hovered chord or the next slot will
  -- play): the active colour, faint, with an outline in it
  if isGhost and not isActive and not isExternalActive then
    ImGui.DrawList_AddRectFilled(dl, x, y, x + w, y + h, cgUI.themeColor("pianoActive", black and 0.45 or 0.3), r, bottom)
    ImGui.DrawList_AddRect(dl, x + 1, y + 1, x + w - 1, y + h - 1, cgUI.themeColor("pianoActive", 0.8), r, bottom, math.max(1, s(1)))
  end
end

-- make-over: ghost notes. The chord under the mouse (as a click would play
-- it: the grid octave, that degree's inversion); else, while the slots play,
-- the next filled slot (its own octave and inversion). Voice leading is left
-- out: working it out moves its bass direction, a ghost must change nothing.
-- Gear menu "Ghost notes" (ImGui face only, default on)
cgGhostEnabled = reaper.GetExtState("TK_ChordGun_ImGui", "ghostNotes") ~= "0"

function cgGhostNotes()
  if not cgGhostEnabled then return {} end
  local h = cgGhostHover
  if h and reaper.time_precise() - h.t < 0.15 then
    local chord = scaleChords[h.sni] and scaleChords[h.sni][h.cti]
    local root = scaleNotes[h.sni]
    if chord and root then
      return getChordNotesArray(root, chord, getOctave(), getChordInversionState(h.sni))
    end
  end
  if progressionPlaying and currentProgressionIndex and currentProgressionIndex > 0 and progressionLength > 0 then
    for step = 1, progressionLength do
      local idx = ((currentProgressionIndex - 1 + step) % progressionLength) + 1
      local slot = chordProgression[idx]
      local chord, root = resolveSlotChord(slot)
      if chord and root then
        return getChordNotesArray(root, chord, slot.octave or getOctave(), slot.inversion)
      end
    end
  end
  return {}
end

-- note name on a white key; in scale filter mode 2 also where it is mapped to
function PianoKeyboard:whiteKeyName(noteInChromatic)
  local noteName = notes[noteInChromatic + 1]
  if scaleFilterMode == 2 and scalePattern then
    local whiteKeys = { 0, 2, 4, 5, 7, 9, 11 }
    local whiteKeyIndex
    for i, wk in ipairs(whiteKeys) do
      if wk == noteInChromatic then whiteKeyIndex = i break end
    end
    if whiteKeyIndex then
      local inScaleNotes = {}
      for i = 1, 12 do
        if scalePattern[i] then inScaleNotes[#inScaleNotes + 1] = (i - 1) % 12 end
      end
      if #inScaleNotes > 0 then
        local mappedNote = inScaleNotes[((whiteKeyIndex - 1) % #inScaleNotes) + 1]
        if mappedNote ~= noteInChromatic then
          noteName = noteName .. ">" .. notes[mappedNote + 1]
        end
      end
    end
  end
  return noteName
end

local function pianoTextColor(isActive, isExternalActive, normalKey)
  if isActive then return cgUI.themeColor("pianoTextActive")
  elseif isExternalActive then return cgUI.themeColor("pianoTextExternal") end
  return cgUI.themeColor(normalKey)
end

-- Classic's layout: white key i at i * whiteKeyWidth, one s(1) narrower; black
-- keys centred on the line after their white key, 0.6 wide and 0.6 high;
-- names at the bottom (Arial 14 white, 12 black), octave number after each C.
-- Positions are whole pixels, as gfx draws them.
function PianoKeyboard:frame(ctx, dl)
  local ox, oy = ImGui.GetCursorScreenPos(ctx)
  ox, oy = ox - self.x, oy - self.y -- window origin on screen
  local active, external, trigger = self.activeNoteSet, self.externalNoteSet, self.triggerNote
  local startNote = self.startNote
  local whiteKeyToNote = { 0, 2, 4, 5, 7, 9, 11 }
  local whiteSize, blackSize = fontSize(14), fontSize(12)

  for i = 0, self.numWhiteKeys - 1 do
    local octave, keyInOctave = math.floor(i / 7), i % 7
    local noteNumber = startNote + octave * 12 + whiteKeyToNote[keyInOctave + 1]
    local isActive, isExternalActive = active[noteNumber] or false, external[noteNumber] or false
    local noteInChromatic = noteNumber % 12
    local x = math.floor(ox + self.x + i * self.whiteKeyWidth)
    local y = math.floor(oy + self.y)
    local w, h = math.floor(self.whiteKeyWidth - s(1)), math.floor(self.height)
    pianoKeyFill(dl, x, y, w, h, isActive, isExternalActive, trigger == noteNumber,
      scalePattern[noteInChromatic + 1] or false, "pianoWhite", "pianoWhiteGrey", self.ghostNoteSet[noteNumber])

    local noteName = self:whiteKeyName(noteInChromatic)
    local col = pianoTextColor(isActive, isExternalActive, "pianoTextNormal")
    local tw, th = cgUI.textSize(ctx, noteName, "Arial", whiteSize)
    local ty = y + h - th - s(4)
    cgUI.drawText(ctx, dl, x + (w - tw) / 2, ty, noteName, col, "Arial", whiteSize)
    if whiteKeyToNote[keyInOctave + 1] == 0 then
      cgUI.drawText(ctx, dl, x + (w - tw) / 2 + tw + s(4), ty, tostring(math.floor(noteNumber / 12) - 1), col, "Arial", whiteSize)
    end
  end

  for i = 0, self.numWhiteKeys - 1 do
    local octave, keyInOctave = math.floor(i / 7), i % 7
    if self.blackKeyPattern[keyInOctave + 1] == 1 then
      local noteNumber = startNote + octave * 12 + whiteKeyToNote[keyInOctave + 1] + 1
      local isActive, isExternalActive = active[noteNumber] or false, external[noteNumber] or false
      local noteInChromatic = noteNumber % 12
      local x = math.floor(ox + self.x + (i + 1) * self.whiteKeyWidth - self.blackKeyWidth / 2)
      local y = math.floor(oy + self.y)
      local w, h = math.floor(self.blackKeyWidth), math.floor(self.blackKeyHeight)
      pianoKeyFill(dl, x, y, w, h, isActive, isExternalActive, trigger == noteNumber,
        scalePattern[noteInChromatic + 1] or false, "pianoBlack", "pianoBlackGrey", self.ghostNoteSet[noteNumber])

      local noteName = notes[noteInChromatic + 1]
      local tw, th = cgUI.textSize(ctx, noteName, "Arial", blackSize)
      cgUI.drawText(ctx, dl, x + (w - tw) / 2, y + h - th - s(3), noteName,
        pianoTextColor(isActive, isExternalActive, "pianoBlackText"), "Arial", blackSize)
    end
  end
end

function PianoKeyboard:update()
	self:updateDimensions()

	-- what lights up, worked out here (outside the drawing), as Classic's draw()
	local activeNoteSet = {}
	for _, note in ipairs(self:getActiveNotes()) do activeNoteSet[note] = true end
	for note, _ in pairs(activeTriggeredChordNotes) do activeNoteSet[note] = true end
	self.activeNoteSet = activeNoteSet
	local ghostNoteSet = {}
	for _, note in ipairs(cgGhostNotes()) do ghostNoteSet[note] = true end
	self.ghostNoteSet = ghostNoteSet
	self.externalNoteSet = externalMidiNotes or {}
	self.triggerNote = (midiTriggerEnabled and activeTriggerNote) or nil
	self.startNote = self:getStartNote()
	cgUI.place(self, PianoKeyboard.frame)

	-- mouse wheel over the piano: octave up/down (window input)
	if gfx.mouse_wheel ~= 0 then
		if gfx.mouse_x >= self.x and gfx.mouse_x <= self.x + self.width and
		   gfx.mouse_y >= self.y and gfx.mouse_y <= self.y + self.height then
			local currentOctave = getOctave()
			if gfx.mouse_wheel > 0 then
				if currentOctave < getOctaveMax() then
					setOctave(currentOctave + 1)
				end
			else
				if currentOctave > getOctaveMin() then
					setOctave(currentOctave - 1)
				end
			end
			gfx.mouse_wheel = 0
		end
	end
end

inputCharacters = {}

inputCharacters["0"] = 48
inputCharacters["1"] = 49
inputCharacters["2"] = 50
inputCharacters["3"] = 51
inputCharacters["4"] = 52
inputCharacters["5"] = 53
inputCharacters["6"] = 54
inputCharacters["7"] = 55
inputCharacters["8"] = 56
inputCharacters["9"] = 57

inputCharacters["a"] = 97
inputCharacters["b"] = 98
inputCharacters["c"] = 99
inputCharacters["d"] = 100
inputCharacters["e"] = 101
inputCharacters["f"] = 102
inputCharacters["g"] = 103
inputCharacters["h"] = 104
inputCharacters["i"] = 105
inputCharacters["j"] = 106
inputCharacters["k"] = 107
inputCharacters["l"] = 108
inputCharacters["m"] = 109
inputCharacters["n"] = 110
inputCharacters["o"] = 111
inputCharacters["p"] = 112
inputCharacters["q"] = 113
inputCharacters["r"] = 114
inputCharacters["s"] = 115
inputCharacters["t"] = 116
inputCharacters["u"] = 117
inputCharacters["v"] = 118
inputCharacters["w"] = 119
inputCharacters["x"] = 120
inputCharacters["y"] = 121
inputCharacters["z"] = 122


inputCharacters["!"] = 33
inputCharacters["@"] = 64
inputCharacters["#"] = 35
inputCharacters["$"] = 36
inputCharacters["%"] = 37
inputCharacters["^"] = 94
inputCharacters["&"] = 38
inputCharacters["*"] = 42
inputCharacters["("] = 40

inputCharacters["A"] = 65
inputCharacters["B"] = 66
inputCharacters["C"] = 67
inputCharacters["D"] = 68
inputCharacters["E"] = 69
inputCharacters["F"] = 70
inputCharacters["G"] = 71
inputCharacters["H"] = 72
inputCharacters["I"] = 73
inputCharacters["J"] = 74
inputCharacters["K"] = 75
inputCharacters["L"] = 76
inputCharacters["M"] = 77
inputCharacters["N"] = 78
inputCharacters["O"] = 79
inputCharacters["P"] = 80
inputCharacters["Q"] = 81
inputCharacters["R"] = 82
inputCharacters["S"] = 83
inputCharacters["T"] = 84
inputCharacters["U"] = 85
inputCharacters["V"] = 86
inputCharacters["W"] = 87
inputCharacters["X"] = 88
inputCharacters["Y"] = 89
inputCharacters["Z"] = 90

inputCharacters[","] = 44
inputCharacters["."] = 46
inputCharacters["<"] = 60
inputCharacters[">"] = 62
inputCharacters[")"] = 41
inputCharacters[";"] = 59
inputCharacters["/"] = 47
inputCharacters[":"] = 58
inputCharacters["?"] = 63

inputCharacters["SPACE"] = 32
inputCharacters["ESC"] = 27

inputCharacters["LEFTARROW"] = 1818584692
inputCharacters["RIGHTARROW"] = 1919379572
local workingDirectory = reaper.GetResourcePath() .. "/Scripts/TK Scripts/Midi/TK_ChordGun"


local function moveEditCursorLeftByGrid()
  local editor = activeMidiEditor()
  if editor then

	  local commandId = 40047
	  reaper.MIDIEditor_OnCommand(editor, commandId)
  else

    reaper.Main_OnCommand(40104, 0)
  end
end

local function moveEditCursorRightByGrid()
  local editor = activeMidiEditor()
  if editor then

	  local commandId = 40048
	  reaper.MIDIEditor_OnCommand(editor, commandId)
  else

    reaper.Main_OnCommand(40105, 0)
  end
end

function handleInput(interface)

	local operatingSystem = string.lower(reaper.GetOS())

	inputCharacter = gfx.getchar()
	
	if inputCharacter == inputCharacters["ESC"] then
		if midiTriggerLearnTarget then
			midiTriggerLearnTarget = nil
		else
			gfx.quit()
		end
	end

	if inputCharacter == inputCharacters["LEFTARROW"] then
		moveEditCursorLeftByGrid()
	end

	if inputCharacter == inputCharacters["RIGHTARROW"] then
		moveEditCursorRightByGrid()
	end


	local function middleMouseButtonIsHeldDown()
		return gfx.mouse_cap & 64 == 64
	end

	if inputCharacter == inputCharacters["SPACE"] or middleMouseButtonIsHeldDown() then
		stopAllNotesFromPlaying()
	end

	if gfx.mouse_wheel ~= 0 then
		local keySelectionFrameHeight = interface.keySelectionFrameHeight or s(25)
		local yMargin = sy(8) + keySelectionFrameHeight + sy(6)
		local yPadding = sy(30)
		local headerHeight = sy(25)
		
		local chordAreaTop = yMargin + yPadding + headerHeight
		local buttonHeight = cgChordRowHeight()
		local innerSpacing = sx(2)
		local chordAreaBottom = chordAreaTop + (maxVisibleRows * (buttonHeight + innerSpacing))

		if gfx.mouse_y >= chordAreaTop and gfx.mouse_y <= chordAreaBottom then
			local maxRows = 0
			if scaleChords then
				for _, chords in ipairs(scaleChords) do
					if #chords > maxRows then maxRows = #chords end
				end
			end

			if gfx.mouse_wheel > 0 then
				if chordListScrollOffset > 0 then 
					chordListScrollOffset = chordListScrollOffset - 1
					guiShouldBeUpdated = true 
				end
			elseif gfx.mouse_wheel < 0 then
				if chordListScrollOffset < maxRows - maxVisibleRows then
					chordListScrollOffset = chordListScrollOffset + 1
					guiShouldBeUpdated = true 
				end
			end
			
			gfx.mouse_wheel = 0
		end
	end

	--


	local numberKeys = {"1", "2", "3", "4", "5", "6", "7", "8", "9", "0"}
	for i = 1, math.min(#scaleNotes, 10) do
		if inputCharacter == inputCharacters[numberKeys[i]] then
			previewScaleChordAction(i)
		end
	end

	--


	local shiftNumberKeys = {"!", "@", "#", "$", "%", "^", "&", "*", "(", ")"}
	for i = 1, math.min(#scaleNotes, 10) do
		if inputCharacter == inputCharacters[shiftNumberKeys[i]] then
			scaleChordAction(i)
		end
	end

	--


	local qwertyKeys = {"q", "w", "e", "r", "t", "y", "u", "i", "o", "p"}
	for i = 1, math.min(#scaleNotes, 10) do
		if inputCharacter == inputCharacters[qwertyKeys[i]] then
			previewHigherScaleNoteAction(i)
		end
	end

	--


	local asdfKeys = {"a", "s", "d", "f", "g", "h", "j", "k", "l", ";"}
	for i = 1, math.min(#scaleNotes, 10) do
		if inputCharacter == inputCharacters[asdfKeys[i]] then
			previewScaleNoteAction(i)
		end
	end

	--


	local zxcvKeys = {"z", "x", "c", "v", "b", "n", "m", ",", ".", "/"}
	for i = 1, math.min(#scaleNotes, 10) do
		if inputCharacter == inputCharacters[zxcvKeys[i]] then
			previewLowerScaleNoteAction(i)
		end
	end



	--


	local QWERTYKeys = {"Q", "W", "E", "R", "T", "Y", "U", "I", "O", "P"}
	for i = 1, math.min(#scaleNotes, 10) do
		if inputCharacter == inputCharacters[QWERTYKeys[i]] then
			higherScaleNoteAction(i)
		end
	end

	--


	local ASDFKeys = {"A", "S", "D", "F", "G", "H", "J", "K", "L", ":"}
	for i = 1, math.min(#scaleNotes, 10) do
		if inputCharacter == inputCharacters[ASDFKeys[i]] then
			scaleNoteAction(i)
		end
	end

	--


	local ZXCVKeys = {"Z", "X", "C", "V", "B", "N", "M", "<", ">", "?"}
	for i = 1, math.min(#scaleNotes, 10) do
		if inputCharacter == inputCharacters[ZXCVKeys[i]] then
			lowerScaleNoteAction(i)
		end
	end

-----------------


	local function shiftKeyIsHeldDown()
		return gfx.mouse_cap & 8 == 8
	end

	local function controlKeyIsHeldDown()
		return gfx.mouse_cap & 32 == 32 
	end

	local function optionKeyIsHeldDown()
		return gfx.mouse_cap & 16 == 16
	end

	local function commandKeyIsHeldDown()
		return gfx.mouse_cap & 4 == 4
	end

	--

	local function shiftKeyIsNotHeldDown()
		return gfx.mouse_cap & 8 ~= 8
	end

	local function controlKeyIsNotHeldDown()
		return gfx.mouse_cap & 32 ~= 32
	end

	local function optionKeyIsNotHeldDown()
		return gfx.mouse_cap & 16 ~= 16
	end

	local function commandKeyIsNotHeldDown()
		return gfx.mouse_cap & 4 ~= 4
	end

	--

	local function controlModifierIsActive()
		return controlKeyIsHeldDown() and optionKeyIsNotHeldDown() and commandKeyIsNotHeldDown()
	end

	local function optionModifierIsActive()
		return optionKeyIsHeldDown() and controlKeyIsNotHeldDown() and commandKeyIsNotHeldDown()
	end

	local function commandModifierIsActive()
		return commandKeyIsHeldDown() and optionKeyIsNotHeldDown() and controlKeyIsNotHeldDown()
	end

---

	if inputCharacter == inputCharacters[","] and controlModifierIsActive() then
		decrementScaleTonicNoteAction()
	end

	if inputCharacter == inputCharacters["."] and controlModifierIsActive() then
		incrementScaleTonicNoteAction()
	end

	if inputCharacter == inputCharacters["<"] and controlModifierIsActive() then
		decrementScaleTypeAction()
	end

	if inputCharacter == inputCharacters[">"] and controlModifierIsActive() then
		incrementScaleTypeAction()
	end


	if operatingSystem == "win64" or operatingSystem == "win32" then

		if inputCharacter == inputCharacters[","] and shiftKeyIsNotHeldDown() and optionModifierIsActive() then
			halveGridSize()
		end

		if inputCharacter == inputCharacters["."] and shiftKeyIsNotHeldDown() and optionModifierIsActive() then
			doubleGridSize()
		end

		if inputCharacter == inputCharacters[","] and shiftKeyIsHeldDown() and optionModifierIsActive() then
			decrementOctaveAction()
		end

		if inputCharacter == inputCharacters["."] and shiftKeyIsHeldDown() and optionModifierIsActive() then
			incrementOctaveAction()
		end

		--

		if inputCharacter == inputCharacters[","] and shiftKeyIsNotHeldDown() and commandModifierIsActive() then
			decrementChordTypeAction()
		end

		if inputCharacter == inputCharacters["."] and shiftKeyIsNotHeldDown() and commandModifierIsActive() then
			incrementChordTypeAction()
		end

		if inputCharacter == inputCharacters[","] and shiftKeyIsHeldDown() and commandModifierIsActive() then
			decrementChordInversionAction()
		end

		if inputCharacter == inputCharacters["."] and shiftKeyIsHeldDown() and commandModifierIsActive() then
			incrementChordInversionAction()
		end

	else

		if inputCharacter == inputCharacters[","] and optionModifierIsActive() then
			halveGridSize()
		end

		if inputCharacter == inputCharacters["."] and optionModifierIsActive() then
			doubleGridSize()
		end

		if inputCharacter == inputCharacters["<"] and optionModifierIsActive() then
			decrementOctaveAction()
		end

		if inputCharacter == inputCharacters[">"] and optionModifierIsActive() then
			incrementOctaveAction()
		end

		--

		if inputCharacter == inputCharacters[","] and commandModifierIsActive() then
			decrementChordTypeAction()
		end

		if inputCharacter == inputCharacters["."] and commandModifierIsActive() then
			incrementChordTypeAction()
		end

		if inputCharacter == inputCharacters["<"] and commandModifierIsActive() then
			decrementChordInversionAction()
		end

		if inputCharacter == inputCharacters[">"] and commandModifierIsActive() then
			incrementChordInversionAction()
		end
	end
end
local workingDirectory = reaper.GetResourcePath() .. "/Scripts/TK Scripts/Midi/TK_ChordGun"

Interface = {}
Interface.__index = Interface

local dockerXPadding = 0
local dockerYPadding = 0

function Interface:init(name)

  local self = {}
  setmetatable(self, Interface)

  self.name = name
  self.x = getInterfaceXPosition()
  self.y = getInterfaceYPosition()
  

  local dynamicBaseWidth = getDynamicBaseWidth()
  local minWidth = dynamicBaseWidth
  local minHeight = baseHeight
  

  if interfaceWidth > 50 then
    self.width = interfaceWidth
  else
    self.width = minWidth
  end
  
  if interfaceHeight > 50 then
    self.height = interfaceHeight
  else
    self.height = minHeight
  end
  
  self.lastWidth = self.width
  self.lastHeight = self.height

  self.elements = {}

  return self
end

function Interface:restartGui()
	self.elements = {}
	-- counts rebuilds: a dropdown chosen from after one rebuilds again (Dropdown:openMenu)
	cgUI.generation = (cgUI.generation or 0) + 1
	

	local dynamicBaseWidth = getDynamicBaseWidth()
	local minWidth = dynamicBaseWidth
	local minHeight = baseHeight
	

	self.width = gfx.w
	self.height = gfx.h
	
	self.lastWidth = self.width
	self.lastHeight = self.height
	self:startGui()
end

local function getDockerXPadding()

	if gfx.w <= gfx.w then
		return 0
	end

	return 0
end

function Interface:startGui()

	currentWidth = gfx.w
	dockerXPadding = getDockerXPadding()

	self:addMainWindow()
	self:addDocker()
	self:addTopFrame()
	self:addBottomFrame()	
end

function Interface:addMainWindow()

	gfx.clear = hexToNative(getThemeColor("background"))

	local dockState = 0

  if windowShouldBeDocked() then
    dockState = getDockState()
  end
  
	gfx.init(self.name, self.width, self.height, dockState, self.x, self.y)

  if alwaysOnTopEnabled and reaper.JS_Window_SetZOrder then
    local hwnd = reaper.JS_Window_Find(self.name, true)
    if hwnd then
      reaper.JS_Window_SetZOrder(hwnd, "TOPMOST")
    end
  end
end

function Interface:addDocker()

	local docker = Docker:new()
	table.insert(self.elements, docker)
end

function Interface:addChordButton(buttonText, x, y, width, height, scaleNoteIndex, chordTypeIndex, chordIsInScale)

	local chordButton = ChordButton:new(buttonText, x, y, width, height, scaleNoteIndex, chordTypeIndex, chordIsInScale)
	table.insert(self.elements, chordButton)
end

function Interface:addHeader(x, y, width, height, getTextCallback, scaleNoteIndex)

	local header = Header:new(x, y, width, height, getTextCallback, scaleNoteIndex)
	table.insert(self.elements, header)
end

function Interface:addFrame(x, y, width, height)

	local frame = Frame:new(x, y, width, height)
	table.insert(self.elements, frame)
end

function Interface:addLabel(x, y, width, height, getTextCallback, options)

  local label = Label:new(x, y, width, height, getTextCallback, options)
	table.insert(self.elements, label)
end

function Interface:addDropdown(x, y, width, height, options, defaultOptionIndex, onSelectionCallback)

	local dropdown = Dropdown:new(x, y, width, height, options, defaultOptionIndex, onSelectionCallback)
	table.insert(self.elements, dropdown)
end

function Interface:addSimpleButton(text, x, y, width, height, onClick, onRightClick, getTooltip, drawBorder, customColorFn, customTextColorFn)

	local button = SimpleButton:new(text, x, y, width, height, onClick, onRightClick, getTooltip, drawBorder, customColorFn, customTextColorFn)
	table.insert(self.elements, button)
end

function Interface:addToggleButton(text, x, y, width, height, getState, onToggle, onRightClick, getTooltip, drawBorder)

	local button = ToggleButton:new(text, x, y, width, height, getState, onToggle, onRightClick, getTooltip, drawBorder)
	table.insert(self.elements, button)
end

function Interface:addCycleButton(x, y, width, height, options, getCurrentIndex, onCycle, drawBorder)

	local button = CycleButton:new(x, y, width, height, options, getCurrentIndex, onCycle, drawBorder)
	table.insert(self.elements, button)
end

function Interface:addPiano(x, y, width, height, startingOctave, numOctaves)

	local piano = PianoKeyboard:new(x, y, width, height, startingOctave, numOctaves)
	table.insert(self.elements, piano)
	cgSound.piano = piano -- the sound check's card lies over it
end

function Interface:addChordInversionValueBox(x, y, width, height)

	local valueBox = ChordInversionValueBox:new(x, y, width, height)
	table.insert(self.elements, valueBox)
end

function Interface:addOctaveValueBox(x, y, width, height)

	local valueBox = OctaveValueBox:new(x, y, width, height)
	table.insert(self.elements, valueBox)
end

-- The sound check: ChordGun plays through REAPER's virtual MIDI keyboard, so
-- a click on a chord is silent until a track listens to it. Core tells of
-- every note it plays (cgNotePlayed); shortly after, the tracks are looked
-- at, and when none can sound a card over the piano says what is missing. It
-- goes when that is solved. Its X closes it until ChordGun starts again or the
-- sound has worked; gear menu "Sound check" turns it off for good.
cgSound = { on = reaper.GetExtState("TK_ChordGun_ImGui", "soundCheck") ~= "0", channel = 0 }

-- what keeps one track from sounding, as a list of things to do; empty = fine
function cgSoundTrackLacks(track, channel)
	local get = reaper.GetMediaTrackInfo_Value
	local todo, midi = {}, false
	if get(track, "I_RECARM") < 1 then todo[#todo + 1] = "Arm it for recording (its record button)." end
	local input = math.floor(get(track, "I_RECINPUT"))
	local all = "Input: MIDI > All MIDI Inputs > All Channels."
	if input < 0 or input & 4096 == 0 then
		todo[#todo + 1] = "Set its input to MIDI: " .. all
	else
		midi = true
		local device, only = (input >> 5) & 63, input & 31
		if device ~= 63 and device ~= 62 then
			-- 62 = the virtual keyboard, 63 = all inputs
			todo[#todo + 1] = "It listens to one MIDI device only. Choose " .. all
		elseif only ~= 0 and only ~= channel + 1 then
			todo[#todo + 1] = string.format("It listens to channel %d, the chords are on %d. Choose %s", only, channel + 1, all)
		end
	end
	if get(track, "I_RECMON") < 1 then todo[#todo + 1] = "Turn on record monitoring (the speaker button)." end
	if get(track, "B_MUTE") >= 1 then todo[#todo + 1] = "Unmute it." end
	-- no instrument: only when the notes cannot go anywhere else either
	if reaper.GetTrackNumSends(track, 0) == 0 and get(track, "I_MIDIHWOUT") < 0 and not reaper.GetParentTrack(track) then
		local found = false
		for i = 0, reaper.TrackFX_GetCount(track) - 1 do
			local _, name = reaper.TrackFX_GetFXName(track, i, "")
			if reaper.TrackFX_GetEnabled(track, i) and not reaper.TrackFX_GetOffline(track, i)
				and not tostring(name):find("ChordGun Sequencer", 1, true) then found = true break end
		end
		found = found or reaper.TrackFX_GetRecCount(track) > 0 -- an instrument among the input FX
		if not found then todo[#todo + 1] = "Put an instrument on it (its FX button)." end
	end
	return todo, midi
end

-- nil = a chord can sound; else a title and what to do. The track it is
-- about: the armed MIDI track that lacks least, else the selected track.
function cgSoundProblem(channel)
	local lines = {}
	if reaper.GetAudioDeviceInfo and not reaper.GetAudioDeviceInfo("MODE", "") then
		lines[1] = "REAPER's audio device is closed. Check " ..
			(CG_MACOS and "REAPER > Settings" or "Options > Preferences") .. " > Audio > Device."
	end
	local best, bestTodo, selected, selectedTodo
	for i = 0, reaper.CountTracks(0) - 1 do
		local track = reaper.GetTrack(0, i)
		local armed = reaper.GetMediaTrackInfo_Value(track, "I_RECARM") >= 1
		local isSelected = reaper.IsTrackSelected(track)
		if armed or (isSelected and not selected) then
			local todo, midi = cgSoundTrackLacks(track, channel)
			if #todo == 0 then best, bestTodo = track, todo break end
			if armed and midi and (not best or #todo < #bestTodo or (#todo == #bestTodo and isSelected)) then
				best, bestTodo = track, todo
			end
			if isSelected and not selected then selected, selectedTodo = track, todo end
		end
	end
	if not best then best, bestTodo = selected, selectedTodo end
	local title = "No sound?"
	if not best then
		lines[#lines + 1] = "Select a track with an instrument, arm it, turn on its monitoring and choose Input: MIDI > All MIDI Inputs > All Channels."
	elseif #bestTodo > 0 then
		local _, name = reaper.GetTrackName(best)
		local number = string.format("Track %d", reaper.GetMediaTrackInfo_Value(best, "IP_TRACKNUMBER"))
		if name and name ~= "" and name ~= number then number = number .. " (" .. name .. ")" end
		title = "No sound? " .. number .. " is not ready:"
		for _, line in ipairs(bestTodo) do lines[#lines + 1] = line end
	end
	if #lines == 0 then return nil end
	return { title = title, lines = lines }
end

function cgNotePlayed(channel)
	local sc = cgSound
	if not sc.on then return end
	sc.channel = channel
	if not sc.checkAt then sc.checkAt = math.max(reaper.time_precise() + 0.4, (sc.okAt or -10) + 2) end
end

function cgSoundTick()
	local sc = cgSound
	if not sc.checkAt then return end
	local now = reaper.time_precise()
	if now < sc.checkAt then return end
	local ok, problem = pcall(cgSoundProblem, sc.channel) -- a track may go while it is looked at
	sc.problem = ok and problem or nil
	if sc.problem then
		sc.checkAt = now + 0.5 -- keep looking until it is solved
	else
		sc.checkAt, sc.okAt, sc.closed, sc.rect = nil, now, false, nil
	end
end

-- before the elements: what lies under the card does not see the mouse
function cgSoundInput()
	cgSoundTick()
	local sc = cgSound
	local r = sc.rect
	if not r or not sc.problem or sc.closed then sc.rect = nil return end
	local mx, my = gfx.mouse_x, gfx.mouse_y
	if mx < r.x or mx > r.x + r.w or my < r.y or my > r.y + r.h then return end
	dropdownBlocksInput = true
	sc.overX = mx >= r.x + r.w - r.close and my <= r.y + r.close
	if mouseButtonIsNotPressedDown and gfx.mouse_cap & 1 == 1 then
		mouseButtonIsNotPressedDown = false
		if sc.overX then sc.closed, sc.rect, sc.checkAt, sc.problem = true, nil, nil, nil end
	end
end

-- words of str over as many lines as maxW needs
function cgUI.wrap(ctx, str, face, size, maxW)
	local out, line = {}, ""
	for word in str:gmatch("%S+") do
		local try = line == "" and word or (line .. " " .. word)
		if line ~= "" and cgUI.textSize(ctx, try, face, size) > maxW then
			out[#out + 1], line = line, word
		else
			line = try
		end
	end
	out[#out + 1] = line
	return out
end

-- over the piano, as wide as it, growing upwards
function drawSoundCard()
	local sc = cgSound
	local piano = sc.piano
	if not sc.problem or sc.closed or not piano then sc.rect = nil return end
	local overX = sc.overX and sc.rect ~= nil and dropdownBlocksInput
	local pad, close = s(10), s(24)
	cgUI.overlay(function(ctx, dl, ox, oy)
		local face, size = "Arial", math.max(10, fontSize(13))
		local bold = ImGui.FontFlags_Bold
		local maxW = piano.width - s(2) - pad * 2
		local _, lineH = cgUI.textSize(ctx, "Ag", face, size)
		lineH = lineH + s(3)
		local bullet = cgUI.textSize(ctx, "-  ", face, size)
		local rows = {}
		for _, str in ipairs(cgUI.wrap(ctx, sc.problem.title, face, size + 1, maxW - close)) do rows[#rows + 1] = { str, title = true } end
		for _, item in ipairs(sc.problem.lines) do
			for n, str in ipairs(cgUI.wrap(ctx, item, face, size, maxW - bullet)) do rows[#rows + 1] = { str, first = n == 1 } end
		end
		for _, str in ipairs(cgUI.wrap(ctx, "This goes away when it is solved. Gear menu > Sound check turns it off.", face, size, maxW)) do
			rows[#rows + 1] = { str, note = true }
		end
		local h = math.max(piano.height, #rows * lineH + pad * 2 - s(3))
		local y = math.max(0, piano.y + piano.height - h)
		sc.rect = { x = piano.x, y = y, w = piano.width, h = h, close = close }
		cgUI.slotPanel(dl, ox, oy, piano.x, y, piano.width, h)
		local x1, y1 = ox + piano.x, oy + y
		-- text dark or light after the card's own colour: readable in every theme
		local bg = cgUI.themeColor("slotArrowBg")
		local lum = (0.299 * (bg >> 24 & 255) + 0.587 * (bg >> 16 & 255) + 0.114 * (bg >> 8 & 255)) / 255
		local ink = lum > 0.5 and 0x14181C00 or 0xF2F2F200
		ImGui.DrawList_AddRect(dl, x1 + 1, y1 + 1, x1 + piano.width - s(2) - 1, y1 + h - 1, cgUI.themeColor("slotOutlineSelected"), s(5), ImGui.DrawFlags_None or 0, 2)
		local tx, ty = x1 + pad, y1 + pad
		for _, row in ipairs(rows) do
			if row.title then
				cgUI.drawText(ctx, dl, tx, ty, row[1], ink | 0xFF, face, size + 1, bold)
			elseif row.note then
				cgUI.drawText(ctx, dl, tx, ty, row[1], ink | 0xB0, face, size)
			else
				if row.first then cgUI.drawText(ctx, dl, tx, ty, "-", ink | 0xFF, face, size, bold) end
				cgUI.drawText(ctx, dl, tx + bullet, ty, row[1], ink | 0xFF, face, size)
			end
			ty = ty + lineH
		end
		local isz = s(14)
		cgUI.icon(dl, "close", x1 + piano.width - s(2) - close + (close - isz) / 2, y1 + (close - isz) / 2, isz,
			ink | (overX and 0xFF or 0xB0))
	end)
end

function Interface:updateElements()

  handleSlotDropdownInput()
  handleSlotVelocityInput()
  cgSoundInput()
  
  for _, element in pairs(self.elements) do
    element:update()
  end
	
	drawSlotSettingsDropdown()
	drawSlotVelocityDropdown()
	drawSoundCard()
	renderPendingTooltips()
	renderMidiLearnOverlay()
end


function Interface:update()

  processExternalMidiInput()
  handleMidiLearn()
  handleMidiTriggers()
  
  if syncPlayEnabled then
    local playState = reaper.GetPlayState()
    local isPlaying = (playState & 1) == 1
    
    if isPlaying and not progressionPlaying then
      startProgressionPlayback()
    elseif not isPlaying and progressionPlaying then
      stopProgressionPlayback()
    end
  end

	updateProgressionPlayback()

	self:updateElements()
	cgImGuiFrame()

	if not mouseButtonIsNotPressedDown and leftMouseButtonIsNotHeldDown() and (gfx.mouse_cap & 2 ~= 2) then
		mouseButtonIsNotPressedDown = true
	end

	if scaleTonicNote ~= getScaleTonicNote() then
		scaleTonicNote = getScaleTonicNote()
		updateScaleData()
		self:restartGui()
	end

	if scaleType ~= getScaleType() then
		scaleType = getScaleType()
		updateScaleData()
		self:restartGui()
	end

	if currentWidth ~= gfx.w then
		self:restartGui()
	end

	if guiShouldBeUpdated then
		
		self:restartGui()
		guiShouldBeUpdated = false
	end


  local currentDockState = gfx.dock(-1)
  if getDockState() ~= currentDockState then
    setDockState(currentDockState)
  end

	local _, xpos, ypos, _, _ = gfx.dock(-1,0,0,0,0)
	setInterfaceXPosition(xpos)
	setInterfaceYPosition(ypos)

end

local workingDirectory = reaper.GetResourcePath() .. "/Scripts/TK Scripts/Midi/TK_ChordGun"

local windowWidth = 775














local scaleLabelWidth = nil
local octaveLabelWidth = nil

local function getTopFrameContentLeft(xMargin)
  return math.max(s(2), xMargin - s(6))
end

local function getTopFrameContentRight(xMargin)
  return gfx.w - xMargin - s(2)
end


function Interface:addTopFrame()

	local keySelectionFrameHeight = s(25)
	self.keySelectionFrameHeight = keySelectionFrameHeight
	local xMargin = s(8)
	local yMargin = s(8)
	local xPadding = s(16)
	local yPadding = s(5)
	local horizontalMargin = s(8)
	local scaleTonicNoteWidth = s(50)
	local scaleSystemWidth = s(150)
	local scaleTypeWidth = s(150)
	local octaveValueBoxWidth = s(55)
	local syncButtonWidth = s(40) -- Width for the new Sync button

	self:addFrame(xMargin+dockerXPadding, yMargin, self.width - 2 * xMargin, keySelectionFrameHeight)
  self:addScaleLabel(xMargin, yMargin, xPadding, yPadding)
	self:addScaleTonicNoteDropdown(xMargin, yMargin, xPadding, yPadding, horizontalMargin, scaleTonicNoteWidth)
	
	self:addScaleSystemDropdown(xMargin, yMargin, xPadding, yPadding, horizontalMargin, scaleTonicNoteWidth, scaleSystemWidth)
	self:addScaleTypeDropdown(xMargin, yMargin, xPadding, yPadding, horizontalMargin, scaleTonicNoteWidth, scaleSystemWidth, scaleTypeWidth)

	-- Add Sync Button (Moved after Scale Type Dropdown)
	local contentLeft = getTopFrameContentLeft(xMargin)
	local spacingAfterLabel = math.max(s(2), horizontalMargin - s(8))
	local scaleTonicNoteXpos = contentLeft + scaleLabelWidth + spacingAfterLabel
	local scaleSystemXpos = scaleTonicNoteXpos + scaleTonicNoteWidth + horizontalMargin
	local scaleTypeXpos = scaleSystemXpos + scaleSystemWidth + horizontalMargin
	
	local syncButtonX = scaleTypeXpos + scaleTypeWidth + s(4)
	local syncButtonY = yMargin + s(3) -- as the dropdowns: the bar less s(3)
	local syncButtonHeight = s(25)-2*s(3)

	self:addSimpleButton("Sync", syncButtonX+dockerXPadding, syncButtonY, syncButtonWidth, syncButtonHeight, 
			function() syncWithMidiEditor() end, 
			nil, 
			function() return "Click: Sync ChordGun Tonic to MIDI Editor Key Snap" end, 
			true
	)
	self.elements[#self.elements].pillKind = "bar"

	-- Calculate effective width to shift subsequent labels (if any)
	local effectiveTypeWidth = scaleTypeWidth + syncButtonWidth + s(4)

	self:addScaleNotesTextLabel(xMargin, yMargin, xPadding, yPadding, horizontalMargin, scaleTonicNoteWidth, scaleSystemWidth, effectiveTypeWidth)
  self:addOctaveLabel(xMargin, yMargin, yPadding, octaveValueBoxWidth)
	self:addOctaveSelectorValueBox(yMargin, xMargin, xPadding, octaveValueBoxWidth)
  -- make-over labels: wider for "Root" / "Vel: Editor" (were s(55) / s(70))
  local inversionTopValueBoxWidth = s(66)
  self:addInversionTopLabel(xMargin, yMargin, yPadding, octaveValueBoxWidth, inversionTopValueBoxWidth)
  self:addInversionTopValueBox(xMargin, yMargin, octaveValueBoxWidth, inversionTopValueBoxWidth)
  local velocityTopButtonWidth = s(80)
  self:addVelocityTopButton(xMargin, yMargin, octaveValueBoxWidth, inversionTopValueBoxWidth, velocityTopButtonWidth)
end

local function topButtonWidth()
  return sx(75)
end

-- the second row (Hold ... Note length): fields and pills sy(20) high
local function topButtonHeight()
  return sy(20)
end

local function topButtonSpacing()
  return sx(1)
end

local function topButtonYPos(yMargin)
  return yMargin + sy(4)
end

local function topButtonXPos(xMargin, xPadding, index)
  return xMargin + xPadding + (topButtonWidth() + topButtonSpacing()) * index
end

function Interface:addHoldButton(xMargin, yMargin, xPadding)

  local buttonWidth = topButtonWidth()
  local buttonHeight = topButtonHeight()
  local buttonXpos = topButtonXPos(xMargin, xPadding, 0)
  local buttonYpos = topButtonYPos(yMargin)
	
	local getHoldState = function() return holdModeEnabled end
	local onToggle = function()
		holdModeEnabled = not holdModeEnabled
	end
	local getTooltip = function() return "Click: Toggle hold mode (notes continue after release)" end
	
  self:addToggleButton("Hold", buttonXpos+dockerXPadding, buttonYpos, buttonWidth, buttonHeight, getHoldState, onToggle, nil, getTooltip)
end

function Interface:addKillButton(xMargin, yMargin, xPadding)

  local buttonWidth = topButtonWidth()
  local buttonHeight = topButtonHeight()
  local buttonXpos = topButtonXPos(xMargin, xPadding, 1)
  local buttonYpos = topButtonYPos(yMargin)
	
	local onClick = function()
		stopAllNotesFromPlaying()
		currentlyHeldButton = nil
		lastPlayedChord = nil
	end
	local getTooltip = function() return "Click: Stop all playing notes" end
	
  self:addSimpleButton("Kill", buttonXpos+dockerXPadding, buttonYpos, buttonWidth, buttonHeight, onClick, nil, getTooltip)
end

-- opts (optional): { x, y, w, h, drawBorder } -- the place in the bottom
-- rows (make-over: Strum and Arp sit beside Bass / Drop / Lead)
function Interface:addStrumButton(xMargin, yMargin, xPadding, opts)

  local buttonWidth = topButtonWidth()
  local buttonHeight = topButtonHeight()
  local buttonXpos = topButtonXPos(xMargin, xPadding, 2)
  local buttonYpos = topButtonYPos(yMargin)
	
	local getStrumState = function() 
		return strumEnabled 
	end
	local onToggle = function()
		strumEnabled = not strumEnabled
    if strumEnabled then arpEnabled = false end
	end
	local onCtrlClick = function()
		local function chk(cond) return cond and "!" or "" end

		local delayPresets = {20, 40, 60, 80, 120, 160, 240}
		local rampPresets = {0, 10, 20, 30, 40, 50, 60}

		local parts = {}
		parts[#parts+1] = ">Speed Mode"
		parts[#parts+1] = chk(strumSpeedMode == "ms") .. "ms (fixed time)"
		parts[#parts+1] = "<" .. chk(strumSpeedMode == "grid") .. "grid (musical)"

		parts[#parts+1] = ">Delay (ms): " .. tostring(strumDelayMs)
		for i, v in ipairs(delayPresets) do
			parts[#parts+1] = chk(strumDelayMs == v) .. tostring(v) .. " ms"
		end
		parts[#parts+1] = "<Custom..."

		parts[#parts+1] = ">Grid"
		local grids = {"1/8", "1/16", "1/32", "1/64"}
		for i, g in ipairs(grids) do
			local prefix = (i == #grids) and "<" or ""
			parts[#parts+1] = prefix .. chk(strumGrid == g) .. g
		end

		parts[#parts+1] = ">Velocity Curve"
		parts[#parts+1] = chk(strumVelocityCurve == "off") .. "Off"
		parts[#parts+1] = chk(strumVelocityCurve == "up") .. "Up (soft -> loud)"
		parts[#parts+1] = chk(strumVelocityCurve == "down") .. "Down (loud -> soft)"
		parts[#parts+1] = chk(strumVelocityCurve == "v") .. "V (soft in middle)"
		parts[#parts+1] = "<" .. chk(strumVelocityCurve == "^") .. "^ (loud in middle)"

		parts[#parts+1] = ">Ramp Amount: " .. tostring(strumVelocityAmount)
		for i, v in ipairs(rampPresets) do
			parts[#parts+1] = chk(strumVelocityAmount == v) .. tostring(v)
		end
		parts[#parts+1] = "<Custom..."

		local menuStr = table.concat(parts, "|")

		gfx.x, gfx.y = gfx.mouse_x, gfx.mouse_y
		cgOpenMenu(menuStr, function(ret)
			if ret == 0 then return end

			local idx = ret
			if idx == 1 then strumSpeedMode = "ms"; return end
			if idx == 2 then strumSpeedMode = "grid"; return end
			idx = idx - 2

			local nDelay = #delayPresets + 1
			if idx <= nDelay then
				if idx == nDelay then
					local r2, s = reaper.GetUserInputs("Strum Delay", 1, "Delay (ms) [10-500]:,extrawidth=100", tostring(strumDelayMs))
					if r2 then
						local v = tonumber(s)
						if v and v >= 10 and v <= 500 then strumDelayMs = v end
					end
				else
					strumDelayMs = delayPresets[idx]
				end
				return
			end
			idx = idx - nDelay

			if idx <= #grids then
				strumGrid = grids[idx]
				return
			end
			idx = idx - #grids

			if idx == 1 then strumVelocityCurve = "off"; return end
			if idx == 2 then strumVelocityCurve = "up"; return end
			if idx == 3 then strumVelocityCurve = "down"; return end
			if idx == 4 then strumVelocityCurve = "v"; return end
			if idx == 5 then strumVelocityCurve = "^"; return end
			idx = idx - 5

			local nRamp = #rampPresets + 1
			if idx <= nRamp then
				if idx == nRamp then
					local r2, s = reaper.GetUserInputs("Ramp Amount", 1, "Amount (0-60):,extrawidth=100", tostring(strumVelocityAmount))
					if r2 then
						local v = tonumber(s)
						if v and v >= 0 and v <= 60 then strumVelocityAmount = v end
					end
				else
					strumVelocityAmount = rampPresets[idx]
				end
			end
		end)
	end
	local getTooltip = function() return "Click: Toggle strum mode | Right-Click: Strum Settings" end
	
  opts = opts or {}
  self:addToggleButton("Strum", opts.x or (buttonXpos+dockerXPadding), opts.y or buttonYpos, opts.w or buttonWidth, opts.h or buttonHeight, getStrumState, onToggle, onCtrlClick, getTooltip, opts.drawBorder)
end

function Interface:addArpButton(xMargin, yMargin, xPadding, opts)

  local buttonWidth = topButtonWidth()
  local buttonHeight = topButtonHeight()
  local buttonXpos = topButtonXPos(xMargin, xPadding, 3)
  local buttonYpos = topButtonYPos(yMargin)
	
	local getArpState = function() 
		return arpEnabled 
	end
	local onToggle = function()
		arpEnabled = not arpEnabled
    if arpEnabled then strumEnabled = false end
	end
	local onRightClick = function()
    if ctrlModifierIsHeldDown() then
      local menu = "#Arp Speed|"
      menu = menu .. (arpSpeedMode == "grid" and arpGrid == "1/4" and "!" or "") .. "1/4|"
      menu = menu .. (arpSpeedMode == "grid" and arpGrid == "1/8" and "!" or "") .. "1/8|"
      menu = menu .. (arpSpeedMode == "grid" and arpGrid == "1/16" and "!" or "") .. "1/16|"
      menu = menu .. (arpSpeedMode == "grid" and arpGrid == "1/32" and "!" or "") .. "1/32|"
      menu = menu .. (arpSpeedMode == "grid" and arpGrid == "1/64" and "!" or "") .. "1/64|"
      menu = menu .. (arpSpeedMode == "ms" and "!" or "") .. "Custom (" .. arpSpeedMs .. "ms)..."
      
      gfx.x, gfx.y = gfx.mouse_x, gfx.mouse_y
      cgOpenMenu(menu, function(selection)
        if selection > 1 then
          if selection == 2 then arpSpeedMode = "grid"; arpGrid = "1/4"
          elseif selection == 3 then arpSpeedMode = "grid"; arpGrid = "1/8"
          elseif selection == 4 then arpSpeedMode = "grid"; arpGrid = "1/16"
          elseif selection == 5 then arpSpeedMode = "grid"; arpGrid = "1/32"
          elseif selection == 6 then arpSpeedMode = "grid"; arpGrid = "1/64"
          elseif selection == 7 then
            local retval, userInput = reaper.GetUserInputs("Arp Speed", 1, "Speed (ms):,extrawidth=100", tostring(arpSpeedMs))
            if retval then
              local newSpeed = tonumber(userInput)
              if newSpeed and newSpeed >= 10 and newSpeed <= 2000 then
                arpSpeedMs = newSpeed
                arpSpeedMode = "ms"
              end
            end
          end
        end
      end)
    else
      local menu = "#Arp Mode|"
      menu = menu .. (arpMode == 1 and "!" or "") .. "Up|"
      menu = menu .. (arpMode == 2 and "!" or "") .. "Down|"
      menu = menu .. (arpMode == 3 and "!" or "") .. "Up/Down|"
      menu = menu .. (arpMode == 5 and "!" or "") .. "Down/Up|"
      menu = menu .. (arpMode == 4 and "!" or "") .. "Random"
      
      gfx.x, gfx.y = gfx.mouse_x, gfx.mouse_y
      cgOpenMenu(menu, function(selection)
        if selection > 1 then
          if selection == 2 then arpMode = 1
          elseif selection == 3 then arpMode = 2
          elseif selection == 4 then arpMode = 3
          elseif selection == 5 then arpMode = 5
          elseif selection == 6 then arpMode = 4
          end
        end
      end)
    end
	end
	local getTooltip = function() return "Click: Toggle Arp | R-Click: Mode | Ctrl+Click: Speed" end
	
  opts = opts or {}
  self:addToggleButton("Arp", opts.x or (buttonXpos+dockerXPadding), opts.y or buttonYpos, opts.w or buttonWidth, opts.h or buttonHeight, getArpState, onToggle, onRightClick, getTooltip, opts.drawBorder)
end

function Interface:addVoiceLeadingButton(xMargin, yMargin, xPadding)

  local buttonWidth = topButtonWidth()
  local buttonHeight = topButtonHeight()
  local buttonXpos = topButtonXPos(xMargin, xPadding, 4)
  local buttonYpos = topButtonYPos(yMargin)
  
  local getState = function() return voiceLeadingEnabled end
  local onToggle = function()
    voiceLeadingEnabled = not voiceLeadingEnabled
    if not voiceLeadingEnabled then lastPlayedNotes = {} end
  end
  local onRightClick = function()
    local checkAvg = voiceLeadingMode == 1 and "!" or ""
    local checkBass = voiceLeadingMode == 2 and "!" or ""
    
    local menu = "#Voice Leading Mode|" .. checkAvg .. "Average (Smooth)|" .. checkBass .. "Bass (Escalator)"
    
    gfx.x, gfx.y = gfx.mouse_x, gfx.mouse_y
    cgOpenMenu(menu, function(selection)
    
      if selection == 2 then voiceLeadingMode = 1
      elseif selection == 3 then voiceLeadingMode = 2
      end
    end)
  end
  local getTooltip = function()
    local modeName = voiceLeadingMode == 1 and "Average" or "Bass (Escalator)"
    return "Voice Leading [" .. modeName .. "]\nClick: Toggle | Right-Click: Mode"
  end
  
  self:addToggleButton("Lead", buttonXpos+dockerXPadding, buttonYpos, buttonWidth, buttonHeight, getState, onToggle, onRightClick, getTooltip)
end

function Interface:addScaleFilterButton(xMargin, yMargin, xPadding, opts)

  opts = opts or {}
  local buttonWidth = opts.width or topButtonWidth()
  local buttonHeight = opts.height or topButtonHeight()
  local buttonXpos
  local buttonYpos

  if opts.x and opts.y then
    buttonXpos = opts.x
    buttonYpos = opts.y
  else
    buttonXpos = topButtonXPos(xMargin, xPadding, 4)
    buttonYpos = topButtonYPos(yMargin)
  end

  -- make-over labels: say what is off or on (Core's text stays Classic's)
  local getText = function()
    if scaleFilterMode == 0 then return "Filter: Off" end
    if scaleFilterMode == 1 then return "Filter: On" end
    return "Remap"
  end

  -- make-over: one filter pill; the JSFX follows the mode (cgFilterClick)
  local onClick = function()
    cgFilterClick()
  end

  local getTooltip = function()
    local tip = "Scale filter for what you play\nClick: Cycle (Filter: Off → Filter: On → Remap) | Right-Click: Menu\nFilter: On blocks notes outside the scale\nRemap: maps white keys to scale notes\nOn / Remap add the TK Scale Filter JSFX to the selected track's Input FX;\nOff removes it again (kept while MIDI Trigger is on, which needs it)"
    if cgScaleFilterInactive() then
      tip = "Not working on this track: it has no TK Scale Filter\nClick: add it here (the filter stays as it is)\n\n" .. tip
    end
    return tip
  end

  local applyDocker = opts.applyDockerPadding ~= false
  local finalX = buttonXpos + (applyDocker and dockerXPadding or 0)
  self:addSimpleButton(getText, finalX, buttonYpos, buttonWidth, buttonHeight, onClick, cgFilterMenu, getTooltip, opts.drawBorder)

  -- make-over (user's ask): Filter: On / Remap on a track without the JSFX
  -- does nothing there - the text is dimmed and struck through
  local btn = self.elements[#self.elements]
  local function dimHex()
    local text = getThemeColor("pillText") or getThemeColor("topButtonText") or "CCCCCC"
    local bg = getThemeColor("pill") or getThemeColor("bottomButtonBg") or "333333"
    return cgMixHex(text, bg, 0.55)
  end
  btn.customTextColorFn = function() if cgScaleFilterInactive() then return dimHex() end end
  btn.draw = function(b, ctx, dl, x, y, hovered, held)
    SimpleButton.draw(b, ctx, dl, x, y, hovered, held)
    if not cgScaleFilterInactive() then return end
    local tw = math.min((cgUI.textSize(ctx, tostring(b.getText()))), b.width - s(6))
    local cy = math.floor(y + b.height / 2) + 0.5
    ImGui.DrawList_AddLine(dl, x + (b.width - tw) / 2, cy, x + (b.width + tw) / 2, cy, cgUI.color(dimHex()), 1)
  end
end

-- the scale filter is on (Filter: On / Remap) but the selected track has no
-- TK Scale Filter in its Input FX (or no track is selected)
function cgScaleFilterInactive()
  return scaleFilterMode ~= 0 and #cgScaleFilterFx(reaper.GetSelectedTrack(0, 0)) == 0
end

function Interface:addNoteLengthControl(xPos, yPos, options)

  options = options or {}
  local showLabel = options.showLabel ~= false
  local customWidth = options.buttonWidth

  local labelText = options.labelText or "Note length:"
  local labelWidth = showLabel and (options.labelWidth or sx(75)) or 0
  local buttonWidth = customWidth or sx(115)
  local buttonHeight = topButtonHeight()
  local spacing = showLabel and sx(4) or 0

  if showLabel then
    local labelX = xPos + dockerXPadding
    self:addLabel(labelX, yPos, labelWidth, buttonHeight, function() return labelText end, {align = "left"})
  end

  local buttonX = xPos + labelWidth + spacing + dockerXPadding
  self:addDropdown(
    buttonX,
    yPos,
    buttonWidth,
    buttonHeight,
    noteLengthLabels,
    getNoteLengthIndex(),
    function(newIndex)
      setNoteLengthIndex(newIndex)
    end
  )
end

function Interface:addFifthWheelButton(xMargin, yMargin, xPadding)

  local buttonWidth = topButtonWidth()
  local buttonHeight = topButtonHeight()
  local buttonXpos = topButtonXPos(xMargin, xPadding, 4)
  local buttonYpos = topButtonYPos(yMargin)
	
	local getCircleState = function() return fifthWheelWindowOpen end
	local onToggle = function()
		if fifthWheelWindowOpen then
			cgFifths.close()
		else
			showFifthWheel()
		end
	end
	local getTooltip = function() return "Toggle Circle of Fifths\n\nVisual guide to key relationships\nClick any note to change tonic" end
	
  self:addToggleButton("Circle", buttonXpos+dockerXPadding, buttonYpos, buttonWidth, buttonHeight, getCircleState, onToggle, nil, getTooltip)
end

function Interface:addFontButton(xMargin, yMargin, xPadding, rowIndex, colIndex)
  rowIndex = rowIndex or 0
  colIndex = colIndex or 5

  local buttonWidth = topButtonWidth()
  local buttonHeight = topButtonHeight()
  local buttonXpos = topButtonXPos(xMargin, xPadding, colIndex)
  local buttonYpos = topButtonYPos(yMargin) + (rowIndex * (buttonHeight + sy(4)))
	
	local getMonoState = function() return cgUI.useMono() end
  
	local onToggle = function()
    cgUI.toggleMono()

    guiShouldBeUpdated = true
	end
  
	local getTooltip = function() return "Toggle Monospace Font\n\nSwitch between Arial and Fixed-Width font\n(Better for alignment/tables)" end
	
  self:addToggleButton("Mono", buttonXpos+dockerXPadding, buttonYpos, buttonWidth, buttonHeight, getMonoState, onToggle, nil, getTooltip)
end

function Interface:addRemapButton(xMargin, yMargin, xPadding, rowIndex, colIndex)
  local buttonWidth = topButtonWidth()
  local buttonHeight = topButtonHeight()
  local buttonXpos = topButtonXPos(xMargin, xPadding, colIndex)
  local buttonYpos = topButtonYPos(yMargin) + (rowIndex * (buttonHeight + sy(4)))

  local getRemapState = function() 

    return scaleFilterMode == 2 
  end
  
  local onToggle = function()
    if scaleFilterMode == 2 then
      scaleFilterMode = 0
    else
      scaleFilterMode = 2
    end
    reaper.gmem_write(0, scaleFilterMode)
    reaper.SetExtState("TK_ChordGun", "scaleFilterMode", tostring(scaleFilterMode), true)
  end
  
  local getTooltip = function() return "Toggle Remap Mode\n\nMaps white keys to scale notes.\n(Requires TK Scale Filter JSFX)" end
  
  self:addToggleButton("Remap", buttonXpos+dockerXPadding, buttonYpos, buttonWidth, buttonHeight, getRemapState, onToggle, nil, getTooltip)
end

function Interface:addSetupButton(xMargin, yMargin, xPadding, rowIndex, colIndex)
  local buttonWidth = topButtonWidth()
  local buttonHeight = topButtonHeight()
  local buttonXpos = topButtonXPos(xMargin, xPadding, colIndex)
  local buttonYpos = topButtonYPos(yMargin) + (rowIndex * (buttonHeight + sy(4)))

  local onClick = function()
      local track = reaper.GetSelectedTrack(0, 0)
      if not track then
          reaper.ShowMessageBox("Please select a track first!", "No Track Selected", 0)
          return
      end
      

      local inputFxCount = reaper.TrackFX_GetRecCount(track)
      for i = 0, inputFxCount - 1 do
          local retval, fxName = reaper.TrackFX_GetFXName(track, i + 0x1000000, "")
          if fxName and fxName:match("TK Scale Filter") then
              reaper.ShowMessageBox("TK Scale Filter is already on this track's Input FX!", "Already Setup", 0)
              return
          end
      end
      

      local fxIndex = addScaleFilterToInputFX(track)
      if fxIndex >= 0 then
          reaper.ShowMessageBox(
              "TK Scale Filter added to Input FX successfully!\n\n" ..
              "The filter/remap modes will now work with your MIDI input.",
              "Setup Complete",
              0
          )
      else
          reaper.ShowMessageBox(
              "Could not add TK Scale Filter.\n\n" ..
              "Make sure 'TK_Scale_Filter.jsfx' is in your REAPER Effects folder.",
              "Setup Failed",
              0
          )
      end
  end
  
  local getTooltip = function()
      return "Click: Add TK Scale Filter to selected track's Input FX\n\n" ..
             "Yellow text indicates JSFX is active on current track."
  end
  
  -- Custom color function to check for JSFX presence
  local customColorFn = function()
      local track = reaper.GetSelectedTrack(0, 0)
      if track then
          local inputFxCount = reaper.TrackFX_GetRecCount(track)
          for i = 0, inputFxCount - 1 do
              local retval, fxName = reaper.TrackFX_GetFXName(track, i + 0x1000000, "")
              if fxName and fxName:match("TK Scale Filter") then
                  return "FFD700" -- Gold/Yellow
              end
          end
      end
      return nil -- Default color
  end
  
  self:addSimpleButton("Filter FX", buttonXpos+dockerXPadding, buttonYpos, buttonWidth, buttonHeight, onClick, nil, getTooltip, nil, customColorFn)
end

function Interface:addPianoKeyboard(xMargin, yMargin, xPadding, yPadding, headerHeight)

	local pianoWidth = self.width - 2 * xMargin - 2 * xPadding
	local pianoHeight = sy(70)
	local pianoXpos = xMargin + xPadding
	


	local buttonHeight = cgChordRowHeight()
	local innerSpacing = sx(2)
	local numChordButtons = maxVisibleRows
	local pianoYpos = yMargin + yPadding + headerHeight + (numChordButtons * buttonHeight) + (numChordButtons * innerSpacing) - sy(3) + sy(6)
	



	local currentOctave = getOctave()
	local startNote = (currentOctave - 1) * 12
	
	self:addPiano(pianoXpos+dockerXPadding, pianoYpos, pianoWidth, pianoHeight, startNote, 3)
end

-- The 8 | 16 switch: a narrow strip right of the slots, 8 above 16, the one
-- in use lit.
function cgSlotSwitchWidth() return sx(22) end
function cgAddSlotSwitch(iface, x, y, w, h)
	local gap = s(2)
	local half = math.floor((h - gap) / 2)
	for n, label in ipairs({ "8", "16" }) do
		iface:addSimpleButton(label, x, y + (n - 1) * (half + gap), w, half, function() cgSetSlotRows(n) end, nil,
			function()
				if n == 1 then return "8 slots" .. (cgSlotRows == 2 and " (the chords in 9-16 are kept, but not played)" or "") end
				return "16 slots, in two rows" .. (cgSlotRows == 1 and " (the chord grid shows 10 rows then: scroll for the rest)" or "")
			end, true)
		local btn = iface.elements[#iface.elements]
		btn.draw = function(self, ctx, dl, bx, by, hovered, held)
			local col = cgUI.pill(ctx, dl, bx, by, self.width, self.height, hovered, held, cgSlotRows == n, "bottom")
			local face, size, flags = cgUI.defaultFont()
			local tw, th = cgUI.textSize(ctx, label, face, size, flags)
			while size > 8 and tw > self.width - s(4) do
				size = size - 1
				tw, th = cgUI.textSize(ctx, label, face, size, flags)
			end
			cgUI.drawText(ctx, dl, bx + (self.width - tw) / 2, by + (self.height - th) / 2, label, col, face, size, flags)
		end
	end
end

function Interface:addProgressionSlots(xMargin, yMargin, xPadding, yPadding, headerHeight)

	local slotWidth = self.width - 2 * xMargin - 2 * xPadding
  local slotHeight = cgSlotHeight()
	local slotXpos = xMargin + xPadding
	

	local buttonHeight = cgChordRowHeight()
	local innerSpacing = sx(2)
	local numChordButtons = maxVisibleRows
	local pianoHeight = sy(70)
	local pianoYpos = yMargin + yPadding + headerHeight + (numChordButtons * buttonHeight) + (numChordButtons * innerSpacing) - sy(3) + sy(6)
	local slotYpos = pianoYpos + pianoHeight + sy(8)
	
	local switchW = cgSlotSwitchWidth()
	local slots = ProgressionSlots:new(slotXpos + dockerXPadding, slotYpos, slotWidth - switchW, slotHeight)
	table.insert(self.elements, slots)
	if switchW > 0 then
		cgAddSlotSwitch(self, slotXpos + dockerXPadding + slotWidth - switchW + s(2), slotYpos, switchW - s(2), slotHeight)
	end
end

function Interface:addProgressionControls(xMargin, yMargin, xPadding, yPadding, headerHeight)

	local buttonWidth = sx(80)
	local buttonHeight = sy(28)
	local buttonXpos = xMargin + xPadding
  local buttonSpacing = sx(2)
	

	local buttonHeightChord = cgChordRowHeight()
	local innerSpacing = sx(2)
	local numChordButtons = maxVisibleRows
	local pianoHeight = sy(70)
  local slotHeight = cgSlotHeight()
	local pianoYpos = yMargin + yPadding + headerHeight + (numChordButtons * buttonHeightChord) + (numChordButtons * innerSpacing) - sy(3) + sy(6)
	local slotYpos = pianoYpos + pianoHeight + sy(8)
	local buttonYpos = slotYpos + slotHeight + sy(6)
	

  self:addSimpleButton(
    "Play",
		buttonXpos + dockerXPadding,
		buttonYpos,
		buttonWidth,
		buttonHeight,
		function() 
      if syncPlayEnabled then
        reaper.Main_OnCommand(1007, 0) -- Transport: Play
      else
        startProgressionPlayback() 
      end
    end,
		function()
      -- Both entries answer the same question -- how playback behaves -- so
      -- they belong together on the button that starts it.
      local tightEnabled = getTightEngineEnabled()
      local tightLabel = "Tight Timing (JSFX Engine)"
      if tightEnabled and not seqEngineIsAlive() then
        tightLabel = tightLabel .. " - engine not running"
      end

      gfx.x, gfx.y = gfx.mouse_x, gfx.mouse_y
      cgOpenMenu(
        (syncPlayEnabled and "!" or "") .. "Sync Play (follow transport)|" ..
        (tightEnabled and "!" or "") .. tightLabel, function(selection)

        if selection == 1 then
          syncPlayEnabled = not syncPlayEnabled
          guiShouldBeUpdated = true
        elseif selection == 2 then
          local enable = not tightEnabled
          setTightEngineEnabled(enable)
          if progressionPlaying then
            stopProgressionPlayback()
          end
          if enable then
            seqEnsureEngine()
          elseif seqTrackIsValid(seqEngineTrack) then
            seqReleaseEngine(seqEngineTrack)
            seqEngineTrack = nil
          end
          guiShouldBeUpdated = true
        end
      end)
    end,
		function()
      local sync = syncPlayEnabled and "ON" or "OFF"
      local tight = getTightEngineEnabled() and "ON" or "OFF"
      return "Click: Start progression playback\nRight-Click: Sync Play (" .. sync .. ") and Tight Timing (" .. tight .. ")"
    end,
    true,
    -- The engine can be switched on and still not be running -- no track
    -- selected, FX bypassed, JSFX missing -- and that is exactly the case worth
    -- seeing at a glance, so it gets its own colour rather than a silent lie.
    function()
      local tightEnabled = getTightEngineEnabled()
      if tightEnabled and not seqEngineIsAlive() then return "CC6633" end
      if tightEnabled and syncPlayEnabled then return "33CCCC" end
      if tightEnabled then return "33CC66" end
      if syncPlayEnabled then return "3399FF" end
      return nil
    end
	)
	

  self:addSimpleButton(
    "Stop",
    buttonXpos + dockerXPadding + buttonWidth + buttonSpacing,
		buttonYpos,
		buttonWidth,
		buttonHeight,
		function() 
      if syncPlayEnabled then
        reaper.Main_OnCommand(1016, 0) -- Transport: Stop
      else
        stopProgressionPlayback() 
      end
    end,
		nil,
		function() return "Click: Stop progression playback" end,
    true
	)
	

  self:addSimpleButton(
    "Clear",
    buttonXpos + dockerXPadding + (buttonWidth + buttonSpacing) * 2,
		buttonYpos,
		buttonWidth,
		buttonHeight,
		function() clearChordProgression() end,
		nil,
		function() return "Click: Clear all slots in progression" end,
    true
	)


  self:addSimpleButton(
    "Save",
    buttonXpos + dockerXPadding + (buttonWidth + buttonSpacing) * 3,
		buttonYpos,
		buttonWidth,
		buttonHeight,
		function() saveProgressionPreset() end,
		nil,
		function() return "Click: Save progression as preset" end,
    true
	)
	

  self:addSimpleButton(
    "Load",
    buttonXpos + dockerXPadding + (buttonWidth + buttonSpacing) * 4,
		buttonYpos,
		buttonWidth,
		buttonHeight,
		function() showLoadPresetMenu() end,
		function() showTemplatesMenu() end,
		function() return "Click: Load preset | Right-Click: Progression Templates" end,
    true
	)
	

  local insertInlineX = buttonXpos + dockerXPadding + (buttonWidth + buttonSpacing) * 5
  

  local onInsertRightClick = function()
    local menu = "Export to Chord Track (Text Items)|Export to Project Regions"
    gfx.x, gfx.y = gfx.mouse_x, gfx.mouse_y
    cgOpenMenu(menu, function(selection)
    
      if selection == 1 then
        exportProgressionToTrack()
      elseif selection == 2 then
        exportProgressionToMarkers()
      end
    end)
  end

  self:addSimpleButton(
    "Insert",
    insertInlineX,
    buttonYpos,
    buttonWidth,
    buttonHeight,
    function() insertProgressionToMIDI() end,
    onInsertRightClick,
    function() return "Click: Insert MIDI | Right-Click: Export as Text Items or Markers" end,
    true
	)
	


  local totalWidth = self.width - 2 * xMargin - 2 * xPadding
  -- the right-side group: [Import] [Undo/Key down] [Redo/Key up], at the
  -- right edge (the scroll arrows that stood there moved to the grid)
  local col3X = buttonXpos + dockerXPadding + totalWidth - buttonWidth
  local col2X = col3X - buttonSpacing - buttonWidth
  local col1X = col2X - buttonSpacing - buttonWidth
  
  -- the Rhythm card sits between Insert/Melody and the display
  local rhythmCardX = insertInlineX + buttonWidth + buttonSpacing
  local chordDisplayX = rhythmCardX + buttonWidth + buttonSpacing
  local chordDisplayHeight = (buttonHeight * 2) + s(1)
  -- make-over: a big dice beside the display, as high as the display
  local bigDiceSize = chordDisplayHeight
  local chordDisplayWidth = col1X - buttonSpacing - chordDisplayX - bigDiceSize - buttonSpacing
  
  local ChordDisplay = {}
  ChordDisplay.x = chordDisplayX
  ChordDisplay.y = buttonYpos
  ChordDisplay.width = chordDisplayWidth
  ChordDisplay.height = chordDisplayHeight
  
  -- Drawn with ImGui. Everything that asks REAPER or the core runs here, in
  -- Classic's order; only measuring and drawing run in the ImGui callback.
  ChordDisplay.update = function(self)
    local x, y, w, h = self.x, self.y, self.width, self.height
    local d = { tint = currentlyPlayingChord and not isCurrentlyPlayingChordVisible() }

    local track = reaper.GetSelectedTrack(0, 0)
    if track then
        local retval, name = reaper.GetTrackName(track)
        if #name > 10 then name = name:sub(1, 10) .. ".." end
        local number = reaper.GetMediaTrackInfo_Value(track, "IP_TRACKNUMBER")
        d.trackInfo = string.format("%d: %s", number, name)
    end

    if currentTriggerPreset and midiTriggerEnabled then
        d.preset = currentTriggerPreset
    end

    if recognizedChord and recognizedChord ~= "" then
      local isInScale = false
      if currentlyPlayingChord then
        isInScale = isCurrentlyPlayingChordInScale()
      elseif scalePattern and #recognizedChord > 0 then
        local rootStr = recognizedChord:match("^([A-G][#b]?)")
        if rootStr then
          local noteNames = {"C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"}
          local flatNames = {"C", "Db", "D", "Eb", "E", "F", "Gb", "G", "Ab", "A", "Bb", "B"}
          for i, name in ipairs(noteNames) do
            if name == rootStr or flatNames[i] == rootStr then
              isInScale = scalePattern[i] or false
              break
            end
          end
        end
      end
      d.chordKey = isInScale and "chordDisplayRecognized" or "chordDisplayRecognizedOutOfScale"

      local activeNotesList = getActiveExternalNotes()
      if activeNotesList and #activeNotesList > 0 then
          local lowest = activeNotesList[1]
          for i = 2, #activeNotesList do
              if activeNotesList[i] < lowest then lowest = activeNotesList[i] end
          end
          d.octText = "Oct: " .. (math.floor(lowest / 12) - 1)
      end

      d.chord = recognizedChord
      if currentlyPlayingChord then
        local playingChordName = getCurrentlyPlayingChordDisplayName()
        if playingChordName then d.chord = playingChordName end
      end
    end

    -- nothing sounds: the last chosen chord, dimmed, its notes (and the
    -- octave shift of the inversion) small underneath
    if not d.chord then
      local rest = cgRestChord()
      if rest then
        d.chord = rest.name
        d.chordKey = "chordDisplayText"
        d.chordAlpha = 0.45
        local line = rest.notes
        if rest.octave ~= "" then line = line .. "   " .. rest.octave end
        if line ~= "" then d.octText = line end
      end
    end

    local small, octSize, bigSize = s(12), s(18), fontSize(28)
    local pad4, pad6, pad2x, pad2y = sx(4), sy(6), sy(2), sy(2)
    local diceOffset, wMargin, hMargin = sy(16) + sx(16), s(10), sy(4)
    local trackX = sx(4)

    cgUI.place(self, function(_, ctx, dl)
      local ox, oy = ImGui.GetCursorScreenPos(ctx)
      local bx, by = ox - x, oy - y   -- window origin on screen
      -- make-over: a rounded field (Studio: field fill, pill border), the
      -- track / preset line dimmed; the orange tint as before, rounded too
      local x1, y1 = bx + x, by + y
      local r = math.max(2, math.min(math.floor(h / 2), s(5)))
      ImGui.DrawList_AddRectFilled(dl, x1, y1, x1 + w, y1 + h, cgUI.themeColor("chordDisplayBg"), r)
      if d.tint then ImGui.DrawList_AddRectFilled(dl, x1, y1, x1 + w, y1 + h, cgUI.rgb(1, 0.5, 0, 0.3), r) end
      local bd = getThemeColor("pill") and cgUI.themeColor("pillBorder") or cgUI.themeColor("dropdownOutline")
      ImGui.DrawList_AddRect(dl, x1 + 0.5, y1 + 0.5, x1 + w - 0.5, y1 + h - 0.5, bd, r, ImGui.DrawFlags_None or 0, 1)

      local textCol = cgUI.themeColor("chordDisplayText", 0.6)
      if d.trackInfo then
        cgUI.drawText(ctx, dl, bx + x + trackX, by + y + pad2y, d.trackInfo, textCol, "Arial", small)
      end
      if d.preset then
        -- the display is narrower since the Rhythm card: the preset name is
        -- cut ("..") where it would run into the track name
        local room = w - diceOffset - trackX - s(8)
        if d.trackInfo then room = room - cgUI.textSize(ctx, d.trackInfo, "Arial", small) end
        local name = d.preset
        local pw = cgUI.textSize(ctx, name, "Arial", small)
        while pw > room and #name > 1 do
          name = d.preset:sub(1, #name - 1)
          pw = cgUI.textSize(ctx, name .. "..", "Arial", small)
          if pw <= room then name = name .. ".." break end
        end
        pw = cgUI.textSize(ctx, name, "Arial", small)
        if pw <= room then
          cgUI.drawText(ctx, dl, bx + x + w - pw - diceOffset, by + y + pad2y, name, textCol, "Arial", small)
        end
      end

      if d.chord then
        local col = cgUI.themeColor(d.chordKey, d.chordAlpha)
        local octReserve = 0
        if d.octText then
          local _, octH = cgUI.textSize(ctx, "Oct: 0", "Arial", octSize)
          octReserve = octH + pad6
        end
        -- shrink the bold name until it fits, as Classic does
        local size = bigSize
        local tw, th = cgUI.textSize(ctx, d.chord, "Arial", size, ImGui.FontFlags_Bold)
        local maxTextH = h - octReserve - hMargin
        while (tw > w - wMargin or th > maxTextH) and size > 10 do
          size = size - 2
          tw, th = cgUI.textSize(ctx, d.chord, "Arial", size, ImGui.FontFlags_Bold)
        end
        local ty = d.octText and y + ((h - octReserve) - th) / 2 or y + (h - th) / 2
        cgUI.drawText(ctx, dl, bx + x + (w - tw) / 2, by + ty, d.chord, col, "Arial", size, ImGui.FontFlags_Bold)

        if d.octText then
          local osz = octSize
          local octW, octH = cgUI.textSize(ctx, d.octText, "Arial", osz)
          while octW > w - wMargin and osz > 9 do
            osz = osz - 1
            octW = cgUI.textSize(ctx, d.octText, "Arial", osz)
          end
          cgUI.drawText(ctx, dl, bx + x + (w - octW) / 2, by + y + h - octH - pad2x, d.octText, col, "Arial", osz)
        end
      end
    end)
  end
  
  table.insert(self.elements, ChordDisplay)
  
  -- Circle of Fifths button (bottom left of the display): only while docked;
  -- floating, it is in the title bar (cgMainTitleButtons)
  local circleSize = sy(14)
  local circleX = chordDisplayX + sx(4)
  local circleY = buttonYpos + chordDisplayHeight - circleSize - sy(4)
  local circleButton = CircleButton:new(
      circleX,
      circleY,
      circleSize,
      function()
        if fifthWheelWindowOpen then
          cgFifths.close()
        else
          showFifthWheel()
        end
      end,
      function() return "Toggle Circle of Fifths" end
  )
  table.insert(self.elements, circleButton)
  -- docked (no title bar): the gear and Help beside it
  for n, b in ipairs({ { "gear", cgOpenSettingsMenu, "Settings: tooltips, theme, font, window size, dock, links" },
                       { "help", showHelpWindow, "Help / shortcuts" } }) do
    table.insert(self.elements, {
      x = circleX + n * (circleSize + sx(4)), y = circleY, width = circleSize, height = circleSize,
      onClick = b[2], getTooltip = function() return b[3] end,
      update = function(self) if cgWin.dock & 1 == 1 then cgIconButtonUpdate(self) end end,
      draw = function(self, ctx, dl, x, y, hovered)
        cgUI.icon(dl, b[1], x, y, self.width, cgUI.iconButtonColour(hovered, false))
      end,
    })
  end
  
  -- the dice: big, beside the display. diceX/diceY/diceSize: the old small
  -- icon column, still used for the preset text's room; the MIDI trigger is
  -- a pill in the second row now (cgTriggerPill)
  local diceSize = sy(16)
  local diceX = chordDisplayX + chordDisplayWidth - diceSize - sx(4)
  local diceY = buttonYpos + sy(4)
  
  local onDiceRightClick = function()
      local check4 = progressionLength == 4 and "!" or ""
      local check8 = progressionLength == 8 and "!" or ""
      local check16 = progressionLength == 16 and "!" or ""
      local checkTonic = randomizeStartWithTonic and "!" or ""
      local checkSelected = randomizeUseSelectedChords and "!" or ""

      -- Randomizer settings only. Chord length lives on the [+] slot panel where
      -- beats already is, and playback settings live on the PLAY button.
      local menu = ">Progression Length|" .. check4 .. "4 Slots|" .. check8 .. "8 Slots|" .. check16 .. "16 Slots|<|" ..
                   checkTonic .. "Always Start on Tonic|" ..
                   checkSelected .. "Use Selected Chord Types"

      gfx.x, gfx.y = gfx.mouse_x, gfx.mouse_y
      cgOpenMenu(menu, function(selection)

        if selection == 1 then
            progressionLength, cgLoopEndChosen = 4, true
            guiShouldBeUpdated = true
        elseif selection == 2 then
            progressionLength, cgLoopEndChosen = 8, true
            guiShouldBeUpdated = true
        elseif selection == 3 then
            cgSlotsNeeded(16)
            progressionLength, cgLoopEndChosen = 16, true
            guiShouldBeUpdated = true
        elseif selection == 4 then
            randomizeStartWithTonic = not randomizeStartWithTonic
        elseif selection == 5 then
            randomizeUseSelectedChords = not randomizeUseSelectedChords
        end
      end)
  end
  
  local diceButton = DiceButton:new(
    chordDisplayX + chordDisplayWidth + buttonSpacing,
    buttonYpos,
    bigDiceSize,
    function()
      cgDiceFace = math.random(1, 6) -- the face shown changes with each roll
      cgRollDice()
    end,
    function() return "Click: Fill empty slots with random chords (up to the loop end, if you set one)\nRight-Click: Randomize settings (length, tonic, chord types)" end,
    onDiceRightClick
  )
  table.insert(self.elements, diceButton)
  
  local trigY = diceY
  local onTrigRightClick = function()
      local chordCount = 0
      for _ in pairs(midiTriggerMappings) do chordCount = chordCount + 1 end
      local colCount = 0
      for _ in pairs(midiTriggerColumnMappings) do colCount = colCount + 1 end
      
      local checkChord = midiTriggerMode == 1 and "!" or ""
      local checkColumn = midiTriggerMode == 2 and "!" or ""
      
      local presets = getChordMapPresets()
      local deleteItemCount = (#presets > 0) and #presets or 1
      local menu = ">Mode|" .. checkChord .. "Chord Mode (" .. chordCount .. " mapped)|" .. checkColumn .. "Column Mode (" .. colCount .. " mapped)|<|"
      menu = menu .. "Save Preset...|>Load Preset|"
      menu = menu .. "White Keys (C2-B2)|"
      if #presets > 0 then
        for i, p in ipairs(presets) do
          menu = menu .. p .. "|"
        end
      end
      menu = menu .. "<|>Delete Preset|"
      if #presets > 0 then
        for i, p in ipairs(presets) do
          menu = menu .. p .. "|"
        end
      else
        menu = menu .. "#(no presets)|"
      end
      menu = menu .. "<||Clear All Mappings"
      
      gfx.x, gfx.y = gfx.mouse_x, gfx.mouse_y
      cgOpenMenu(menu, function(selection)
      
        if selection == 1 then
            midiTriggerMode = 1
            saveMidiTriggerMappings()
            updateScaleFilterState()
        elseif selection == 2 then
            midiTriggerMode = 2
            saveMidiTriggerMappings()
            updateScaleFilterState()
        elseif selection == 3 then
            local retval, name = reaper.GetUserInputs("Save ChordMap Preset", 1, "Preset Name:", "")
            if retval and name ~= "" then
              name = name:gsub("[^%w%s%-_]", "")
              if saveChordMapPreset(name) then
                reaper.ShowMessageBox("Preset '" .. name .. "' saved!", "Saved", 0)
              end
            end
        elseif selection == 4 then
            loadBuiltInPreset_WhiteKeys7()
        elseif selection >= 5 and selection <= 4 + #presets then
            local presetName = presets[selection - 4]
            if loadChordMapPreset(presetName) then
              reaper.ShowMessageBox("Preset '" .. presetName .. "' loaded!", "Loaded", 0)
            end
        elseif selection >= 5 + #presets and selection <= 4 + #presets * 2 then
            local presetName = presets[selection - 4 - #presets]
            local confirm = reaper.ShowMessageBox("Delete preset '" .. presetName .. "'?", "Confirm Delete", 4)
            if confirm == 6 then
              deleteChordMapPreset(presetName)
            end
        elseif selection == 5 + #presets + deleteItemCount then
            midiTriggerMappings = {}
            midiTriggerColumnMappings = {}
            currentTriggerPreset = nil
            saveMidiTriggerMappings()
            updateScaleFilterState()
        end
      end)
  end

  local trigButton = cgTriggerPill(
      topButtonXPos(xMargin, sx(-8), 3) + dockerXPadding,
      topButtonYPos(yMargin),
      topButtonWidth(),
      topButtonHeight(),
      function() 
        if not midiTriggerEnabled then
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
                local result = reaper.ShowMessageBox("TK Scale Filter JSFX is required for MIDI Trigger Mode to block trigger notes.\n\nIt was not found on the selected track's Input FX.\n\nAdd it now?", "Setup Required", 4)
                if result == 6 then
                    if not track then
                        reaper.ShowMessageBox("Please select a track first!", "No Track Selected", 0)
                        return
                    end
                    local fxIndex = addScaleFilterToInputFX(track)
                    if fxIndex < 0 then
                        reaper.ShowMessageBox("Could not add TK Scale Filter.", "Setup Failed", 0)
                        return
                    end
                else
                    return
                end
            end
        end

        midiTriggerEnabled = not midiTriggerEnabled 
        updateScaleFilterState()
      end,
      function() 
          local count = 0
          if midiTriggerMode == 1 then
            for _ in pairs(midiTriggerMappings) do count = count + 1 end
          else
            for _ in pairs(midiTriggerColumnMappings) do count = count + 1 end
          end
          local modeName = midiTriggerMode == 1 and "Chord" or "Column"
          return "Click: Toggle MIDI Trigger\nRight-Click: Settings\nMode: " .. modeName .. " (" .. count .. " mapped)" 
      end,
      onTrigRightClick
  )
  table.insert(self.elements, trigButton)
  
  -- always on top: the pin in the title bar (cgMainTitleButtons)

  local buttonYposRow2 = buttonYpos + buttonHeight + s(1)
  

  -- make-over: Filter and JSFX in the second row beside Hold / Kill
  self:addScaleFilterButton(xMargin, yMargin, xPadding, {
    x = topButtonXPos(xMargin, sx(-8), 2) + dockerXPadding,
    y = topButtonYPos(yMargin),
    width = topButtonWidth(),
    height = topButtonHeight(),
    applyDockerPadding = false,
  })
  

  -- make-over: no separate Filter FX / JSFX pill any more - the filter pill
  -- adds and removes the JSFX itself (cgFilterClick); Trigger, Style, All
  -- chords and Note length moved one place left

  -- Strum and Arp where Filter and JSFX were, beside Bass / Drop / Lead
  self:addStrumButton(xMargin, yMargin, xPadding, { x = buttonXpos + dockerXPadding, y = buttonYposRow2, w = buttonWidth, h = buttonHeight, drawBorder = true })
  self:addArpButton(xMargin, yMargin, xPadding, { x = buttonXpos + dockerXPadding + buttonWidth + buttonSpacing, y = buttonYposRow2, w = buttonWidth, h = buttonHeight, drawBorder = true })


  local getBassState = function() return voicingState.bass1 or voicingState.bass2 end
  local onBassToggle = function()
    if voicingState.bass1 or voicingState.bass2 then
      voicingState.bass1 = false
      voicingState.bass2 = false
    else
      voicingState.bass1 = true
    end
    guiShouldBeUpdated = true
  end
  local onBassRightClick = function()
    local checkBass1 = voicingState.bass1 and "!" or ""
    local checkBass2 = voicingState.bass2 and "!" or ""
    local menu = checkBass1 .. "Bass -1|" .. checkBass2 .. "Bass -2"
    gfx.x, gfx.y = gfx.mouse_x, gfx.mouse_y
    cgOpenMenu(menu, function(selection)
      if selection == 1 then
        voicingState.bass1 = true
        voicingState.bass2 = false
      elseif selection == 2 then
        voicingState.bass2 = true
        voicingState.bass1 = false
      end
      if selection > 0 then guiShouldBeUpdated = true end
    end)
  end

  self:addToggleButton(
    "Bass",
    buttonXpos + dockerXPadding + (buttonWidth + buttonSpacing) * 2,
    buttonYposRow2,
    buttonWidth,
    buttonHeight,
    getBassState,
    onBassToggle,
    onBassRightClick,
    function() return "Click: Toggle Bass Voicing | Right-Click: Select Bass Mode" end,
    true
  )

  local getDropState = function() return voicingState.drop2 or voicingState.drop3 or voicingState.fifthStack end
  local onDropToggle = function()
    if voicingState.drop2 or voicingState.drop3 or voicingState.fifthStack then
      voicingState.drop2 = false
      voicingState.drop3 = false
      voicingState.fifthStack = false
    else
      voicingState.drop2 = true
    end
    guiShouldBeUpdated = true
  end
  local onDropRightClick = function()
    local checkDrop2 = voicingState.drop2 and "!" or ""
    local checkDrop3 = voicingState.drop3 and "!" or ""
    local checkFifth = voicingState.fifthStack and "!" or ""
    local menu = checkDrop2 .. "Drop 2|" .. checkDrop3 .. "Drop 3|" .. checkFifth .. "Fifth Stack (BoC)"
    gfx.x, gfx.y = gfx.mouse_x, gfx.mouse_y
    cgOpenMenu(menu, function(selection)
      if selection == 1 then
        voicingState.drop2 = true
        voicingState.drop3 = false
        voicingState.fifthStack = false
      elseif selection == 2 then
        voicingState.drop3 = true
        voicingState.drop2 = false
        voicingState.fifthStack = false
      elseif selection == 3 then
        voicingState.fifthStack = true
        voicingState.drop2 = false
        voicingState.drop3 = false
      end
      if selection > 0 then guiShouldBeUpdated = true end
    end)
  end

  self:addToggleButton(
    "Drop",
    buttonXpos + dockerXPadding + (buttonWidth + buttonSpacing) * 3,
    buttonYposRow2,
    buttonWidth,
    buttonHeight,
    getDropState,
    onDropToggle,
    onDropRightClick,
    function() return "Click: Toggle Drop Voicing | Right-Click: Select Drop Mode" end,
    true
  )

  local getLeadState = function() return voiceLeadingEnabled end
  local onLeadToggle = function()
    voiceLeadingEnabled = not voiceLeadingEnabled
    if not voiceLeadingEnabled then lastPlayedNotes = {} end
  end
  local onLeadRightClick = function()
    local checkAvg = voiceLeadingMode == 1 and "!" or ""
    local checkBass = voiceLeadingMode == 2 and "!" or ""
    local menu = "#Voice Leading Mode|" .. checkAvg .. "Average (Smooth)|" .. checkBass .. "Bass (Escalator)"
    gfx.x, gfx.y = gfx.mouse_x, gfx.mouse_y
    cgOpenMenu(menu, function(selection)
      if selection == 2 then voiceLeadingMode = 1
      elseif selection == 3 then voiceLeadingMode = 2
      end
    end)
  end
  self:addToggleButton(
    "Lead",
    buttonXpos + dockerXPadding + (buttonWidth + buttonSpacing) * 4,
    buttonYposRow2,
    buttonWidth,
    buttonHeight,
    getLeadState,
    onLeadToggle,
    onLeadRightClick,
    function() 
      local modeName = voiceLeadingMode == 1 and "Average" or "Bass (Escalator)"
      return "Voice Leading [" .. modeName .. "]\nClick: Toggle | Right-Click: Mode"
    end,
    true
  )


  local onMelodyRightClick = function()
    local checkSlow = melodySettings.density == 1 and "!" or ""
    local checkNorm = melodySettings.density == 2 and "!" or ""
    local checkFast = melodySettings.density == 3 and "!" or ""
    
    local checkLow = melodySettings.octave == 4 and "!" or ""
    local checkMid = melodySettings.octave == 5 and "!" or ""
    local checkHigh = melodySettings.octave == 6 and "!" or ""
    
    local checkChord = not melodySettings.useScaleNotes and "!" or ""
    local checkScale = melodySettings.useScaleNotes and "!" or ""
    
    local menu = ">Rhythm Density|" .. checkSlow .. "Slow|" .. checkNorm .. "Normal|" .. checkFast .. "Fast|<|" ..
                 ">Octave Range|" .. checkLow .. "Low (C3-C4)|" .. checkMid .. "Mid (C4-C5)|" .. checkHigh .. "High (C5-C6)|<|" ..
                 ">Note Selection|" .. checkChord .. "Chord Tones Only|" .. checkScale .. "Include Scale Notes"
                 
    gfx.x, gfx.y = gfx.mouse_x, gfx.mouse_y
    cgOpenMenu(menu, function(selection)
    


      if selection == 1 then melodySettings.density = 1
      elseif selection == 2 then melodySettings.density = 2
      elseif selection == 3 then melodySettings.density = 3

      elseif selection == 4 then melodySettings.octave = 4
      elseif selection == 5 then melodySettings.octave = 5
      elseif selection == 6 then melodySettings.octave = 6

      elseif selection == 7 then melodySettings.useScaleNotes = false
      elseif selection == 8 then melodySettings.useScaleNotes = true
      end
    end)
  end

  self:addSimpleButton(
    "Melody",
    buttonXpos + dockerXPadding + (buttonWidth + buttonSpacing) * 5,
    buttonYposRow2,
    buttonWidth,
    buttonHeight,
    function() generateMelodyFromProgression() end,
    onMelodyRightClick,
    function() return "Click: Generate Melody | Right-Click: Melody Settings" end,
    true
  )

  -- make-over: the grid's scroll arrows moved to the grid (addGridScroll)


  -- make-over: Tooltip, Help, Dock, Font, Ratio and the theme moved to the
  -- title bar (gear menu cgOpenSettingsMenu, ? = Help); their room holds
  -- Undo / Redo (slots and key) and Key down / up (transposes the key and
  -- the progression together); Import (the selected MIDI item's chords into the slots) is a card as
  -- high as the display in the first column (col1X..col3X: see the display)
  cgAddIconPill(self, "undo", "Undo", col2X, buttonYpos, buttonWidth, buttonHeight, cgUndo, cgCanUndo,
    function() return "Undo the last change to the slots, the loop end or the key" end)
  cgAddIconPill(self, "redo", "Redo", col3X, buttonYpos, buttonWidth, buttonHeight, cgRedo, cgCanRedo,
    function() return "Redo" end)
  cgAddIconPill(self, "caret", "Key", col2X, buttonYposRow2, buttonWidth, buttonHeight, function() cgTranspose(-1) end, nil,
    function() return "Transpose down a semitone: the key and every chord in the slots" end)
  cgAddIconPill(self, "up", "Key", col3X, buttonYposRow2, buttonWidth, buttonHeight, function() cgTranspose(1) end, nil,
    function() return "Transpose up a semitone: the key and every chord in the slots" end)
  cgAddRhythmCard(self, rhythmCardX, buttonYpos, buttonWidth, chordDisplayHeight)
  cgAddIconPill(self, "import", "Import", col1X, buttonYpos, buttonWidth, chordDisplayHeight, cgImportSelectedItem,
    function() return cgImportState().count > 0 end,
    function()
      local st = cgImportState()
      if st.count == 0 then return "Import: select a MIDI item with chords (" .. tostring(st.why) .. ")" end
      local t = "Import the " .. st.count .. " chord" .. (st.count == 1 and "" or "s") .. " of the selected MIDI item into the slots (replaces them; Undo brings them back)"
      if st.count > 16 then t = t .. "\nOnly the first 16 fit"
      elseif st.count > 8 and cgSlotRows == 1 then t = t .. "\nTurns on 16 slots" end
      return t
    end, true)

	
end

function Interface:addScaleLabel(xMargin, yMargin, xPadding, yPadding)

	scaleLabelWidth = s(16)
end

function Interface:addScaleTonicNoteDropdown(xMargin, yMargin, xPadding, yPadding, horizontalMargin, scaleTonicNoteWidth)

  local contentLeft = getTopFrameContentLeft(xMargin)
  local spacingAfterLabel = math.max(s(2), horizontalMargin - s(8))
  local scaleTonicNoteXpos = contentLeft + scaleLabelWidth + spacingAfterLabel
	-- the field fills the top bar (frame s(25)) less s(3) above and below
	local scaleTonicNoteYpos = yMargin+s(3)
	local scaleTonicNoteHeight = s(25)-2*s(3)

	local onScaleTonicNoteSelection = function(i)

		setScaleTonicNote(i)
		setSelectedScaleNote(1)
		setChordText("")
		resetSelectedChordTypes()
		resetChordInversionStates()
		updateScaleData()
		updateScaleDegreeHeaders()
	end

	local scaleTonicNote = getScaleTonicNote()
	self:addDropdown(scaleTonicNoteXpos+dockerXPadding, scaleTonicNoteYpos, scaleTonicNoteWidth, scaleTonicNoteHeight, notes, scaleTonicNote, onScaleTonicNoteSelection)

end

function Interface:addScaleSystemDropdown(xMargin, yMargin, xPadding, yPadding, horizontalMargin, scaleTonicNoteWidth, scaleSystemWidth)

  local contentLeft = getTopFrameContentLeft(xMargin)
  local spacingAfterLabel = math.max(s(2), horizontalMargin - s(8))
  local spacingBetweenDropdowns = math.max(s(4), horizontalMargin - s(4))
  local scaleSystemXpos = contentLeft + scaleLabelWidth + spacingAfterLabel + scaleTonicNoteWidth + spacingBetweenDropdowns
	-- the field fills the top bar (frame s(25)) less s(3) above and below
	local scaleSystemYpos = yMargin+s(3)
	local scaleSystemHeight = s(25)-2*s(3)

	local interfaceRef = self
	
	local onScaleSystemSelection = function(i)
		setScaleSystemIndex(i)
		setScaleWithinSystemIndex(1)
		

		local flatIndex = getScaleIndexFromSystemIndices(i, 1)
		setScaleType(flatIndex)
		
		setSelectedScaleNote(1)
		setChordText("")
		resetSelectedChordTypes()
		resetChordInversionStates()
		updateScaleData()
		updateScaleDegreeHeaders()
		

		interfaceRef:restartGui()
	end
	

	local systemNames = {}
	for _, system in ipairs(scaleSystems) do
		table.insert(systemNames, system.name)
	end
	
	local currentSystemIndex = getScaleSystemIndex()
	
	local dropdown = Dropdown:new(scaleSystemXpos+dockerXPadding, scaleSystemYpos, scaleSystemWidth, scaleSystemHeight, systemNames, currentSystemIndex, onScaleSystemSelection)
    
    dropdown.onRightClick = function()
            local menu = "Open Reascales Folder...|Rescan Reascales"
            
            gfx.x, gfx.y = gfx.mouse_x, gfx.mouse_y
            cgOpenMenu(menu, function(selection)
            
              local reascaleDir = reaper.GetResourcePath() .. "/Scripts/TK Scripts/Midi/TK_ChordGun/Reascales"
              if reaper.GetOS():match("Win") then reascaleDir = reascaleDir:gsub("/", "\\") end
            
              if selection == 1 then
                  if reaper.CF_ShellExecute then
                      reaper.CF_ShellExecute(reascaleDir)
                  else
                      os.execute('start "" "' .. reascaleDir .. '"')
                  end
              elseif selection == 2 then
                  -- Remove old user systems
                  for i = #scaleSystems, 1, -1 do
                      if scaleSystems[i].name:match("^User: ") then
                          table.remove(scaleSystems, i)
                      end
                  end
                
                  -- Reload
                  Data.loadUserReascales(scaleSystems)
                
                  -- Rebuild flat scales table
                  scales = {}
                  for _, system in ipairs(scaleSystems) do
                      for _, scale in ipairs(system.scales) do
                          table.insert(scales, scale)
                      end
                  end
                
                  -- Reset selection and refresh
                  setScaleSystemIndex(1)
                  onScaleSystemSelection(1)
              end
            end)
    end

    local originalUpdate = dropdown.update
    dropdown.update = function(self)
        originalUpdate(self)
        if tooltipsEnabled and mouseIsHoveringOver(self) then
             queueTooltip("Left-Click: Select System | Right-Click: Manage Reascales", gfx.mouse_x, gfx.mouse_y)
        end
    end
    
    table.insert(self.elements, dropdown)
end

function Interface:addScaleTypeDropdown(xMargin, yMargin, xPadding, yPadding, horizontalMargin, scaleTonicNoteWidth, scaleSystemWidth, scaleTypeWidth)

  local contentLeft = getTopFrameContentLeft(xMargin)
  local spacingAfterLabel = math.max(s(2), horizontalMargin - s(8))
  local spacingBetweenDropdowns = math.max(s(4), horizontalMargin - s(4))
  local scaleTypeXpos = contentLeft + scaleLabelWidth + spacingAfterLabel + scaleTonicNoteWidth + spacingBetweenDropdowns + scaleSystemWidth + spacingBetweenDropdowns
	-- the field fills the top bar (frame s(25)) less s(3) above and below
	local scaleTypeYpos = yMargin+s(3)
	local scaleTypeHeight = s(25)-2*s(3)

	local onScaleTypeSelection = function(i)
		setScaleWithinSystemIndex(i)
		

		local systemIndex = getScaleSystemIndex()
		local flatIndex = getScaleIndexFromSystemIndices(systemIndex, i)
		setScaleType(flatIndex)

		setSelectedScaleNote(1)
		setChordText("")
		resetSelectedChordTypes()
		resetChordInversionStates()
		updateScaleData()
		updateScaleDegreeHeaders()
	end
	

	local systemIndex = getScaleSystemIndex()
	local currentSystem = scaleSystems[systemIndex]
	

	if not currentSystem then
		currentSystem = scaleSystems[1]
		systemIndex = 1
		setScaleSystemIndex(1)
	end
	
	local scaleNames = {}
	for _, scale in ipairs(currentSystem.scales) do
		if scale.isHeader then
			table.insert(scaleNames, "#" .. scale.name)
		else
			table.insert(scaleNames, scale.name)
		end
	end
	
	local currentScaleIndex = getScaleWithinSystemIndex()
	local currentScale = currentSystem.scales[currentScaleIndex]
	

	if not currentScale then
		currentScaleIndex = 1
		currentScale = currentSystem.scales[1]
		setScaleWithinSystemIndex(1)
	end
	
	local dropdown = Dropdown:new(scaleTypeXpos+dockerXPadding, scaleTypeYpos, scaleTypeWidth, scaleTypeHeight, scaleNames, currentScaleIndex, onScaleTypeSelection)
	

	local originalUpdate = dropdown.update
	dropdown.update = function(self)
		originalUpdate(self)
		

		if tooltipsEnabled and mouseIsHoveringOver(self) then
			local tooltip = currentScale.name
			

			if currentScale.description then
				tooltip = tooltip .. "\n\n" .. currentScale.description
			end
			

			if currentScale.intervals then
				tooltip = tooltip .. "\n\nInterval pattern: " .. currentScale.intervals .. " (semitones)"
			end
			
			queueTooltip(tooltip, gfx.mouse_x, gfx.mouse_y)
		end
	end
	
	table.insert(self.elements, dropdown)
end

function Interface:addScaleNotesTextLabel(xMargin, yMargin, xPadding, yPadding, horizontalMargin, scaleTonicNoteWidth, scaleSystemWidth, scaleTypeWidth)

	local getScaleNotesTextCallback = function() return getScaleNotesText() end
  local contentLeft = getTopFrameContentLeft(xMargin)
  local spacingAfterLabel = math.max(s(2), horizontalMargin - s(8))
  local spacingBetweenDropdowns = math.max(s(4), horizontalMargin - s(4))
  local previousControlsRight = contentLeft + scaleLabelWidth + spacingAfterLabel + scaleTonicNoteWidth + spacingBetweenDropdowns + scaleSystemWidth + spacingBetweenDropdowns + scaleTypeWidth
  local scaleNotesXpos = previousControlsRight + s(20)
	local scaleNotesYpos = yMargin+s(3)
  local availableWidth = getTopFrameContentRight(xMargin) - scaleNotesXpos - s(331)
  local scaleNotesWidth = math.max(s(200), availableWidth)
	local scaleNotesHeight = s(25)-2*s(3)
  self:addLabel(scaleNotesXpos+dockerXPadding, scaleNotesYpos, scaleNotesWidth, scaleNotesHeight, getScaleNotesTextCallback, {align = "left"})
end

function Interface:addOctaveLabel(xMargin, yMargin, yPadding, octaveValueBoxWidth)

	local labelText = "Oct:"
	local octaveLabelWidth = sx(40)
	local labelYpos = yMargin+s(3)
	local labelHeight = s(25)-2*s(3)
  local contentRight = getTopFrameContentRight(xMargin)
  local spacing = s(6)
  local labelXpos = contentRight - octaveValueBoxWidth - spacing - octaveLabelWidth
	self:addLabel(labelXpos+dockerXPadding, labelYpos, octaveLabelWidth, labelHeight, function() return labelText end, {align = "right"})
end

function Interface:addInversionTopLabel(xMargin, yMargin, yPadding, octaveValueBoxWidth, inversionValueBoxWidth)

	local labelText = "Inv:"
	local inversionLabelWidth = sx(40)
	local labelYpos = yMargin+s(3)
	local labelHeight = s(25)-2*s(3)
  local contentRight = getTopFrameContentRight(xMargin)
  local octaveBlockWidth = octaveValueBoxWidth + s(6) + sx(40) + s(8)
  local spacing = s(6)
  local labelXpos = contentRight - octaveBlockWidth - inversionValueBoxWidth - spacing - inversionLabelWidth
	self:addLabel(labelXpos+dockerXPadding, labelYpos, inversionLabelWidth, labelHeight, function() return labelText end, {align = "right"})
end

function Interface:addInversionTopValueBox(xMargin, yMargin, octaveValueBoxWidth, inversionValueBoxWidth)

  local contentRight = getTopFrameContentRight(xMargin)
  local octaveBlockWidth = octaveValueBoxWidth + s(6) + sx(40) + s(8)
  local pickerLeftShift = s(8)
  local valueBoxXPos = contentRight - octaveBlockWidth - inversionValueBoxWidth - pickerLeftShift
	local valueBoxYPos = yMargin + s(3)
	local valueBoxHeight = s(25)-2*s(3)
	self:addChordInversionValueBox(valueBoxXPos+dockerXPadding, valueBoxYPos, inversionValueBoxWidth, valueBoxHeight)
end

function Interface:addOctaveSelectorValueBox(yMargin, xMargin, xPadding, octaveValueBoxWidth)

  local contentRight = getTopFrameContentRight(xMargin)
  local pickerLeftShift = s(8)
  local valueBoxXPos = contentRight - octaveValueBoxWidth - pickerLeftShift
	local valueBoxYPos = yMargin + s(3)
	local valueBoxHeight = s(25)-2*s(3)
	self:addOctaveValueBox(valueBoxXPos+dockerXPadding, valueBoxYPos, octaveValueBoxWidth, valueBoxHeight)
end

function Interface:addVelocityTopButton(xMargin, yMargin, octaveValueBoxWidth, inversionValueBoxWidth, velocityWidth)

  local contentRight = getTopFrameContentRight(xMargin)
  local octaveBlockWidth = octaveValueBoxWidth + s(6) + sx(40) + s(8)
  local inversionBlockWidth = inversionValueBoxWidth + s(6) + sx(40) + s(8)
  local pickerLeftShift = s(8)
  local btnX = contentRight - octaveBlockWidth - inversionBlockWidth - velocityWidth - pickerLeftShift
  local btnY = yMargin + s(3)
  local btnH = s(25)-2*s(3)

  local presets = {0, 16, 32, 48, 64, 80, 96, 112, 127}

  local getText = function()
    if defaultVelocityValue == 0 then return "Vel: Editor" end
    return "Vel: " .. tostring(defaultVelocityValue)
  end

  local cycleNext = function()
    local cur = defaultVelocityValue
    local idx = 1
    for i, v in ipairs(presets) do
      if v == cur then idx = i break end
    end
    idx = (idx % #presets) + 1
    defaultVelocityValue = presets[idx]
    reaper.SetExtState("TK_ChordGun", "defaultVelocity", tostring(defaultVelocityValue), true)
  end

  local onRight = function()
    local items = {}
    for _, v in ipairs(presets) do
      local label = (v == 0) and "Follow MIDI Editor" or ("Velocity " .. v)
      if (v == 0 and defaultVelocityValue == 0) or (v ~= 0 and defaultVelocityValue == v) then
        label = "!" .. label
      end
      table.insert(items, label)
    end
    local customLabel = "Custom..."
    if defaultVelocityValue > 0 then
      local matched = false
      for _, v in ipairs(presets) do if v == defaultVelocityValue then matched = true break end end
      if not matched then customLabel = "!Custom (" .. defaultVelocityValue .. ")..." end
    end
    table.insert(items, "")
    table.insert(items, customLabel)

    gfx.x, gfx.y = gfx.mouse_x, gfx.mouse_y
    cgOpenMenu(table.concat(items, "|"), function(sel)
      if sel == 0 then return end
      if sel >= 1 and sel <= #presets then
        defaultVelocityValue = presets[sel]
        reaper.SetExtState("TK_ChordGun", "defaultVelocity", tostring(defaultVelocityValue), true)
      elseif sel == #presets + 1 then
        local restoreTopmost = false
        if alwaysOnTopEnabled and reaper.JS_Window_SetZOrder and reaper.JS_Window_Find then
          local hwnd = reaper.JS_Window_Find("TK ChordGun (Mod of ChordGun by Pandabot)", true)
          if hwnd then
            reaper.JS_Window_SetZOrder(hwnd, "NOTOPMOST")
            restoreTopmost = true
          end
        end
        local ok, retval = reaper.GetUserInputs("Default Velocity", 1, "Velocity (1-127, 0=follow editor):", tostring(defaultVelocityValue))
        if restoreTopmost then
          local hwnd = reaper.JS_Window_Find("TK ChordGun (Mod of ChordGun by Pandabot)", true)
          if hwnd then reaper.JS_Window_SetZOrder(hwnd, "TOPMOST") end
        end
        if ok then
          local n = tonumber(retval)
          if n and n >= 0 and n <= 127 then
            defaultVelocityValue = math.floor(n)
            reaper.SetExtState("TK_ChordGun", "defaultVelocity", tostring(defaultVelocityValue), true)
          end
        end
      end
    end)
  end

  self:addSimpleButton(
    getText,
    btnX + dockerXPadding,
    btnY,
    velocityWidth,
    btnH,
    cycleNext,
    onRight,
    function()
      local cur = (defaultVelocityValue > 0) and tostring(defaultVelocityValue) or "Follow MIDI Editor"
      return "Default velocity (" .. cur .. ")\nEditor = follow the MIDI editor's velocity\nClick: Cycle | Right-Click: Menu"
    end,
    true,
    function() return getThemeColor("valueBoxBackground") end,
    function() return getThemeColor("valueBoxText") end
  )
  self.elements[#self.elements].pillKind = "bar"
end
local workingDirectory = reaper.GetResourcePath() .. "/Scripts/TK Scripts/Midi/TK_ChordGun"



DiceButton = {}
DiceButton.__index = DiceButton

function DiceButton:new(x, y, size, onClick, getTooltip, onRightClick)
    local self = {}
    setmetatable(self, DiceButton)
    self.x = x
    self.y = y
    self.width = size
    self.height = size
    self.onClick = onClick
    self.onRightClick = onRightClick
    self.getTooltip = getTooltip
    return self
end

-- The four icon buttons below share this: left press -> onClick, right press -> onRightClick.
local function cgIconButtonFrame(self, ctx, dl)
    local x, y, hovered, press = cgUI.button(ctx, self)
    self:draw(ctx, dl, x, y, hovered)
    if press == "left" then
        mouseButtonIsNotPressedDown = false
        if self.onClick then cgLater(self.onClick) end
    elseif press == "right" and self.rightClickActs then
        mouseButtonIsNotPressedDown = false
        if self.onRightClick then cgLater(self.onRightClick) end
    end
end

-- global: the docked gear / Help icons (made earlier in the file) use it too
function cgIconButtonUpdate(self)
    cgUI.queueTooltip(self)
    cgUI.place(self, cgIconButtonFrame)
end

DiceButton.rightClickActs = true
DiceButton.update = cgIconButtonUpdate

-- Make-over: the four icons as line icons, GTR2MIDI style: the icon colour
-- (brighter on hover), the accent while their feature is on.
function cgUI.iconButtonColour(hovered, on)
    if on then return cgUI.color(getThemeColor("accent") or getThemeColor("topButtonTextHover")) end
    return cgUI.iconColour(hovered, "topButtonTextHover")
end
function cgUI.iconLine(w) return math.max(1.2, w / 12) end

-- the pips of each face, on a 3x3 grid (-1, 0, 1)
local CG_DICE_PIPS = {
    { { 0, 0 } },
    { { -1, -1 }, { 1, 1 } },
    { { -1, -1 }, { 0, 0 }, { 1, 1 } },
    { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } },
    { { -1, -1 }, { 1, -1 }, { 0, 0 }, { -1, 1 }, { 1, 1 } },
    { { -1, -1 }, { 1, -1 }, { -1, 0 }, { 1, 0 }, { -1, 1 }, { 1, 1 } },
}

-- A big die beside the chord display: a rounded card (the slot colours),
-- pips in the icon colour, accent and a lighter card on hover, darker while
-- held; it shows the face of the last roll (5 at the start).
function DiceButton:draw(ctx, dl, x, y, hovered)
    local w, h = self.width, self.height
    local held = hovered and ImGui.IsMouseDown(ctx, ImGui.MouseButton_Left)
    local studio = getThemeColor("pill") ~= nil
    local bgHex = getThemeColor(studio and "pill" or "bottomButtonBg") or "333333"
    if hovered then bgHex = getThemeColor(studio and "slotFilled" or "bottomButtonBgHover") or cgMixHex(bgHex, "FFFFFF", 0.06) end
    if held then bgHex = cgMixHex(bgHex, "000000", 0.3) end
    local r = math.max(3, math.floor(math.min(w, h) / 5))
    ImGui.DrawList_AddRectFilled(dl, x, y, x + w, y + h, cgUI.color(bgHex), r)
    local bd = hovered and (getThemeColor("accent") or getThemeColor("topButtonTextHover"))
        or getThemeColor(studio and "pillBorder" or "buttonOutline") or "555555"
    ImGui.DrawList_AddRect(dl, x + 0.5, y + 0.5, x + w - 0.5, y + h - 0.5, cgUI.color(bd), r, ImGui.DrawFlags_None or 0, 1)

    local pips = CG_DICE_PIPS[cgDiceFace or 5] or CG_DICE_PIPS[5]
    local side = math.min(w, h)
    local step, pr = side * 0.26, math.max(1.5, side * 0.085)
    local cx, cy = x + w / 2, y + h / 2
    local col = hovered and cgUI.color(getThemeColor("accent") or getThemeColor("topButtonTextHover"))
        or cgUI.iconColour(false, "topButtonTextHover")
    for _, p in ipairs(pips) do
        ImGui.DrawList_AddCircleFilled(dl, cx + p[1] * step, cy + p[2] * step, pr, col)
    end
end

MidiTriggerButton = {}
MidiTriggerButton.__index = MidiTriggerButton

function MidiTriggerButton:new(x, y, size, onClick, getTooltip, onRightClick)
    local self = {}
    setmetatable(self, MidiTriggerButton)
    self.x = x
    self.y = y
    self.width = size
    self.height = size
    self.onClick = onClick
    self.getTooltip = getTooltip
    self.onRightClick = onRightClick
    return self
end

MidiTriggerButton.rightClickActs = true
MidiTriggerButton.update = cgIconButtonUpdate

function MidiTriggerButton:draw(ctx, dl, x, y, hovered)
    local learning = midiTriggerLearnTarget ~= nil
    local col
    if learning then
        local now = reaper.time_precise and reaper.time_precise() or 0
        local pulse = 0.5 + 0.5 * math.sin(now * 6)
        col = cgUI.rgb(0.35 + 0.45 * pulse, 0.65 + 0.25 * pulse, 1, 1)
    else
        col = cgUI.iconButtonColour(hovered, midiTriggerEnabled)
    end

    -- a MIDI (DIN) socket: ring, three pins, a key notch at the top
    local cx, cy = x + self.width / 2, y + self.height / 2
    local r = self.width / 2.3
    local t = cgUI.iconLine(self.width)
    ImGui.DrawList_AddCircle(dl, cx, cy, r, col, 0, t)
    ImGui.DrawList_AddLine(dl, cx, cy - r, cx, cy - r * 0.6, col, t)

    local pinR = math.max(1, self.width / 15)
    ImGui.DrawList_AddCircleFilled(dl, cx - r * 0.6, cy + r * 0.2, pinR, col)
    ImGui.DrawList_AddCircleFilled(dl, cx, cy + r * 0.5, pinR, col)
    ImGui.DrawList_AddCircleFilled(dl, cx + r * 0.6, cy + r * 0.2, pinR, col)

    if midiTriggerEnabled then
        ImGui.DrawList_AddCircleFilled(dl, cx, cy, r * 0.3, col)
    end
    if learning then
        ImGui.DrawList_AddCircle(dl, cx, cy, r + 2, col, 0, t)
    end
end

PinButton = {}
PinButton.__index = PinButton

function PinButton:new(x, y, size, onClick, getTooltip)
    local self = {}
    setmetatable(self, PinButton)
    self.x = x
    self.y = y
    self.width = size
    self.height = size
    self.onClick = onClick
    self.getTooltip = getTooltip
    return self
end

PinButton.update = cgIconButtonUpdate

function PinButton:draw(ctx, dl, x, y, hovered)
    local r = self.width / 2
    local cx, cy = x + r, y + r
    local col = cgUI.iconButtonColour(hovered, alwaysOnTopEnabled)
    local t = cgUI.iconLine(self.width)

    -- a push pin: head, collar, needle (on: the head filled)
    local hw, top = r * 0.42, cy - r * 0.85
    local collar = cy + r * 0.05
    if alwaysOnTopEnabled then
        ImGui.DrawList_AddRectFilled(dl, cx - hw, top, cx + hw, collar, col, r * 0.15)
    else
        ImGui.DrawList_AddRect(dl, cx - hw, top, cx + hw, collar, col, r * 0.15, ImGui.DrawFlags_None or 0, t)
    end
    ImGui.DrawList_AddLine(dl, cx - r * 0.7, collar, cx + r * 0.7, collar, col, t)
    ImGui.DrawList_AddLine(dl, cx, collar, cx, cy + r * 0.95, col, t)
end

CircleButton = {}
CircleButton.__index = CircleButton

function CircleButton:new(x, y, size, onClick, getTooltip)
    local self = {}
    setmetatable(self, CircleButton)
    self.x = x
    self.y = y
    self.width = size
    self.height = size
    self.onClick = onClick
    self.getTooltip = getTooltip
    return self
end

function CircleButton:update()
    if cgWin.dock & 1 == 1 then cgIconButtonUpdate(self) end
end

function CircleButton:draw(ctx, dl, x, y, hovered)
    local r = self.width / 2
    local cx, cy = x + r, y + r
    local col = cgUI.iconButtonColour(hovered, fifthWheelWindowOpen)
    local t = cgUI.iconLine(self.width)

    ImGui.DrawList_AddCircle(dl, cx, cy, r - t / 2, col, 0, t)
    local innerR = r * 0.6

    local dotR = math.max(1, r * 0.15)
    ImGui.DrawList_AddCircleFilled(dl, cx, cy - innerR * 0.7, dotR, col)
    ImGui.DrawList_AddCircleFilled(dl, cx + innerR * 0.5, cy - innerR * 0.3, dotR, col)
    ImGui.DrawList_AddCircleFilled(dl, cx + innerR * 0.5, cy + innerR * 0.3, dotR, col)
    ImGui.DrawList_AddCircleFilled(dl, cx, cy + innerR * 0.7, dotR, col)
    ImGui.DrawList_AddCircleFilled(dl, cx - innerR * 0.5, cy + innerR * 0.3, dotR, col)
    ImGui.DrawList_AddCircleFilled(dl, cx - innerR * 0.5, cy - innerR * 0.3, dotR, col)
    if fifthWheelWindowOpen then
        ImGui.DrawList_AddCircleFilled(dl, cx, cy, dotR * 2, col)
    end
end

-- The main window's title bar buttons, right to left (cgUI.titleBar):
-- lock the position, always on top, then the Circle of Fifths.
function cgMainTitleButtons()
    return {
        { icon = "lock", on = cgWin.locked,
          tip = cgWin.locked and "Window position locked | Click: unlock" or "Click: Lock window position",
          onClick = function()
              cgWin.locked = not cgWin.locked
              reaper.SetExtState("TK_ChordGun_ImGui", "lockPosition", cgWin.locked and "1" or "0", true)
          end },
        { icon = "pin", on = alwaysOnTopEnabled,
          tip = alwaysOnTopEnabled and "Stays on top | Click: off" or "Click: Keep on top of other windows",
          onClick = function()
              alwaysOnTopEnabled = not alwaysOnTopEnabled
              cgWin.topMost = alwaysOnTopEnabled
              reaper.SetExtState("TK_ChordGun", "alwaysOnTop", tostring(alwaysOnTopEnabled), true)
          end },
        { icon = "fifths", on = fifthWheelWindowOpen, sep = true, tip = "Toggle Circle of Fifths",
          onClick = function()
              if fifthWheelWindowOpen then cgFifths.close() else showFifthWheel() end
          end },
        { icon = "help", on = helpWindowOpen, sep = true, tip = "Help / shortcuts",
          onClick = function() showHelpWindow() end },
        { icon = "gear", tip = "Settings: tooltips, theme, font, window size, dock, links",
          onClick = function() cgOpenSettingsMenu() end },
    }
end

-- make-over: the settings that used to be six buttons in the bottom rows
-- (Tooltip, Help, Dock, Font, Ratio, theme), as one menu behind the gear
CG_THEME_ORDER = { { 7, "Studio" }, { 8, "TK Theme" }, { 1, "Dark" }, { 2, "Light" }, { 3, "Color" }, { 4, "Neon" }, { 5, "Ocean" }, { 6, "Mono" } }
CG_FONT_SCALES = { { 1.0, "Small (1.0)" }, { 1.25, "Normal (1.25)" }, { 1.5, "Big (1.5)" }, { 1.75, "Bigger (1.75)" } }
CG_WINDOW_SCALES = { { 0.5, "Tiny (50%)" }, { 0.75, "Small (75%)" }, { 1.0, "Normal (100%)" }, { 1.25, "Big (125%)" }, { 1.5, "Bigger (150%)" }, { 2.0, "Enormous (200%)" } }

function cgSetTheme(mode)
  themeMode = mode
  isLightMode = (themeMode == 2)
  reaper.SetExtState("TK_ChordGun_ImGui", "themeMode", tostring(themeMode), true)
  cgTk.follow(true)
  gfx.clear = hexToNative(getThemeColor("background"))
  guiShouldBeUpdated = true
end

function cgOpenURL(url)
  if reaper.CF_ShellExecute then
    reaper.CF_ShellExecute(url)
  else
    reaper.ShowMessageBox("SWS Extension required to open URLs.", "Error", 0)
  end
end

function cgOpenSettingsMenu()
  local items, actions = {}, {}
  local function item(label, checked, fn, flags)
    items[#items + 1] = (flags or "") .. (checked and "!" or "") .. label
    actions[#actions + 1] = fn
  end
  local function sub(label) items[#items + 1] = ">" .. label end
  local function gap() items[#items + 1] = "" end

  item("Tooltips", tooltipsEnabled, function()
    tooltipsEnabled = not tooltipsEnabled
    reaper.SetExtState("TK_ChordGun", "tooltipsEnabled", tostring(tooltipsEnabled), true)
  end)
  item("Ghost notes", cgGhostEnabled, function()
    cgGhostEnabled = not cgGhostEnabled
    reaper.SetExtState("TK_ChordGun_ImGui", "ghostNotes", cgGhostEnabled and "1" or "0", true)
  end)
  item("Sound check", cgSound.on, function()
    cgSound.on = not cgSound.on
    cgSound.closed, cgSound.problem, cgSound.checkAt, cgSound.rect = false, nil, nil, nil
    reaper.SetExtState("TK_ChordGun_ImGui", "soundCheck", cgSound.on and "1" or "0", true)
  end)
  item(windowIsDocked() and "Undock window" or "Dock window", false, function()
    if windowIsDocked() then
      setWindowShouldBeDocked(false)
      gfx.dock(0)
    else
      setWindowShouldBeDocked(true)
      gfx.dock(1)
    end
    guiShouldBeUpdated = true
  end)
  gap()
  sub("Theme")
  for n, o in ipairs(CG_THEME_ORDER) do
    item(o[2], o[1] == themeMode, function() cgSetTheme(o[1]) end, n == #CG_THEME_ORDER and "<" or nil)
  end
  sub("Studio accent")
  for i, a in ipairs(CG_ACCENTS) do
    item(a[1], i == cgStudio.accent, function()
      cgStudio.accent = i
      reaper.SetExtState("TK_ChordGun_ImGui", "accent", tostring(i), true)
      cgStudio.build()
      if themeMode ~= 7 then cgSetTheme(7) else guiShouldBeUpdated = true end
    end, i == #CG_ACCENTS and "<" or nil)
  end
  gap()
  item("Monospace font", cgUI.useMono(), function()
    cgUI.toggleMono()
    guiShouldBeUpdated = true
  end)
  sub("Font size")
  for n, f in ipairs(CG_FONT_SCALES) do
    item(f[2], fontScale == f[1], function()
      fontScale = f[1]
      reaper.SetExtState("TK_ChordGun", "fontScale", tostring(fontScale), true)
      guiShouldBeUpdated = true
    end, n == #CG_FONT_SCALES and "<" or nil)
  end
  gap()
  local fixed = reaper.GetExtState("TK_ChordGun", "useFixedRatio") ~= "0"
  item("Fixed aspect ratio", fixed, function()
    reaper.SetExtState("TK_ChordGun", "useFixedRatio", fixed and "0" or "1", true)
    if not fixed then
      local targetH = math.floor(gfx.w * (baseHeight / getDynamicBaseWidth()))
      gfx.init("", gfx.w, targetH)
    end
    guiShouldBeUpdated = true
  end)
  sub("Window size")
  for n, w in ipairs(CG_WINDOW_SCALES) do
    item(w[2], false, function()
      reaper.SetExtState("TK_ChordGun", "useFixedRatio", "1", true)
      gfx.init("", math.floor(getDynamicBaseWidth() * w[1]), math.floor(baseHeight * w[1]))
      guiShouldBeUpdated = true
    end, n == #CG_WINDOW_SCALES and "<" or nil)
  end
  gap()
  item("Help / shortcuts", false, function() showHelpWindow() end)
  sub("Links")
  item("GitHub: TouristKiller/TK-Scripts", false, function() cgOpenURL("https://github.com/TouristKiller/TK-Scripts") end)
  item("REAPER Forum: ChordGun Thread", false, function() cgOpenURL("https://forum.cockos.com/showthread.php?t=213180") end, "<")

  cgOpenMenu(table.concat(items, "|"), function(selection)
    if actions[selection] then actions[selection]() end
  end)
end

-- Rhythm (Core: progressionRhythm): its own setting in the ImGui face; Classic
-- has no button and stays on "full"
CG_RHYTHM_NAMES = {
  full = "Full", half = "Half", quarters = "Quarters", eighths = "8ths",
  sixteenths = "16ths", triplets = "Triplets", offbeat = "Off-beat",
  charleston = "Charleston", tresillo = "Tresillo", bassoff = "Bass + off",
  oompah = "Oom-pah", waltz = "Waltz",
}
CG_RHYTHM_INFO = {
  full = "each chord sounds for its whole slot",
  half = "the chord every two beats",
  quarters = "the chord on every beat",
  eighths = "the chord twice a beat",
  sixteenths = "the chord four times a beat",
  triplets = "the chord three times a beat",
  offbeat = "each beat a rest, then the chord on the \"and\"",
  charleston = "on 1, then on the \"and\" of 2",
  tresillo = "3 + 3 + 2 eighths over two beats",
  bassoff = "the bass on the beat, the chord on the \"and\"",
  oompah = "the bass on 1, the chord on 2",
  waltz = "the bass on 1, the chord on 2 and 3",
}
do
  local saved = reaper.GetExtState("TK_ChordGun_ImGui", "rhythm")
  if CG_RHYTHM_NAMES[saved] and (saved == "full" or CG_RHYTHM_PATTERNS[saved]) then
    progressionRhythm = saved
  end
end

function cgChooseRhythm(mode)
  cgSetRhythm(mode)
  reaper.SetExtState("TK_ChordGun_ImGui", "rhythm", mode, true)
  guiShouldBeUpdated = true
end

-- grouped: steady, off the beat, bass + chord
function cgRhythmMenu()
  local items = {}
  for _, mode in ipairs(CG_RHYTHM_GROUPS) do
    if mode == 0 then
      items[#items + 1] = ""
    else
      items[#items + 1] = (progressionRhythm == mode and "!" or "") .. CG_RHYTHM_NAMES[mode]
    end
  end
  gfx.x, gfx.y = gfx.mouse_x, gfx.mouse_y
  cgOpenMenu(table.concat(items, "|"), function(selection)
    if CG_RHYTHMS[selection] then cgChooseRhythm(CG_RHYTHMS[selection]) end
  end)
end

function cgRhythmTooltip()
  local lines = { "Rhythm of the progression, for Play and Insert:" }
  for _, mode in ipairs(CG_RHYTHM_GROUPS) do
    if mode ~= 0 then
      lines[#lines + 1] = (progressionRhythm == mode and "> " or "   ") ..
        CG_RHYTHM_NAMES[mode] .. ": " .. CG_RHYTHM_INFO[mode]
    end
  end
  lines[#lines + 1] = "Bass: the Bass button's note; with Bass off, the root an octave down."
  lines[#lines + 1] = "A slot shorter than the pattern plays in full."
  lines[#lines + 1] = "Click: next rhythm | Right-Click: choose"
  return table.concat(lines, "\n")
end

-- A card as high as the chord display (as Import): "Rhythm", the rhythm's
-- name, and its pattern drawn as blocks over a few beats (chord hits full
-- height, bass hits low). Click: the next rhythm; right-click: pick one.
function cgAddRhythmCard(iface, x, y, w, h)
  iface:addSimpleButton("Rhythm", x, y, w, h, function()
    local nextMode = CG_RHYTHMS[1]
    for i, mode in ipairs(CG_RHYTHMS) do
      if mode == progressionRhythm then nextMode = CG_RHYTHMS[i % #CG_RHYTHMS + 1] end
    end
    cgChooseRhythm(nextMode)
  end, cgRhythmMenu, cgRhythmTooltip, true)
  local btn = iface.elements[#iface.elements]
  btn.draw = function(self, ctx, dl, bx, by, hovered, held)
    local on = progressionRhythm ~= "full"
    local col = cgUI.pill(ctx, dl, bx, by, self.width, self.height, hovered, held, on, "bottom")
    local name = CG_RHYTHM_NAMES[progressionRhythm] or "Full"
    local face, size, flags = cgUI.defaultFont()
    local small = math.max(8, size - 3)
    local roomW = self.width - s(8)
    -- both lines shrink together until the wider one fits (8 px at least)
    local lw, lh = cgUI.textSize(ctx, "Rhythm", face, small, flags)
    local nw, nh = cgUI.textSize(ctx, name, face, size, flags)
    while size > 8 and math.max(lw, nw) > roomW do
      size, small = size - 1, math.max(8, small - 1)
      lw, lh = cgUI.textSize(ctx, "Rhythm", face, small, flags)
      nw, nh = cgUI.textSize(ctx, name, face, size, flags)
    end
    local gap = math.max(2, math.floor(nh * 0.25))
    local barH = math.max(4, math.floor(nh * 0.45))
    local total = lh + gap + nh + gap + barH
    local ty = math.floor(by + (self.height - total) / 2)
    local dim = on and col or cgUI.themeColor("textNormal", 0.65)
    cgUI.drawText(ctx, dl, bx + (self.width - lw) / 2, ty, "Rhythm", dim, face, small, flags)
    cgUI.drawText(ctx, dl, bx + (self.width - nw) / 2, ty + lh + gap, name, col, face, size, flags)
    -- the pattern over span beats: one beat for the fast ones, two beats,
    -- or a whole pattern when it is longer (Waltz: three)
    local pattern = CG_RHYTHM_PATTERNS[progressionRhythm]
    local span = 2
    if pattern then
      if pattern.unit < 1 then span = 1 elseif pattern.unit > 2 then span = pattern.unit end
    end
    local py = ty + lh + gap + nh + gap
    local pw = math.min(roomW, math.floor(nh * 3.2))
    local px = math.floor(bx + (self.width - pw) / 2)
    local perBeat = pw / span
    local r = math.max(1, math.floor(barH / 3))
    local faint = cgUI.themeColor("textNormal", 0.18)
    for beat = 0, span - 1 do
      local x0 = px + beat * perBeat
      ImGui.DrawList_AddRectFilled(dl, x0 + 1, py, x0 + perBeat - 1, py + barH, pattern and faint or col, r)
    end
    if not pattern then return end
    local lowH = math.max(2, math.floor(barH / 2))
    local u = 0
    while u * pattern.unit < span - 1e-6 do
      for _, hit in ipairs(pattern.hits) do
        local at = u * pattern.unit + hit[1]
        if at < span - 1e-6 then
          local x1 = px + at * perBeat + 1
          local x2 = px + math.min(at + hit[2], span) * perBeat - 1
          if x2 < x1 + 1 then x2 = x1 + 1 end
          local top = (hit[3] == "bass") and (py + barH - lowH) or py
          ImGui.DrawList_AddRectFilled(dl, x1, top, x2, py + barH, col, r)
        end
      end
      u = u + 1
    end
  end
end

-- make-over: a pill with a line icon before its text (Undo, Redo, Key);
-- isEnabled (optional) dims it and makes the click do nothing
function cgAddIconPill(iface, icon, text, x, y, w, h, onClick, isEnabled, getTooltip, stacked)
  iface:addSimpleButton(text, x, y, w, h, function()
    if not isEnabled or isEnabled() then onClick() end
  end, nil, getTooltip, true)
  local btn = iface.elements[#iface.elements]
  btn.draw = function(self, ctx, dl, bx, by, hovered, held)
    local enabled = not isEnabled or isEnabled()
    local col = cgUI.pill(ctx, dl, bx, by, self.width, self.height, enabled and hovered, enabled and held, false, "bottom")
    if not enabled then col = cgUI.themeColor("textNormal", 0.3) end
    -- icon and text sized together; with a bigger font both shrink until
    -- they fit inside the pill (never below an 8 px font)
    local face, size, flags = cgUI.defaultFont()
    local tw, th = cgUI.textSize(ctx, text, face, size, flags)
    local roomW, roomH = self.width - s(8), self.height - s(6)
    local function parts()
      if stacked then
        local isz = math.floor(th * 1.5)
        return isz, math.max(2, math.floor(th * 0.25))
      end
      local isz = math.floor(math.min(self.height * 0.62, th * 1.2))
      return isz, math.max(2, math.floor(isz * 0.2))
    end
    local isz, gap = parts()
    while size > 8 and ((stacked and (isz + gap + th > roomH or tw > roomW)) or (not stacked and isz + gap + tw > roomW)) do
      size = size - 1
      tw, th = cgUI.textSize(ctx, text, face, size, flags)
      isz, gap = parts()
    end
    if stacked then
      local iy = math.floor(by + (self.height - (isz + gap + th)) / 2)
      cgUI.icon(dl, icon, math.floor(bx + (self.width - isz) / 2), iy, isz, col)
      cgUI.drawText(ctx, dl, bx + (self.width - tw) / 2, iy + isz + gap, text, col, face, size, flags)
      return
    end
    local ix = math.floor(bx + (self.width - (isz + gap + tw)) / 2)
    cgUI.icon(dl, icon, ix, by + math.floor((self.height - isz) / 2), isz, col)
    cgUI.drawText(ctx, dl, ix + isz + gap, by + (self.height - th) / 2, text, col, face, size, flags)
  end
end

-- make-over: the TK Scale Filter JSFX instances in a track's Input FX (their
-- FX indexes, 0x1000000-based); none without a track
function cgScaleFilterFx(track)
  local list = {}
  if not track then return list end
  for i = 0, reaper.TrackFX_GetRecCount(track) - 1 do
    local _, name = reaper.TrackFX_GetFXName(track, i + 0x1000000, "")
    if name and name:match("TK Scale Filter") then list[#list + 1] = i + 0x1000000 end
  end
  return list
end

-- make-over: one filter pill (user's choice 2026-12-08; the separate Filter
-- FX pill is gone). The JSFX follows the mode on the selected track: On /
-- Remap put it in the Input FX when it is missing, Off takes it out again -
-- unless MIDI Trigger is on, which needs the same JSFX to block its notes.
-- The mode itself stays global (every track's JSFX reads it).

-- add the JSFX to the track (one undo step); false when that failed
function cgAddScaleFilterFx(track)
  if not track then reaper.ShowMessageBox("Please select a track first!", "No Track Selected", 0) return false end
  reaper.Undo_BeginBlock()
  local fxIndex = addScaleFilterToInputFX(track)
  reaper.Undo_EndBlock("ChordGun: Add TK Scale Filter to Input FX", -1)
  if fxIndex < 0 then reaper.ShowMessageBox("Could not add TK Scale Filter.", "Setup Failed", 0) return false end
  return true
end

-- take every copy out of the track (one undo step), not while MIDI Trigger
-- needs it
function cgRemoveScaleFilterFx(track)
  local found = cgScaleFilterFx(track)
  if #found == 0 or midiTriggerEnabled then return end
  reaper.Undo_BeginBlock()
  for i = #found, 1, -1 do reaper.TrackFX_Delete(track, found[i]) end
  reaper.Undo_EndBlock("ChordGun: Remove TK Scale Filter from Input FX", -1)
end

-- set a mode (0 Off, 1 On, 2 Remap) and make the selected track match
function cgSetScaleFilter(mode)
  local track = reaper.GetSelectedTrack(0, 0)
  if mode == 0 then
    cgRemoveScaleFilterFx(track)
  elseif #cgScaleFilterFx(track) == 0 and not cgAddScaleFilterFx(track) then
    return
  end
  if scaleFilterMode ~= mode then setScaleFilterMode(mode) end
end

-- click: Off -> On -> Remap -> Off; while struck through (on, but not on
-- this track) the click only puts the JSFX here, so the mode works here too
function cgFilterClick()
  if cgScaleFilterInactive() then
    cgAddScaleFilterFx(reaper.GetSelectedTrack(0, 0))
    return
  end
  cgSetScaleFilter((scaleFilterMode + 1) % 3)
end

-- right-click: pick a mode straight away
function cgFilterMenu()
  local names = { "Off", "On", "Remap" }
  local items = {}
  for i, n in ipairs(names) do items[i] = (scaleFilterMode == i - 1 and "!" or "") .. "Filter: " .. n end
  items[3] = (scaleFilterMode == 2 and "!" or "") .. "Remap"
  gfx.x, gfx.y = gfx.mouse_x, gfx.mouse_y
  cgOpenMenu(table.concat(items, "|"), function(sel)
    if sel >= 1 and sel <= 3 then cgSetScaleFilter(sel - 1) end
  end)
end

-- make-over: Transpose. The key and every chord in the slots move a
-- semitone together, so the slots keep their degrees and stay in the key.
-- A slot's root runs tonic..tonic+11 (scaleNotes); past 1 or 23 it wraps
-- by an octave and the slot's octave makes up for it, so it sounds a
-- semitone away, not an octave.
function cgTranspose(d)
  local newTonic = ((getScaleTonicNote() - 1 + d) % 12) + 1
  setScaleTonicNote(newTonic)
  updateScaleData()
  updateScaleDegreeHeaders()
  for _, slot in pairs(chordProgression) do
    if type(slot) == "table" then
      local chord, root = resolveSlotChord(slot)
      if chord and root then
        root = root + d
        local octave = slot.octave or getOctave()
        if root < 1 then root, octave = root + 12, octave - 1 end
        if root > 23 then root, octave = root - 12, octave + 1 end
        slot.rootNote, slot.octave, slot.chordCode = root, octave, chord.code
        slot.text = getNoteName(root) .. chord["display"]
      end
    end
  end
  setChordText("")
  guiShouldBeUpdated = true
end

-- make-over: Import. The chords of the selected MIDI item become the slots.
-- A chord starts where notes start together (within 0.1 quarter note); it is
-- what sounds just after that moment, so a bass held under two chords counts
-- in both. The existing recogniser (analyzeChord) names it; single notes and
-- unknown note sets are skipped, the same chord twice in a row is one slot.
-- Its length (in quarter notes, so tempo does not matter) becomes beats x
-- repeats from the slot's own choices (0.5/1/2/4/8 x 1..4); its octave
-- follows the item's lowest note (not a bass far below the chord), and
-- that note's chord tone gives the inversion (E G C = C, first inversion). Returns a list or nil + a reason.
function cgReadItemChords(item)
  if not item then return nil, "no MIDI item selected" end
  local take = reaper.GetActiveTake(item)
  if not take or not reaper.TakeIsMIDI(take) then return nil, "the selected item is not MIDI" end
  local pos = reaper.GetMediaItemInfo_Value(item, "D_POSITION")
  local qs = reaper.TimeMap2_timeToQN(0, pos)
  local qe = reaper.TimeMap2_timeToQN(0, pos + reaper.GetMediaItemInfo_Value(item, "D_LENGTH"))
  local _, count = reaper.MIDI_CountEvts(take)
  local notes, maxEnd = {}, qs
  for i = 0, (count or 0) - 1 do
    local ok, _, muted, sp, ep, _, pitch = reaper.MIDI_GetNote(take, i)
    if ok and not muted then
      local s1 = math.max(qs, reaper.MIDI_GetProjQNFromPPQPos(take, sp))
      local e1 = math.min(qe, reaper.MIDI_GetProjQNFromPPQPos(take, ep))
      if e1 > s1 then
        notes[#notes + 1] = { s = s1, e = e1, p = pitch }
        if e1 > maxEnd then maxEnd = e1 end
      end
    end
  end
  if #notes == 0 then return nil, "the selected item has no notes" end
  table.sort(notes, function(a, b) return a.s < b.s end)
  -- one strike = the notes that start within a 16th (0.25 QN) of its first
  -- note: played chords are seldom exactly together (the bass often leads),
  -- and a tighter window split them into "D5" + "D" (user's item 2026-12-07)
  local win = 0.25
  local strikes = {}
  for _, n in ipairs(notes) do
    local st = strikes[#strikes]
    if st and n.s <= st.first + win then st.last = n.s
    else strikes[#strikes + 1] = { first = n.s, last = n.s } end
  end
  local found = {}
  for k, st in ipairs(strikes) do
    local b = st.first
    -- look just after the strike's last note; a note of the strike before
    -- that rings on into it only briefly (legato) is left out, a held note
    -- (a bass under two chords) stays
    local t = math.min(st.last + 0.02, (strikes[k + 1] and strikes[k + 1].first or math.huge) - 0.001)
    local pitches = {}
    for _, n in ipairs(notes) do
      if n.s <= t and n.e > t and (n.s >= b - 0.001 or n.e > t + 0.5) then pitches[#pitches + 1] = n.p end
    end
    table.sort(pitches)
    local a = #pitches >= 2 and analyzeChord(pitches)
    local chord = a and findChordByCode(a.code)
    if chord then
      local prev = found[#found]
      if not (prev and prev.pc == a.root and prev.chord.code == chord.code) then
        -- the register: the lowest note, unless it is a bass an octave or
        -- more below the rest (then the chord would sound in the bass)
        local low = pitches[1]
        if #pitches >= 3 and pitches[2] - pitches[1] >= 12 then low = pitches[2] end
        found[#found + 1] = { start = b, pc = a.root, chord = chord, low = low }
      end
    end
  end
  if #found == 0 then return nil, "no chords found in the selected item" end
  for j, c in ipairs(found) do
    c.length = math.max(0.5, math.floor(((found[j + 1] and found[j + 1].start or maxEnd) - c.start) * 2 + 0.5) / 2)
  end
  return found
end

-- the slot's beats x repeats closest to a length in quarter notes (longer
-- beats win a tie)
function cgBeatsRepeats(length)
  local bestB, bestR, bestD = 1, 1, math.huge
  for _, b in ipairs(chordBeatsValues) do
    for r = 1, 4 do
      local d = math.abs(b * r - length)
      if d < bestD - 0.0001 or (math.abs(d - bestD) < 0.0001 and b > bestB) then bestB, bestR, bestD = b, r, d end
    end
  end
  return bestB, bestR
end

function cgImportSelectedItem()
  local found, why = cgReadItemChords(reaper.GetSelectedMediaItem(0, 0))
  if not found then return end
  cgSlotsNeeded(#found)
  local tonic = getScaleTonicNote()
  local slots = {}
  for i = 1, math.min(#found, maxProgressionSlots) do
    local c = found[i]
    local root = c.pc + 1
    if root < tonic then root = root + 12 end
    -- the root at or below the lowest note: noteValue = root - 1 + (octave + 1) * 12
    local rootMidi = c.low - ((c.low - c.pc) % 12)
    local octave = math.floor((rootMidi - (root - 1)) / 12) - 1
    octave = math.max(getOctaveMin(), math.min(getOctaveMax(), octave))
    -- the grid column of the root, when it is in the key (playing a slot
    -- selects it); 1 otherwise, as resolveSlotChord goes by root + code
    local degree, typeIndex = 1, 1
    for d, sn in ipairs(scaleNotes) do
      if (sn - 1) % 12 == c.pc then
        degree = d
        for t, ch in ipairs(scaleChords[d] or {}) do
          if ch.code == c.chord.code then typeIndex = t break end
        end
        break
      end
    end
    -- the inversion: which chord tone (root position order) is the lowest
    -- note; a bass that is no chord tone keeps root position
    local inversion, k = 0, 0
    local pattern = c.chord["pattern"] or ""
    for n = 0, #pattern - 1 do
      if pattern:sub(n + 1, n + 1) == "1" then
        if (c.pc + n) % 12 == c.low % 12 then inversion = k break end
        k = k + 1
      end
    end
    local beats, repeats = cgBeatsRepeats(c.length)
    slots[i] = {
      scaleNoteIndex = degree, chordTypeIndex = typeIndex,
      text = getNoteName(root) .. c.chord["display"],
      beats = beats, repeats = repeats, octave = octave, inversion = inversion,
      rootNote = root, chordCode = c.chord.code,
    }
  end
  chordProgression = slots
  progressionLength = math.max(1, #slots) -- the loop ends at the last chord
  cgLoopEndChosen = false
  resetTransientState("playback")
  cgImport.left = math.max(0, #found - maxProgressionSlots)
  cgImport.at = nil  -- look again (the tooltip tells what was left out)
  guiShouldBeUpdated = true
end

-- what Import would do now, looked up at most every 0.3 s (reading every
-- note each frame is too much): count = chords found, why = the reason when 0
cgImport = { count = 0, why = "no MIDI item selected", left = 0 }
function cgImportState()
  local now = reaper.time_precise()
  if cgImport.at and now - cgImport.at < 0.3 then return cgImport end
  cgImport.at = now
  local item = reaper.GetSelectedMediaItem(0, 0)
  local take = item and reaper.GetActiveTake(item)
  local key = tostring(item)
  if take and reaper.TakeIsMIDI(take) and reaper.MIDI_GetHash then
    local _, hash = reaper.MIDI_GetHash(take, true, "")
    key = key .. (hash or "") .. reaper.GetMediaItemInfo_Value(item, "D_LENGTH")
  end
  if key ~= cgImport.key then
    cgImport.key = key
    local found, why = cgReadItemChords(item)
    cgImport.count, cgImport.why = found and #found or 0, why
    cgImport.left = 0
  end
  return cgImport
end

-- make-over: Undo / Redo for the slots, the loop end and the key. Each frame compares the
-- slots + key with the last kept state; a change is kept once the mouse is
-- up and it has stood still for 0.35 s, so a drag or a run of wheel steps
-- is one undo step. Up to 100 steps; a new change clears Redo.
cgHist = { undo = {}, redo = {} }

function cgHistSer(v)
  if type(v) ~= "table" then return tostring(v) end
  local parts = {}
  for k, x in pairs(v) do parts[#parts + 1] = tostring(k) .. "=" .. cgHistSer(x) end
  table.sort(parts)
  return "{" .. table.concat(parts, ",") .. "}"
end

function cgHistCopy(v)
  if type(v) ~= "table" then return v end
  local t = {}
  for k, x in pairs(v) do t[k] = cgHistCopy(x) end
  return t
end

function cgHistKey() return getScaleTonicNote() .. ":" .. progressionLength .. ":" .. cgHistSer(chordProgression) end

function cgHistSnapshot(key)
  return { key = key or cgHistKey(), slots = cgHistCopy(chordProgression), tonic = getScaleTonicNote(), length = progressionLength, chosen = cgLoopEndChosen }
end

function cgHistCommit()
  local h = cgHist
  h.undo[#h.undo + 1] = h.kept
  if #h.undo > 100 then table.remove(h.undo, 1) end
  h.kept = cgHistSnapshot()
  h.redo = {}
end

function cgHistTick()
  local h = cgHist
  local key = cgHistKey()
  local now = reaper.time_precise()
  if not h.kept then h.kept, h.lastKey = cgHistSnapshot(key), key return end
  if key ~= h.lastKey then h.lastKey, h.changedAt = key, now end
  if key ~= h.kept.key and (gfx.mouse_cap & 3) == 0 and now - (h.changedAt or 0) > 0.35 then
    cgHistCommit()
  end
end

function cgHistRestore(state)
  if state.tonic ~= getScaleTonicNote() then
    setScaleTonicNote(state.tonic)
    updateScaleData()
    updateScaleDegreeHeaders()
    setChordText("")
  end
  cgSlotsNeeded(state.length)
  chordProgression = cgHistCopy(state.slots)
  progressionLength, cgLoopEndChosen = state.length, state.chosen
  resetTransientState("playback")
  cgHist.lastKey = cgHistKey()
  guiShouldBeUpdated = true
end

-- a change not kept yet counts as the newest step
function cgHistSettle()
  if cgHist.kept and cgHistKey() ~= cgHist.kept.key then cgHistCommit() end
end

function cgCanUndo()
  return #cgHist.undo > 0 or (cgHist.kept ~= nil and cgHist.lastKey ~= cgHist.kept.key)
end
function cgCanRedo() return #cgHist.redo > 0 end

function cgUndo()
  cgHistSettle()
  local h = cgHist
  if #h.undo == 0 then return end
  h.redo[#h.redo + 1] = h.kept
  h.kept = table.remove(h.undo)
  cgHistRestore(h.kept)
end

function cgRedo()
  cgHistSettle()
  local h = cgHist
  if #h.redo == 0 then return end
  h.undo[#h.undo + 1] = h.kept
  h.kept = table.remove(h.redo)
  cgHistRestore(h.kept)
end

-- make-over: the last chosen chord, shown dimmed in the chord display while
-- nothing sounds (it used to be the accent text at the top right). Core's
-- updateChordText packs it into one padded string (chordText, also kept in
-- the project); the wrapper keeps the parts, so long names and long note
-- lists do not run together. A chordText from before (a reopened project)
-- is split again by cgSplitChordText.
cgOrigUpdateChordText = cgOrigUpdateChordText or updateChordText
function updateChordText(root, chord, chordNotesArray)
  cgOrigUpdateChordText(root, chord, chordNotesArray)
  cgLastChordInfo = {
    text = getChordText(),
    name = getNoteName(root) .. chord["display"] .. getChordInversionText(chordNotesArray),
    notes = getNotesString(chordNotesArray):gsub(",", " "),
    octave = getChordInversionOctaveIndicator(#chordNotesArray),
  }
end

function cgSplitChordText(t)
  local info = { text = t, octave = "" }
  local words = {}
  for w in t:gmatch("%S+") do
    if w:match("^[+-]%d*$") then info.octave = w else words[#words + 1] = w end
  end
  local name, notes = words[1], words[2]
  if name and not notes and name:find(",") then
    -- a long name glued to a long note list: the notes start at the first
    -- note name followed by a comma
    local a, b = name:match("^(.-)([A-G][#b]?,.*)$")
    if a and a ~= "" then name, notes = a, b end
  end
  if not name then return nil end
  info.name = name
  info.notes = (notes or ""):gsub(",", " ")
  return info
end

function cgRestChord()
  local t = getChordText()
  if not t or not t:find("%S") then return nil end
  if not (cgLastChordInfo and cgLastChordInfo.text == t) then
    cgLastChordInfo = cgSplitChordText(t)
  end
  return cgLastChordInfo
end

function Interface:addBottomFrame()


	local xMargin = s(8)
	local yMargin = sy(8) + (self.keySelectionFrameHeight or sy(25)) + sy(6)
	local xPadding = sx(7)
	local yPadding = sy(30)
	local headerHeight = sy(25)
	local inversionLabelWidth = sx(80)
	local inversionValueBoxWidth = s(55)

	local chordButtonsFrameHeight = self.height - yMargin
	self:addFrame(xMargin+dockerXPadding, yMargin, self.width - 2 * xMargin, chordButtonsFrameHeight)
  
  local topRowXPadding = sx(-8)
  -- make-over: Hold, Kill, Filter, JSFX, Trigger (what happens to the
  -- notes you play); Filter / JSFX / Trigger are made in
  -- addProgressionControls, where their handlers live. Strum and Arp moved
  -- to the bottom rows.
  self:addHoldButton(xMargin, yMargin, topRowXPadding)
  self:addKillButton(xMargin, yMargin, topRowXPadding)

  -- Filter and Genre Dropdowns
  local inScaleButtonX = topButtonXPos(xMargin, topRowXPadding, 4)
  local inScaleButtonY = topButtonYPos(yMargin)
  local buttonWidth = sx(140)
  local buttonHeight = topButtonHeight()
  
  -- Chord Style dropdown: Simple, Standard, Extended, Ambient, Jazz, Pop, Neo-Soul
  local styleOptions = {"Simple", "Standard", "Extended", "Ambient", "Jazz", "Pop", "Neo-Soul"}
  
  local onStyleSelect = function(index)
      chordStyle.mode = index
      reaper.SetExtState("TK_ChordGun", "chordStyleMode", tostring(chordStyle.mode), true)
      chordListScrollOffset = 0
      updateScaleChords()
      guiShouldBeUpdated = true
  end
  
  self:addDropdown(inScaleButtonX+dockerXPadding, inScaleButtonY, buttonWidth, buttonHeight, styleOptions, chordStyle.mode, onStyleSelect)
  -- make-over labels: the closed field says what it is ("Style: Jazz")
  self.elements[#self.elements].prefix = "Style: "

  -- "All" checkbox (show out-of-scale chords)
  local allCheckX = inScaleButtonX + buttonWidth + sx(8)
  -- make-over labels: "All chords", wider (was "All", sx(32))
  local allCheckWidth = sx(78)
  self:addToggleButton(
    "All chords",
    allCheckX + dockerXPadding,
    inScaleButtonY,
    allCheckWidth,
    buttonHeight,
    function() return chordStyle.showAll end,
    function()
      chordStyle.showAll = not chordStyle.showAll
      reaper.SetExtState("TK_ChordGun", "chordStyleShowAll", chordStyle.showAll and "1" or "0", true)
      chordListScrollOffset = 0
      updateScaleChords()
      guiShouldBeUpdated = true
    end,
    nil,
    function() return "Toggle: Also show chords outside the key" end,
    true
  )

  -- make-over: the chord text left the top bar (the chord display shows the
  -- last chosen chord now), so the note length dropdown has Classic's room
  -- again (200 wide, 32 after All)
  local lenButtonX = allCheckX + allCheckWidth + sx(32)
  local lenButtonY = topButtonYPos(yMargin)
  local lenLabelWidth = sx(120)
  local lenButtonWidth = sx(200)
  self:addNoteLengthControl(lenButtonX, lenButtonY, {showLabel = true, buttonWidth = lenButtonWidth, labelWidth = lenLabelWidth})


  self:addPianoKeyboard(xMargin, yMargin, xPadding, yPadding, headerHeight)
  self:addProgressionSlots(xMargin, yMargin, xPadding, yPadding, headerHeight)
  self:addProgressionControls(xMargin, yMargin, xPadding, yPadding, headerHeight)

  self:addHeaders(xMargin, yMargin, xPadding, yPadding, headerHeight)
	self:addChordButtons(xMargin, yMargin, xPadding, yPadding, headerHeight)
  self:addGridScroll(xMargin, yMargin, xPadding, yPadding, headerHeight)
end


function Interface:addInversionLabel(xMargin, yMargin, xPadding, inversionLabelWidth, inversionValueBoxWidth)

  local inversionLabelText = "Inversion:"
  
  local contentRight = getTopFrameContentRight(xMargin)
  local spacing = s(13)
  local inversionLabelRightX = contentRight - inversionValueBoxWidth - spacing
  local inversionLabelXPos = inversionLabelRightX - inversionLabelWidth
  
  local inversionLabelYPos = yMargin + sy(4)
  local inversionLabelTextHeight = sy(24)

  self:addLabel(inversionLabelXPos+dockerXPadding, inversionLabelYPos, inversionLabelWidth, inversionLabelTextHeight, function() return inversionLabelText end, {align = "right"})
end

function Interface:addInversionValueBox(xMargin, yMargin, xPadding, inversionValueBoxWidth)

  local contentRight = getTopFrameContentRight(xMargin)
  local pickerLeftShift = s(8)
  local inversionValueBoxXPos = contentRight - inversionValueBoxWidth - pickerLeftShift
  
  local inversionValueBoxYPos = yMargin + sy(9)
  local inversionValueBoxHeight = sy(15)
  self:addChordInversionValueBox(inversionValueBoxXPos+dockerXPadding, inversionValueBoxYPos, inversionValueBoxWidth, inversionValueBoxHeight)
end

-- Make-over: the grid has as many columns as the scale has notes (at least
-- 7, at most 10), and they share the width the 10 columns of 104 had: a
-- 7-note scale gets 7 wide columns instead of 7 plus 3 empty ones. More
-- than 10 notes: as before (10-column width, the headers run on).
function cgGridColumns()
  local n = #scaleNotes
  if n < 7 then n = 7 elseif n > 10 then n = 10 end
  return n
end
function cgGridColumnWidth()
  local spacing = sx(2)
  -- make-over: sx(20) less, for the scroll column right of the grid
  return math.floor((10 * (sx(104) + spacing) - sx(20)) / cgGridColumns()) - spacing
end

-- make-over: the grid's scroll column (was two arrow pills at the far
-- right of the bottom rows): up arrow level with the header chips, down
-- arrow at the foot of the grid, between them a bar showing which rows are
-- in view; arrows and bar dim when everything fits. Wheel as before.
function cgGridMaxRows()
  local m = 0
  if scaleChords then
    for _, chords in ipairs(scaleChords) do if #chords > m then m = #chords end end
  end
  return m
end

function cgGridScroll(d)
  local maxOffset = math.max(0, cgGridMaxRows() - maxVisibleRows)
  local o = math.max(0, math.min(maxOffset, chordListScrollOffset + d))
  if o ~= chordListScrollOffset then
    chordListScrollOffset = o
    guiShouldBeUpdated = true
  end
end

function cgDimTextHex()
  local text = getThemeColor("pillText") or getThemeColor("bottomButtonText") or "CCCCCC"
  local bg = getThemeColor("pill") or getThemeColor("bottomButtonBg") or "333333"
  return cgMixHex(text, bg, 0.6)
end

function Interface:addGridScroll(xMargin, yMargin, xPadding, yPadding, headerHeight)
  local spacing = sx(2)
  local gridRight = xMargin + xPadding + dockerXPadding + cgGridColumns() * (cgGridColumnWidth() + spacing)
  -- from just right of the grid to the right edge of the piano and slots
  local x = gridRight + sx(4)
  local w = xMargin + xPadding + dockerXPadding + (self.width - 2 * xMargin - 2 * xPadding) - x
  local rowH = cgChordRowHeight()
  -- the arrows line up with the header chips (a pill is inset s(1)) and
  -- with the foot of the last row of cards (cards end s(2) short)
  local ah = headerHeight - getHeaderRadius() + 2 * s(1)
  local top = yMargin + yPadding - s(1)
  local bottom = yMargin + yPadding + headerHeight - sy(3) + maxVisibleRows * (rowH + spacing) - spacing - s(1)
  local function canUp() return chordListScrollOffset > 0 end
  local function canDown() return chordListScrollOffset < cgGridMaxRows() - maxVisibleRows end

  self:addSimpleButton("__ARROW_UP__", x, top, w, ah, function() cgGridScroll(-1) end, nil,
    function() return "Scroll the chords up (or use the mouse wheel)" end, true)
  self.elements[#self.elements].customTextColorFn = function() if not canUp() then return cgDimTextHex() end end

  self:addSimpleButton("__ARROW_DOWN__", x, bottom - ah, w, ah, function() cgGridScroll(1) end, nil,
    function() return "Scroll the chords down (or use the mouse wheel)" end, true)
  self.elements[#self.elements].customTextColorFn = function() if not canDown() then return cgDimTextHex() end end

  -- the bar: a thin groove, a thumb as long as the share of rows in view.
  -- Drag the thumb to scroll (user's ask 2026-12-08); a click above or below
  -- it scrolls a page. The drag lives in cgGridDrag, not in the element:
  -- every scroll step rebuilds the elements, the drag goes on regardless.
  local ty = top + ah + sy(4)
  local th = (bottom - ah - sy(4)) - ty
  if th < sy(12) then return end
  local function thumb(by, h)
    local R, V = cgGridMaxRows(), maxVisibleRows
    if R <= V then return nil end
    local len = math.max(sy(12), math.floor(h * V / R))
    local pos = by + math.floor((h - len) * chordListScrollOffset / (R - V))
    return pos, len
  end
  self:addSimpleButton("", x, ty, w, th, nil, nil, function()
    if cgGridMaxRows() <= maxVisibleRows then return "All chords are in view" end
    return "Rows " .. (chordListScrollOffset + 1) .. "-" .. math.min(cgGridMaxRows(), chordListScrollOffset + maxVisibleRows) .. " of " .. cgGridMaxRows() .. " | Drag the bar, or click above or below it: a page"
  end, false)
  local bar = self.elements[#self.elements]
  bar.draw = function(b, ctx, dl, bx, by, hovered, held)
    local cx = math.floor(bx + b.width / 2)
    ImGui.DrawList_AddRectFilled(dl, cx - s(1), by, cx + s(1) + 1, by + b.height, cgUI.color(cgDimTextHex(), 0.5), s(1))
    local pos, len = thumb(by, b.height)
    if not pos then return end
    local hex = getThemeColor("accent") or getThemeColor("pillText") or getThemeColor("bottomButtonText") or "CCCCCC"
    -- a slim thumb (8 px wide at scale 1), fully lit while dragged
    local half = math.max(2, s(4))
    local lit = cgGridDrag and 1 or (hovered and 0.95 or 0.7)
    ImGui.DrawList_AddRectFilled(dl, cx - half + 1, pos, cx + half + 1, pos + len, cgUI.color(hex, lit), half)
  end
  local function barFrame(b, ctx, dl)
    local bx, by, hovered, press = cgUI.button(ctx, b)
    b:draw(ctx, dl, bx, by, hovered, false)
    local _, my = ImGui.GetMousePos(ctx)
    if press == "left" then
      mouseButtonIsNotPressedDown = false
      local pos, len = thumb(by, b.height)
      if pos and my >= pos and my <= pos + len then
        cgGridDrag = { grab = my - pos }
      elseif pos then
        cgGridScroll(my < pos and -maxVisibleRows or maxVisibleRows)
      end
    end
    if cgGridDrag then
      if not ImGui.IsMouseDown(ctx, ImGui.MouseButton_Left) then
        cgGridDrag = nil
      else
        local R, V = cgGridMaxRows(), maxVisibleRows
        local _, len = thumb(by, b.height)
        if len then
          local frac = (my - cgGridDrag.grab - by) / math.max(1, b.height - len)
          cgGridScroll(math.floor(frac * (R - V) + 0.5) - chordListScrollOffset)
        end
      end
    end
  end
  bar.update = function(b)
    cgUI.queueTooltip(b)
    cgUI.place(b, barFrame)
  end
end

function Interface:addHeaders(xMargin, yMargin, xPadding, yPadding, headerHeight)
  
  local numColumns = math.max(cgGridColumns(), #scaleNotes)

  for i = 1, numColumns do

    local headerWidth = cgGridColumnWidth()
    local innerSpacing = sx(2)

    local headerXpos = xMargin+xPadding-sx(1) + headerWidth * (i-1) + innerSpacing * i
    local headerYpos = yMargin+yPadding
    
    local scaleIdx = i
    local textFunc = function() 
        if scaleIdx <= #scaleNotes then
            return getScaleDegreeHeader(scaleIdx) 
        else
            return "" 
        end
    end
    
    local columnIndex = (i <= #scaleNotes) and i or nil
    self:addHeader(headerXpos+dockerXPadding, headerYpos, headerWidth, headerHeight, textFunc, columnIndex)
  end
end

function Interface:addChordButtons(xMargin, yMargin, xPadding, yPadding, headerHeight)

  local numColumns = cgGridColumns()
  
  local scaleNoteIndex = 1
  local currentNote = getScaleTonicNote()

  for colIndex = 1, numColumns do

    if colIndex <= #scaleNotes then
        
        while not noteIsInScale(currentNote) do
            currentNote = currentNote + 1
        end

        local rootNote = currentNote

        for chordTypeIndex, chord in ipairs(scaleChords[scaleNoteIndex]) do

            local chordInScale = chordObjectIsInScale(rootNote, chord)

            if not chordStyle.showAll and not chordInScale then
                goto continue
            end

            local visualRowIndex = chordTypeIndex - chordListScrollOffset
            
            if visualRowIndex < 1 then 
                goto continue 
            end

            if visualRowIndex > maxVisibleRows then
                goto continue
            end

            local text = getScaleNoteName(scaleNoteIndex) .. chord['display']

            local buttonWidth = cgGridColumnWidth()
            local buttonHeight = cgChordRowHeight()
            local innerSpacing = sx(2)
            
            local xPos = xMargin + xPadding + buttonWidth * (colIndex-1) + innerSpacing * colIndex + dockerXPadding
            local yPos = yMargin + yPadding + headerHeight + buttonHeight * (visualRowIndex-1) + innerSpacing * (visualRowIndex-1) - sy(3)
    
            if yPos + buttonHeight < self.height - sy(10) then
                self:addChordButton(text, xPos, yPos, buttonWidth, buttonHeight, scaleNoteIndex, chordTypeIndex, chordInScale)   	
            end

            ::continue::
        end
        
        scaleNoteIndex = scaleNoteIndex + 1
        currentNote = currentNote + 1
    else
        -- Draw empty placeholder buttons for grid consistency
        for row = 1, maxVisibleRows do
            local buttonWidth = cgGridColumnWidth()
            local buttonHeight = cgChordRowHeight()
            local innerSpacing = sx(2)
            
            local xPos = xMargin + xPadding + buttonWidth * (colIndex-1) + innerSpacing * colIndex + dockerXPadding
            local yPos = yMargin + yPadding + headerHeight + buttonHeight * (row-1) + innerSpacing * (row-1) - sy(3)
            
            -- Add a disabled/empty button visual
            -- We use a dummy button that does nothing
            self:addSimpleButton("", xPos, yPos, buttonWidth, buttonHeight, function() end, nil, nil, true)
            
            -- Hack: Override the draw function of the last added element to make it look "empty"
            local btn = self.elements[#self.elements]
            -- same size and corners as a chord card, so the 4 px gaps stay even
            btn.draw = function(self, ctx, dl, x, y)
                local x2, y2 = x + self.width - s(2), y + self.height - s(2)
                local r = math.max(2, math.min(math.floor((y2 - y) / 2), s(4)))
                ImGui.DrawList_AddRectFilled(dl, x, y, x2, y2, cgUI.themeColor("chordOutOfScale"), r)
            end
        end
    end
  end
end
local workingDirectory = reaper.GetResourcePath() .. "/Scripts/TK Scripts/Midi/TK_ChordGun"


--clearConsoleWindow()

interfaceWidth = getInterfaceWidth()
interfaceHeight = getInterfaceHeight()

updateScaleData()
loadMidiTriggerMappings()

if not cgFrontendClaim("imgui") then return end

local interface = Interface:init("TK ChordGun (Mod of ChordGun by Pandabot)")
interface:startGui()

local function windowHasNotBeenClosed()
	return inputCharacter ~= -1
end

local function cleanup()

    cgFrontendRelease("imgui")

    if gfx.w and gfx.h then
        setInterfaceWidth(gfx.w)
        setInterfaceHeight(gfx.h)
        
        local dockState, xpos, ypos = gfx.dock(-1, 0, 0, 0, 0)
        setInterfaceXPosition(xpos)
        setInterfaceYPosition(ypos)
        setDockState(dockState)
    end

	cgFifths.close()
	

	cgHelp.close()

	-- Closing the window while a chord sounds used to leave those note-ons with
	-- no note-off ever following -- the one variant no key could still rescue,
	-- and a permanent stuck note in anything recorded retrospectively.
	stopAllNotesFromPlaying()

	-- The engine lives in the audio thread and would happily keep playing after
	-- the window is gone, so stop it and hand ownership back.
	if seqUseEngine() then
		seqStop()
		if seqTrackIsValid(seqEngineTrack) then
			seqReleaseEngine(seqEngineTrack)
		end
	end
end

local function main()

	-- Classic was opened and asked this one to close
	if not cgFrontendTick("imgui") then gfx.quit() end

	-- the window, and this frame's size, mouse and keys
	cgWin.beginFrame()

	-- button presses and menu choices from the previous frame
	cgRunLater()
	cgMenuMouseGuard()

	-- theme 8 follows TK Theme's colours as they change
	cgTk.follow()

	if gfx.w ~= interface.lastWidth or gfx.h ~= interface.lastHeight then

		if reaper.GetExtState("TK_ChordGun", "useFixedRatio") ~= "0" then
			local dynWidth = getDynamicBaseWidth()
			local targetRatio = dynWidth / baseHeight
			local currentRatio = gfx.w / gfx.h
			

			if math.abs(currentRatio - targetRatio) > 0.01 then

				local newHeight = math.floor(gfx.w / targetRatio)
				if newHeight ~= gfx.h then
					gfx.init("", gfx.w, newHeight)
					gfx.h = newHeight
				end
			end
		end

		interface.lastWidth = gfx.w
		interface.lastHeight = gfx.h
		interface.width = gfx.w
		interface.height = gfx.h
		setInterfaceWidth(gfx.w)
		setInterfaceHeight(gfx.h)
		interface.elements = {}
		currentWidth = gfx.w
		dockerXPadding = getDockerXPadding()
		interface:addDocker()
		interface:addTopFrame()
		interface:addBottomFrame()
	end

	handleInput(interface)
	updateChordRecognition()

	if windowHasNotBeenClosed() then
		reaper.runloop(main)
	else
		cleanup()
	end
	
	interface:update()
	-- presses noticed while the parts drew act in this same frame (after all
	-- of them, still inside the window so a menu can open), not one script
	-- cycle (~33 ms) later: Classic played a chord in the frame of the press
	cgRunLater()
	-- Undo / Redo: keep this frame's slots + key when they changed
	cgHistTick()
	cgWin.endFrame()
	-- the Circle of Fifths window, when open
	cgFifths.frame()
	-- the Help window, when open
	cgHelp.frame()
end

reaper.atexit(cleanup)
main()



