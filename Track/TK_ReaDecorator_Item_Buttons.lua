-- @description TK_ReaDecorator_Item_Buttons
-- @author TouristKiller
-- @version 3.0.0
-- @about Hide or show the buttons on media items. Works without ReaDecorator running

local dir = debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or ""
local Shared = dofile(dir .. "readecorator_shared.lua")
local ItemButtons = dofile(dir .. "readecorator_item_buttons.lua")
local r = reaper

if not ItemButtons.available() then
    r.ShowMessageBox("The SWS extension must be installed to use this action.", "ReaDecorator", 0)
    return
end

Shared.register("item_buttons")
local shown = ItemButtons.toggle(Shared.section)
Shared.show_state("item_buttons", shown)
r.TrackCtl_SetToolTip(shown and "Item buttons: visible" or "Item buttons: hidden", 800, 0, true)
r.SetCursorContext(1, nil)
