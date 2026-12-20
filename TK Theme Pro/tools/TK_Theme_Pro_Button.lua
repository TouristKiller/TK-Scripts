-- @noindex
-- TK Theme Pro: one of your own buttons in the tool bar: its text, its action and its picture (one of
-- REAPER's toolbar icons). The bar opens it, with the button's number in ExtState own_edit; every
-- change is in the bar at once. There is no use in running it by hand.
local r = reaper
local TITLE = "TK Theme Pro button"
if not r.ImGui_CreateContext then return end
if r.set_action_options then r.set_action_options(1) end
local HERE = debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or ""
local LOOK = dofile(HERE .. "look.lua")
local O = dofile(HERE .. "own.lua")

-- the colours of the settings window
local PLAIN = { bg = 0x202224FF, card = 0x292C2FFF, line = 0x0E0F10FF, key = 0x3B3E41FF, key_hot = 0x4A4D51FF,
  ink = 0xFFFFFFFF, text = 0xCBCFD3FF, dim = 0xA5A9B0FF }
local C = { blue = 0x005EB5FF, white = 0xFFFFFFFF, face = 0x292C2FFF, face_hot = 0x45494EFF }    -- face: dark in every look, for the icons
local map = LOOK.mapper(LOOK.get(), "background")
for k, c in pairs(PLAIN) do C[k] = LOOK.hex(map, c >> 8) << 8 | c & 255 end
local W, PAD, CELL, COLS, SHOWN = 440, 14, 40, 10, 7

local ctx = r.ImGui_CreateContext(TITLE)
local _, _, version = r.ImGui_GetVersion()
local major, minor = (version or ""):match("(%d+)%.(%d+)")
local sized = (tonumber(major) or 0) > 0 or (tonumber(minor) or 0) >= 10    -- PushFont takes a size since ReaImGui 0.10
local FONT = sized and r.ImGui_CreateFont("Arial", 0) or r.ImGui_CreateFont("Arial", 13)
r.ImGui_Attach(ctx, FONT)

-- ---------------------------------------------------------------- the icons

local ICONS                                   -- every file in Data/toolbar_icons, and one folder deep
local function is_icon(path)                  -- one picture, or three side by side (read from the PNG's header)
  local f = io.open(path, "rb")
  local head = f and f:read(24) or ""
  if f then f:close() end
  if #head < 24 or head:sub(2, 4) ~= "PNG" then return false end
  local w, h = (">I4I4"):unpack(head, 17)
  return h >= 16 and h <= 64 and w >= h * 0.8 and w <= h * 9.5
end
local function find_icons()
  ICONS = {}
  local function folder(sub)
    local i = 0
    while true do
      local n = r.EnumerateFiles(O.DIR .. sub, i)
      if not n then break end
      if n:lower():match("%.png$") and is_icon(O.DIR .. sub .. n) then
        ICONS[#ICONS + 1] = { file = sub .. n, name = (sub .. n):gsub("%.%a+$", ""):gsub("^toolbar_", ""):gsub("_", " ") }
      end
      i = i + 1
    end
  end
  folder("")
  local i = 0
  while true do
    local d = r.EnumerateSubdirectories(O.DIR, i)
    if not d then break end
    if d ~= "150" and d ~= "200" then folder(d .. "/") end
    i = i + 1
  end
  table.sort(ICONS, function(a, b) return a.name:lower() < b.name:lower() end)
end
local filter, hits, hits_of = "", nil, nil
local function wanted()                       -- every word of the search has to be in the name
  if hits_of ~= filter then
    hits_of, hits = filter, {}
    for _, i in ipairs(ICONS) do
      local ok, name = true, i.name:lower()
      for word in filter:lower():gmatch("%S+") do ok = ok and name:find(word, 1, true) ~= nil end
      if ok then hits[#hits + 1] = i end
    end
  end
  return hits
end
local images, left = {}, 0                    -- left: how many more may be read in this frame
local function image(file)
  local i = images[file]
  if i == nil then
    if left <= 0 then return nil end
    left = left - 1
    local path = O.file(file, 1)
    local ok, made = pcall(r.ImGui_CreateImage, path or "")
    i = false
    if ok and made then
      r.ImGui_Attach(ctx, made)
      local w, h = r.ImGui_Image_GetSize(made)
      i = { img = made, parts = O.parts(w, h), w = w, h = h }
    end
    images[file] = i
  end
  return i or nil
end
local function draw_icon(dl, file, x, y, size, hot)      -- in the middle of a square
  local i = image(file)
  if not i then return end
  local w, h = i.w / i.parts, i.h
  local k = math.min(30 / h, (size - 4) / w)
  w, h = w * k, h * k
  local a = hot and i.parts == 3 and 1 or 0
  local ix, iy = math.floor(x + (size - w) / 2 + 0.5), math.floor(y + (size - h) / 2 + 0.5)
  r.ImGui_DrawList_AddImage(dl, i.img, ix, iy, ix + w, iy + h, a / i.parts, 0, (a + 1) / i.parts, 1)
end

-- ---------------------------------------------------------------- the window

local function tip(text) if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, text) end end
local function label(text, y)
  local x = r.ImGui_GetCursorScreenPos(ctx)
  r.ImGui_DrawList_AddText(r.ImGui_GetWindowDrawList(ctx), x, y, C.dim, text)
end
local function button(text, w)
  local x, y = r.ImGui_GetCursorScreenPos(ctx)
  local hit = r.ImGui_InvisibleButton(ctx, text, w, 26)
  local dl = r.ImGui_GetWindowDrawList(ctx)
  r.ImGui_DrawList_AddRectFilled(dl, x, y, x + w, y + 26, r.ImGui_IsItemHovered(ctx) and C.key_hot or C.key, 4)
  r.ImGui_DrawList_AddText(dl, x + (w - r.ImGui_CalcTextSize(ctx, text)) / 2, y + 6, C.text, text)
  return hit
end
local function fit(text, w)
  if r.ImGui_CalcTextSize(ctx, text) <= w then return text end
  while text ~= "" and r.ImGui_CalcTextSize(ctx, text .. "...") > w do text = text:sub(1, (utf8.offset(text, -1) or #text) - 1) end
  return text .. "..."
end

local at = tonumber(r.GetExtState(O.EXT, "own_edit")) or 0
r.DeleteExtState(O.EXT, "own_edit", false)
local INNER, LEFT = W - 2 * PAD, 58
local function body()
  local b = O.list[at]
  local x0, y = r.ImGui_GetCursorScreenPos(ctx)
  local function row(h) r.ImGui_SetCursorScreenPos(ctx, x0, y + h) y = y + h end
  -- the text
  label("Text", y + 6)
  r.ImGui_SetCursorScreenPos(ctx, x0 + LEFT, y)
  r.ImGui_SetNextItemWidth(ctx, INNER - LEFT)
  local ok, text = r.ImGui_InputText(ctx, "##text", b.text)
  if ok then b.text = text O.save() end
  tip("What the button says, and the first line of its help when it has a picture")
  row(34)
  -- the action
  label("Action", y + 6)
  r.ImGui_DrawList_AddText(r.ImGui_GetWindowDrawList(ctx), x0 + LEFT, y + 6, C.text,
    fit(O.title(b) or "This action is not there any more", INNER - LEFT - 96))
  r.ImGui_SetCursorScreenPos(ctx, x0 + INNER - 86, y)
  if button("Change...", 86) then O.ask(O.id(b)) end
  tip("Pick another action or script in REAPER's action list")
  row(34)
  -- the picture
  label("Picture", y + 6)
  r.ImGui_SetCursorScreenPos(ctx, x0 + LEFT, y)
  r.ImGui_SetNextItemWidth(ctx, INNER - LEFT - 96)
  if r.ImGui_InputTextWithHint then _, filter = r.ImGui_InputTextWithHint(ctx, "##find", "Search, such as: marker, render, zoom", filter)
  else _, filter = r.ImGui_InputText(ctx, "##find", filter) end
  r.ImGui_SetCursorScreenPos(ctx, x0 + INNER - 86, y)
  if button("Text only", 86) then b.icon = "" O.save() end
  tip("No picture: the button shows its text")
  row(34)
  local list = wanted()
  if r.ImGui_BeginChild(ctx, "icons", INNER, SHOWN * CELL) then
    local dl = r.ImGui_GetWindowDrawList(ctx)
    local cx, cy = r.ImGui_GetCursorScreenPos(ctx)
    local first = math.floor(r.ImGui_GetScrollY(ctx) / CELL)
    for n = first * COLS + 1, math.min(#list, (first + SHOWN + 1) * COLS) do
      local i = list[n]
      local x, iy = cx + (n - 1) % COLS * CELL, cy + (n - 1) // COLS * CELL
      r.ImGui_SetCursorScreenPos(ctx, x, iy)
      if r.ImGui_InvisibleButton(ctx, i.file, CELL - 2, CELL - 2) then b.icon = i.file O.save() end
      local hot = r.ImGui_IsItemHovered(ctx)
      tip(i.name)
      r.ImGui_DrawList_AddRectFilled(dl, x, iy, x + CELL - 2, iy + CELL - 2, b.icon == i.file and C.blue or hot and C.face_hot or C.face, 4)
      draw_icon(dl, i.file, x, iy, CELL - 2, hot)
    end
    r.ImGui_SetCursorScreenPos(ctx, cx, cy)
    r.ImGui_Dummy(ctx, COLS * CELL - 2, math.max(1, math.ceil(#list / COLS) * CELL - 2))
    if #list == 0 then
      r.ImGui_DrawList_AddText(dl, cx + 4, cy + 8, C.dim, #ICONS == 0 and "There are no pictures in Data/toolbar_icons" or "Nothing found")
    end
    r.ImGui_EndChild(ctx)
  end
  row(SHOWN * CELL + 10)
  if button("Remove", 86) then O.remove(at) at = 0 return end
  r.ImGui_SetCursorScreenPos(ctx, x0 + 92, y)
  if button("<", 34) then at = O.move(at, -1) end
  tip("One place to the left")
  r.ImGui_SetCursorScreenPos(ctx, x0 + 130, y)
  if button(">", 34) then at = O.move(at, 1) end
  tip("One place to the right")
  r.ImGui_SetCursorScreenPos(ctx, x0 + INNER - 86, y)
  if button("Done", 86) then at = 0 end
end

local COLOURS = { WindowBg = "bg", ChildBg = "bg", TitleBg = "line", TitleBgActive = "line", Border = "line", Text = "ink", PopupBg = "card", FrameBg = "card" }
find_icons()
local function loop()
  r.SetExtState(O.EXT, "own_open", tostring(r.time_precise()), false)
  local other = r.GetExtState(O.EXT, "own_edit")          -- the bar: show another one
  if other ~= "" then r.DeleteExtState(O.EXT, "own_edit", false) end
  if other ~= "" or O.changed() then
    local b = O.list[at]
    O.load()
    at = tonumber(other) or at
    if other == "" and b then                 -- moved in the bar: stay with the same button
      for i, n in ipairs(O.list) do if n.act == b.act and n.text == b.text and n.icon == b.icon then at = i break end end
    end
  end
  if not O.list[at] then return end
  local id = O.answer()
  if id then
    local b = O.list[at]
    local own = b.text == O.short(O.title(b)) or b.text == ""    -- a text of your own stays
    b.act = O.name_of(id)
    if own then b.text = O.short(O.title(b)) end
    O.save()
  end
  left = 40
  local n = 0
  for k, v in pairs(COLOURS) do r.ImGui_PushStyleColor(ctx, r["ImGui_Col_" .. k](), C[v]) n = n + 1 end
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowPadding(), PAD, 12)
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FramePadding(), 8, 6)
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FrameRounding(), 4)
  r.ImGui_SetNextWindowSize(ctx, W, 0)
  if sized then r.ImGui_PushFont(ctx, FONT, 13) else r.ImGui_PushFont(ctx, FONT) end
  local visible, open = r.ImGui_Begin(ctx, TITLE, true, r.ImGui_WindowFlags_NoResize() | r.ImGui_WindowFlags_NoCollapse() | r.ImGui_WindowFlags_NoScrollbar())
  if visible then
    body()
    r.ImGui_End(ctx)
  end
  r.ImGui_PopFont(ctx)
  r.ImGui_PopStyleVar(ctx, 3)
  r.ImGui_PopStyleColor(ctx, n)
  if open and at > 0 then r.defer(loop) end
end
r.atexit(function() O.stop() r.DeleteExtState(O.EXT, "own_open", false) end)
loop()
