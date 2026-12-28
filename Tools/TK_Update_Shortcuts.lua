-- @description TK Update Shortcuts
-- @author TouristKiller
-- @version 1.1.0
-- @changelog:
--   v1.1.0
--   + Knows the new names of the Patchbay in its own window, the Patchbay actions and Paranormal Bridge (TK FX BROWSER 3.8.0)
--   v1.0.0
--   + First version
-- @about
--   Some of my small scripts moved into other packages and got new names. This action gives your shortcuts,
--   toolbar buttons, menus, mouse modifiers and custom actions the new ones.
--   1. Install the new packages, but do not uninstall the old ones yet: REAPER then forgets their shortcuts.
--   2. Run this action. It shows what it found and changes nothing until you click Yes.
--   3. Close REAPER and start it again.
--   4. Run it once more. It checks everything and helps you to remove the old packages.
--   You can uninstall it when you are done.

local r = reaper
local TITLE = "TK Update Shortcuts"

-- old script, its action number (the same in every REAPER), new script. No new script: it stopped.
local MOVED = {
  { "Envelopes/TK_CopyAllEnvelopes", "09acebd21fc982e8cc8104681ef99eef9096a620", "TK Actions/TK_Envelopes_Copy_All" },
  { "Envelopes/TK_PasteAllEnvelopes", "87d429866b5fa7263462a2df896cd072fbeb7e20", "TK Actions/TK_Envelopes_Paste_All" },
  { "Track/TK_Add_Send_To_Selected_Tracks", "209103908d56317ff938f8984f3c43704d29842a", "TK Actions/TK_Send_Add_To_Tracks" },
  { "Track/TK_Set selected MIDI item shape and view", "4a81f6bc83c640358f07124680da7c78912c0eeb", "TK Actions/TK_MIDI_Item_Shape" },
  { "FX/TK_Add_ReVue_to_Tracks", "9fbc95b58808978afe948f7700939844a33a31c0", "TK Actions/TK_ReVue_Add_To_Tracks" },
  { "FX/TK_Add_ReVue_to_Tracks_Chunk", "24375b5c33b4ee5516ab1c95dc3918e9bb5f5b76", "TK Actions/TK_ReVue_Add_To_Tracks" },
  { "FX/TK_Create_Tracks_with_ReVue", "79439cf7eb2c7239f24c229ee71cd303309f50df", "TK Actions/TK_ReVue_New_Tracks" },
  { "FX/TK_Create_Tracks_with_ReVue_Chunk", "32076a7ab9cf190412c633e5aef460f2821448b3", "TK Actions/TK_ReVue_New_Tracks" },
  { "Media/TK_MediaExplorer_WebBridge", "f75d0962d8ff39d96ad6f41aa4a6cc1fde8dfea6", "Media/TK_Media_Explorer_Web_Remote" },
  { "Media/TK_MediaExplorer_WebBridge_CrossPlatform", "83b0c6b4d892ef8636c6ed5d8c9af1212265ec6c", "Media/TK_Media_Explorer_Web_Remote" },
  { "Requests/TK_Play_And_Stop_MediaExplorer", "3028f8bd967f8de26c0ccf17c812d6ecf489130b", "Media/TK_Media_Explorer_Play_Stop" },
  { "FX/TK_Replace_Focused_Slot_On_Selected_Tracks_Picker", "7ce4476e8f01564e71b56b800afd5d721915156b", "FX/TK_Slot_Machine_Replace_Focused" },
  { "FX/TK_Replace_Slot_On_Tracks_Picker", "88a09863d5c2c7a27d949f641c27dff41030383e", "FX/TK_Slot_Machine_Replace_Slot" },
  { "FX/TK_FX_Slots_Manager", "9a08a10d99a9fba99f8fba648e19ca403f82e1f9", "FX/TK_Slot_Machine" },
  { "FX/TK_Instrument_Tabs", "ef7264b869c71a590c8e45c29ea7b7139dff274e", "FX/TK_FX_Tabs" },
  { "FX/TK_FX_BROWSER_TOGGLE_VISIBILITY", "91b4ebc04851e852213217e8b9a4691304730009", "FX/TK_FX_BROWSER_Window" },
  { "FX/TK_FX_BROWSER_SHOW_WINDOW", "44d719c51b13451be5b1f11e22e83bb29d7ca136", "FX/TK_FX_BROWSER_Window" },
  { "FX/TK_FX_BROWSER_Mini_TOGGLE_VISIBILITY", "4f95a38ae4ed25e12f5e0672dd272ae18c88e6ca", "FX/TK_FX_BROWSER_Mini_Window" },
  { "FX/TK_FX_BROWSER_TOGGLE_BOTH", "e490f4ac5ef40f2d0c234f30333130940bde5c30", "FX/TK_FX_BROWSER_Both_Windows" },
  { "FX/TK_FX_BROWSER_TOGGLE_SCREENSHOT_WINDOW", "07b6fad49c9f59d6d92218dcc34f07eb28ec671d", "FX/TK_FX_BROWSER_Screenshots_Window" },
  { "FX/TK_Native_FX_Browser_Redirect", "ad042d8d246892e406e4b1916b019d2fcdfdb4fd", "FX/TK_FX_BROWSER_Redirect" },
  { "FX/TK_Native_FX_Browser_Redirect_Settings", "ed8bed7e4507221770da07939499cfccb6df47c5", "FX/TK_FX_BROWSER_Redirect_Settings" },
  { "Track/TK_Trackname_in_Arrange", "c1089d66cdd8510ac8e392e1059095b1fa600485", "Track/TK_ReaDecorator" },
  { "Track/TK_Trackname_Settings_Toggle", "f19014c24a5286ddb2c427c4a07a79525e6ea41e", "Track/TK_ReaDecorator_Settings" },
  { "Track/TK_Trackname_Overlay_Toggle", "b1d1ec46e54548f366eb49eb9d71d4134cf5ce2e", "Track/TK_ReaDecorator_Overlay" },
  { "Track/TK_Trackname_Labels_Toggle", "6f393831019db4823c4108ae32658088a9d7f8ba", "Track/TK_ReaDecorator_Labels" },
  { "Track/TK_Trackname_DarkParentToggle", "7f6b9005b508c972da03bdfef8b19ba749d52320", "Track/TK_ReaDecorator_Dark_Parent" },
  { "Track/TK_Trackname_Toggle_Parent", "6894415a31c9d682f88edc2c75007fb98f83b55d", "Track/TK_ReaDecorator_Parent_Names" },
  { "Track/TK_Trackname_Toggle_Child", "c8f186a8202b22be9c211fe524b8b331d5ef6250", "Track/TK_ReaDecorator_Child_Names" },
  { "Track/TK_Trackname_Toggle_Normal", "b38cb91c0f80e932f1d608092712aa774f7eb4c7", "Track/TK_ReaDecorator_Normal_Names" },
  { "Tools/TK_Item gridlines", "f0e81cc9d659ee1e0253cc63205e7c67bcee67ee", "Track/TK_ReaDecorator_Grid" },
  { "Tools/TK_time selection loop color", "68866f20aae62122ec8511afc8d4647db575c366", "Track/TK_ReaDecorator_Time_Selection" },
  { "Tools/TK_time selection loop color_setup", "a85935d9acd5b622b33f68bc3c92c98c0098328d", "Track/TK_ReaDecorator_Settings" },
  { "Tools/TK_Hide Item Buttons", "78e0b29154063c53e917d1dab7954c0e0ab68736", "Track/TK_ReaDecorator_Item_Buttons" },
  { "Track/TK_Arrange_Background_Presets", "d9ea09526ea55e542f7105c6e1abed466865cb9e", "Track/TK_ReaDecorator_Settings" },
  { "FX/TK_Patchbay_Standalone", "df1269a192b5d5e041d0260f7ad13af5041f8fcf", "FX/TK_Patchbay" },
  { "FX/TK Patchbay Actions/TK_Patchbay_Action_Auto_Layout", "945cf5c78f3a1d3cd932593157dcac9fd58d6f7d", "FX/TK_Patchbay_Auto_Layout" },
  { "FX/TK Patchbay Actions/TK_Patchbay_Action_Center_View", "470c70d035f034a373632bf5d8a31315ca9576f7", "FX/TK_Patchbay_Center_View" },
  { "FX/TK Patchbay Actions/TK_Patchbay_Action_Fit_View", "0f7179ed4109316e7a6c46e7c7ccb1dd14364b16", "FX/TK_Patchbay_Fit_View" },
  { "FX/TK Patchbay Actions/TK_Patchbay_Action_Focus_Selected_Subtree", "a381fb40849563b1a0d8c9521698184812336c99", "FX/TK_Patchbay_Focus_Selected_Subtree" },
  { "FX/TK Patchbay Actions/TK_Patchbay_Action_Focus_Selected_Tree", "d80a3cf3c89a449ada2a6826d89ff0bba43d19aa", "FX/TK_Patchbay_Focus_Selected_Tree" },
  { "FX/TK Patchbay Actions/TK_Patchbay_Action_Show_All_Tracks", "83b3245186ac02e7ce5be03ac514a82ecec3b4fa", "FX/TK_Patchbay_Show_All_Tracks" },
  { "FX/TK Patchbay Actions/TK_Patchbay_Action_Toggle_Cable_Shop", "59f9f629f35d6a68d5bc7ba91df82ef8cf637574", "FX/TK_Patchbay_Toggle_Cable_Shop" },
  { "FX/TK Patchbay Actions/TK_Patchbay_Action_Toggle_Route_Audit", "1a8b730b185ff0b6e38ce165f93023fb4bfec4b0", "FX/TK_Patchbay_Toggle_Route_Audit" },
  { "FX/TK_Paranormal_Bridge", "136dda6adfd26f9df2ad4411936b80cc17f247a1", "FX/TK_FX_BROWSER_Paranormal_Bridge" },
  { "FX/TK_Reset_FX_Tabs_Settings", "682a62c4f24f469ca2a03451cd83c6496d0743e0" },
  { "Tools/TK_Preset_Browser", "33ed3077c4934af87ad7084d8446d6a01fc5765f" },
  { "Tools/VigiLiens", "5fb1a59293cabb3d5892dd080aa321862d554d54" },
  { "Tools/TK_RAW_audio editor", "9629ecb9ec0793078b100189d20346153ea98408" },
  { "Track/TK_Paint_Layer", "848d56323175e1c2ff565b0ab0bdf863e86664d1" },
  { "Track/TK_Trackname_Toggle_Parent_Child", "5626a88301031584807bbc1baa8d70c1930d80d1" },
  { "Track/TK_Trackname_Toggle_Child_Normal", "7a97333bdea8f95307750e348b862b64b4f80126" },
  { "Track/TK_Trackname_Toggle_Parent_Normal", "5fa2f8b215785f27e2285ae6ac75597e74892936" },
}
-- These old ones are still a package, with only a message in them
local STAYS = {
  ["Track/TK_Trackname_in_Arrange"] = true, ["Tools/TK_Item gridlines"] = true, ["Tools/TK_time selection loop color"] = true,
  ["Tools/TK_time selection loop color_setup"] = true, ["Tools/TK_Hide Item Buttons"] = true, ["Track/TK_Arrange_Background_Presets"] = true,
}
local PACKAGES = { -- start of the new script, its package
  { "TK Actions/", "TK Actions" }, { "Media/", "TK Media Explorer" }, { "FX/TK_Slot_Machine", "TK Slot Machine" },
  { "FX/TK_FX_Tabs", "TK FX Tabs" }, { "FX/TK_FX_BROWSER", "TK FX BROWSER" }, { "FX/TK_Patchbay", "TK FX BROWSER" }, { "Track/", "TK ReaDecorator" },
}

local ROOT = r.GetResourcePath() .. "/"
local TK = ROOT .. "Scripts/TK Scripts/"

local function read(path)
  local file = io.open(path, "rb")
  if not file then return nil end
  local text = file:read("a")
  file:close()
  return text
end

local function write(path, text)
  local file = io.open(path, "wb")
  if not file then return false end
  file:write(text)
  file:close()
  return read(path) == text
end

local function name_of(path) return path:match("[^/]+$") end

local function package_of(path)
  for _, p in ipairs(PACKAGES) do
    if path:sub(1, #p[1]) == p[1] then return p[2] end
  end
  return path
end

local BY_ID = {}
for _, m in ipairs(MOVED) do
  local script = { path = m[1], name = name_of(m[1]), id = m[2], new = m[3] }
  script.there = script.new ~= nil and r.file_exists(TK .. script.new .. ".lua")
  BY_ID[script.id] = script
end

-- The number of the new action. The list of actions of the MIDI editor and so on is another section.
local new_ids = {}
local function new_id(script, section)
  local key = script.new .. section
  if new_ids[key] == nil then
    local command = r.AddRemoveReaScript(true, section, TK .. script.new .. ".lua", true)
    new_ids[key] = command ~= 0 and r.ReverseNamedCommandLookup(command) or false
  end
  return new_ids[key]
end

-- Every old action number in a line. With change it returns the new line.
local function scan(line, found, change)
  return (line:gsub("RS([%x_]+)", function(number)
    local prefix, id = number:match("^(%x+)_(%x+)$")
    local script = BY_ID[id or number]
    if not script then return nil end
    found(script)
    if not (change and script.there) then return nil end
    return new_id(script, prefix and tonumber(prefix, 16) or 0) or nil
  end))
end

-- The files with action numbers: where = the words for the list, or false for a line to leave alone
local function key_place(line)
  if line:find("^SCR ") then return false end
  local custom = line:match('^ACT %S+ %S+ "[^"]*" "([^"]*)"')
  if custom then return "Custom action " .. custom:gsub("^Custom: ", "") end
  local list, key = line:match("#%s*(.-)%s+:%s+(.-)%s+:")
  return "Shortcut " .. (key and key .. (list ~= "Main" and " (" .. list .. ")" or "") or "of your own")
end

local function all_files()
  local list = {
    { ROOT .. "reaper-kb.ini", key_place },
    { ROOT .. "reaper-menu.ini", function(_, section) return section or "Menu" end },
    { ROOT .. "reaper-mouse.ini", function() return "Mouse modifier" end },
    { ROOT .. "S&M_Cyclactions.ini", function() return "SWS cycle action" end },
    { TK .. "FX/scripts_launcher.json", function() return "TK FX BROWSER launcher" end },
    { TK .. "TK Workbench/actions_clipboard.json", function() return "TK Workbench action clipboard" end },
    { TK .. "TK Workbench/script_launcher.json", function() return "TK Workbench launcher" end },
  }
  for _, dir in ipairs{ "Transport/tk_transport_buttons/", "Transport/tk_transport_buttons/presets/" } do
    local i = 0
    while true do
      local file = r.EnumerateFiles(TK .. dir, i)
      if not file then break end
      if file:find("%.json$") then list[#list + 1] = { TK .. dir .. file, function() return dir:find("presets") and "TK Transport preset" or "TK Transport button" end } end
      i = i + 1
    end
  end
  return list
end

-- { file = , text = , changed = } per file, and what was found
local function go_through(change)
  local results, found, order = {}, {}, {}
  local function note(place, script)
    local key = place .. "\n" .. script.path
    if not found[key] then
      found[key] = { place = place, script = script }
      order[#order + 1] = found[key]
    end
  end
  for _, f in ipairs(all_files()) do
    local text = read(f[1])
    if text and text:find("RS%x%x%x%x") then
      local section
      local changed = text:gsub("[^\r\n]+", function(line)
        section = line:match("^%[(.-)%]%s*$") or section
        if not line:find("RS%x%x%x%x") then return nil end
        local place = f[2](line, section)
        if not place then return nil end
        local scripts = {}
        local new = scan(line, function(script)
          note(place, script)
          scripts[#scripts + 1] = script
        end, change)
        if new == line then return nil end
        for _, script in ipairs(scripts) do -- the name behind it, when it is there
          local from = script.name .. ".lua"
          local a, b = new:find("Script: " .. from, 1, true)
          if a then new = new:sub(1, a - 1) .. "Script: " .. name_of(script.new) .. ".lua" .. new:sub(b + 1) end
        end
        return new
      end)
      if changed ~= text then results[#results + 1] = { path = f[1], old = text, new = changed } end
    end
  end
  -- settings of scripts
  local states, section = {}, nil
  for line in (read(ROOT .. "reaper-extstate.ini") or ""):gmatch("[^\r\n]+") do
    section = line:match("^%[(.-)%]%s*$") or section
    local key = line:match("^(.-)=")
    if section and key and line:find("RS%x%x%x%x") then
      local value = r.GetExtState(section, key)
      local new = scan(value, function(script) note("Settings of " .. section, script) end, change)
      if new ~= value then states[#states + 1] = { section, key, new } end
    end
  end
  -- SWS keeps this one itself
  local startup = (read(ROOT .. "S&M.ini") or ""):match("GlobalStartupAction=([^\r\n]*)")
  local by_hand
  if startup then scan(startup, function(script) by_hand = script end) end
  return results, order, states, by_hand
end

local function list_text(list, most, line)
  local out = {}
  for i, item in ipairs(list) do
    if i > most then
      out[#out + 1] = string.format("... and %d more", #list - most)
      break
    end
    out[#out + 1] = line(item)
  end
  return table.concat(out, "\n")
end

local function sort_out(order)
  local move, wait, stopped = {}, {}, {}
  for _, item in ipairs(order) do
    local list = not item.script.new and stopped or item.script.there and move or wait
    list[#list + 1] = item
  end
  return move, wait, stopped
end

local function rest_text(wait, stopped, by_hand)
  local text = ""
  if #wait > 0 then
    text = text .. "\n\nInstall these packages with ReaPack first, and then run this action again:\n" .. list_text(wait, 10, function(item)
      return package_of(item.script.new) .. ", for " .. item.place .. ": " .. item.script.name
    end)
  end
  if #stopped > 0 then
    text = text .. "\n\nThese scripts have no new action:\n" .. list_text(stopped, 5, function(item) return item.place .. ": " .. item.script.name end)
  end
  if by_hand then
    text = text .. "\n\nChange this one yourself, in the settings of SWS: Startup action, " .. by_hand.name .. (by_hand.new and " -> " .. name_of(by_hand.new) or "")
  end
  return text
end

local function backup()
  local dir = ROOT .. "Data/TK Update Shortcuts/" .. os.date("%Y-%m-%d %H%M%S") .. "/"
  r.RecursiveCreateDirectory(dir, 0)
  return dir, function(path, text)
    return write(dir .. path:sub(#ROOT + 1):gsub("[/\\]", " - "), text)
  end
end

local function move_all()
  go_through(true) -- adds the new actions where they are missing, REAPER then writes its list
  local results, _, states = go_through(true)
  local dir, keep = backup()
  local saved = true
  for _, f in ipairs(results) do saved = keep(f.path, f.old) and saved end
  if #states > 0 then saved = keep(ROOT .. "reaper-extstate.ini", read(ROOT .. "reaper-extstate.ini")) and saved end
  if not saved then return nil, "The backup could not be written. Nothing was changed." end
  for i, f in ipairs(results) do
    if not write(f.path, f.new) then
      for j = 1, i do write(results[j].path, results[j].old) end
      return nil, "This file could not be written, so nothing was changed:\n" .. f.path
    end
  end
  for _, s in ipairs(states) do r.SetExtState(s[1], s[2], s[3], true) end
  return dir
end

-- Old actions of which the file is gone, when nothing uses them
local function remove_dead(used)
  local dead = {}
  for line in (read(ROOT .. "reaper-kb.ini") or ""):gmatch("[^\r\n]+") do
    local section, number = line:match("^SCR %d+ (%d+) RS(%S+)")
    local script = number and BY_ID[number:match("(%x+)$")]
    if script and not used[script] and not r.file_exists(TK .. script.path .. ".lua") then
      dead[#dead + 1] = { tonumber(section), TK .. script.path .. ".lua" }
    end
  end
  for i, d in ipairs(dead) do r.AddRemoveReaScript(false, d[1], d[2], i == #dead) end
  return #dead
end

local function old_packages()
  if not (r.ReaPack_GetOwner and r.ReaPack_BrowsePackages) then return 0 end
  local count = 0
  for _, m in ipairs(MOVED) do
    local path = TK .. m[1] .. ".lua"
    if not STAYS[m[1]] and r.file_exists(path) then
      local entry = r.ReaPack_GetOwner(path)
      if entry then
        r.ReaPack_FreeEntry(entry)
        count = count + 1
      end
    end
  end
  return count
end

local function main()
  if r.GetExtState("TK_UPDATE_SHORTCUTS", "restart") == "1" then
    r.MB("Close REAPER and start it again first. Your shortcuts and buttons use the new actions after that.", TITLE, 0)
    return
  end
  local _, order, _, by_hand = go_through(false)
  local move, wait, stopped = sort_out(order)

  if #move > 0 then
    local text = "These get the new action:\n" .. list_text(move, 20, function(item)
      return item.place .. ": " .. item.script.name .. " -> " .. name_of(item.script.new)
    end) .. rest_text(wait, stopped, by_hand)
    if r.MB(text .. "\n\nChange them now? A backup is made first.", TITLE, 4) ~= 6 then return end
    local dir, problem = move_all()
    if not dir then
      r.MB(problem, TITLE, 0)
      return
    end
    r.SetExtState("TK_UPDATE_SHORTCUTS", "restart", "1", false)
    r.MB("Done. Now close REAPER and start it again. Until then, do not change shortcuts and do not install or uninstall anything.\n\nAfter that, run this action once more to check it and to remove the old packages.\n\nThe backup is in:\n" .. dir, TITLE, 0)
    return
  end

  if #wait > 0 then
    r.MB("Some of your shortcuts or buttons still use an old action." .. rest_text(wait, stopped, by_hand), TITLE, 0)
    return
  end

  local used = {}
  for _, item in ipairs(order) do used[item.script] = true end
  local dead, old = remove_dead(used), old_packages()
  local text = "Nothing uses an old action that has a new one."
  if dead > 0 then text = text .. string.format("\n\n%d old action(s) without a file are removed from the action list.", dead) end
  text = text .. rest_text(wait, stopped, by_hand)
  if old == 0 then
    r.MB(text .. "\n\nYou are done, and can uninstall this package.", TITLE, 0)
    return
  end
  text = text .. string.format("\n\n%d old script(s) can go. Open ReaPack now?\n\nIn that window, choose Obsolete instead of All, select the old packages, right-click, uninstall, and click Apply.", old)
  if r.MB(text, TITLE, 4) == 6 then r.ReaPack_BrowsePackages("TouristKiller") end
end

main()
