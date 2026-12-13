-- Milestone 2/3: Kit Builder -- pool/slot table editor, presets, sample lock
-- and the Quick Preview 128-slot layout helper. Everything here fills the
-- SAME KitDef/Pool/Slot structures the Folder Explosion uses, and export goes
-- through the SAME Engine.generate_kit()/new_batch() (see ui/export_dialog.lua).

local r = reaper
local Engine  = require("core.engine")
local Scanner = require("core.scanner")
local Dialogs = require("core.dialogs")
local Presets = require("data.presets")
local Theme   = require("core.theme")
local Categories = require("core.categories")
local Relink  = require("core.relink")
local Store   = require("core.browser_store")
local Undo    = require("core.undo")
local Bias    = require("core.bias")
local Tags    = require("core.tags")
local Naming  = require("core.naming")
local Character = require("ui.character")
local PatternPresets = require("ui.pattern_presets")
local ExportDialog = require("ui.export_dialog")
local Form    = require("ui.form")
local S       = require("ui.studio")

local M = {}

local draw_quick_layout_popup
local draw_pattern_slots_popup

local function fit_w(ctx, want, reserve)
  local avail = select(1, r.ImGui_GetContentRegionAvail(ctx))
  return math.max(120, math.min(want, avail - (reserve or 0)))
end

local function new_naming()
  return { prefix_style = "001", include_type = true, note_style = "name", separator = "_" }
end

local function new_export()
  return { destination = "", kit_count = 1, write_midilog = false, write_sourcelog = false, write_usedlog = false, write_stitched = false, stitched_only = false, max_sample_seconds = 0, length_bias = Bias.new_config(), tag_bias = Tags.new_bias_config() }
end

function M.new_kitdef()
  return { name_prefix = nil, name_mode = "variable", slots = {}, naming = new_naming(), export = new_export() }
end

function M.init(app)
  app.kitdef = nil
  app.pools = {}
  app.builder = {
    next_pool_n = 1,
    pool_order = {},
    pool_pending_delete = nil,
    pool_header_action = nil,
    pools_collapsed = false,
    pool_open = nil,
    part = 1,
    undo = Undo.new(),
    preset_name = "",
    preset_status = nil,
    loaded_preset = nil,
    match_cache = {},
    presets_list = Presets.list(),
    quick_white_a = nil,
    quick_white_b = nil,
    quick_black = nil,
  }
end

local function pool_order_from(pools)
  local order = {}
  for id in pairs(pools) do order[#order + 1] = id end
  -- Numerically where the ids allow it: a plain sort puts pool_10 between
  -- pool_1 and pool_2.
  table.sort(order, function(a, b)
    local na = tonumber(a:match("^pool_(%d+)$"))
    local nb = tonumber(b:match("^pool_(%d+)$"))
    if na and nb then return na < nb end
    return a < b
  end)
  return order
end

local function load_preset(app, name)
  local kitdef, pools = Presets.load(name)
  if kitdef then
    -- Loading replaces pools and slots at once, which is the same kind of
    -- "oops" as deleting one -- especially over work that was never saved.
    Undo.push(app.builder.undo, app, "load preset")
    -- Presets written before character bias existed have no config at all, and
    -- one written by a future version may have a partial one; normalise both.
    kitdef.export = kitdef.export or {}
    kitdef.name_mode = kitdef.name_mode == "three" and "three" or "variable"
    kitdef.export.tag_bias = Character.sanitize(kitdef.export.tag_bias)
    for _, slot in ipairs(kitdef.slots or {}) do
      if slot.tag_bias ~= nil then
        slot.tag_bias = Character.sanitize(slot.tag_bias)
      end
    end
    app.kitdef = kitdef
    app.pools = pools
    app.builder.pool_order = pool_order_from(pools)
    app.builder.preset_name = name
    app.builder.loaded_preset = name
  end
end

local function add_pool(app)
  -- Skip ids that are already taken rather than trusting the counter. A loaded
  -- preset brings its own pool_1, pool_2... while next_pool_n stays wherever it
  -- was, so "+ Pool" landed straight on top of a pool the preset had filled:
  -- the full one was replaced by an empty one, and pool_order then listed the
  -- same id twice. Checking here covers every caller, now and later.
  local id
  repeat
    id = "pool_" .. tostring(app.builder.next_pool_n)
    app.builder.next_pool_n = app.builder.next_pool_n + 1
  until not app.pools[id]

  app.pools[id] = {
    id = id,
    alias = "Pool " .. id:gsub("pool_", ""),
    folders = {},
    recursive = true,
    files = {},
    mode = "repeat",
    shape_mode = "all",
    folder_bias = Bias.new_folder_config(),
    _bag = {},
  }
  app.builder.pool_order[#app.builder.pool_order + 1] = id
  return id
end

local function add_slot(app, pool_id)
  local kitdef = app.kitdef
  local number = #kitdef.slots + 1
  kitdef.slots[#kitdef.slots + 1] = {
    number = number,
    pool_id = pool_id,
    midi_note = math.min(127, 35 + number),
    pad = number,
    lock_file = nil,
  }
end

local function pool_sample_count(pool)
  return pool.files and #pool.files or 0
end

local function folder_leaf(path)
  return tostring(path or ""):match("([^/\\]+)$") or tostring(path or "")
end

local function draw_folder_bias(app, pool)
  local ctx = app.ctx
  local n = #(pool.folders or {})

  pool.folder_bias = pool.folder_bias or Bias.new_folder_config()
  local cfg = pool.folder_bias

  local changed, value = Form.check(ctx, (n < 2 and "Favour a folder (needs two)" or "Favour a folder") .. "##folder_bias_enable", cfg.enabled == true, n < 2)
  if changed then cfg.enabled = value end
  Form.tip(ctx, "Favours folders around a chosen one instead of drawing\nfrom all folders equally. Uses the folder order above as the axis.")
  if n < 2 or not cfg.enabled then return end

  local root = math.max(1, math.min(n, math.floor(tonumber(cfg.root) or 1)))
  cfg.root = root
  Form.field(ctx, "Around")
  if r.ImGui_BeginCombo(ctx, "##folder_bias_root", string.format("%d. %s", root, folder_leaf(pool.folders[root]))) then
    for i, folder in ipairs(pool.folders) do
      if r.ImGui_Selectable(ctx, string.format("%d. %s##folder_bias_root_%d", i, folder_leaf(folder), i), i == root) then
        cfg.root = i
      end
    end
    r.ImGui_EndCombo(ctx)
  end

  Form.field(ctx, "How much")
  changed, value = r.ImGui_SliderDouble(ctx, "##folder_bias_amount", tonumber(cfg.amount) or 0, -1, 1, Bias.folder_label(cfg.amount))
  if changed then cfg.amount = value end
  Form.tip(ctx, "0 = every folder equally likely.\nTowards + = that folder and the ones below it in the list.\nTowards - = that folder and the ones above it.")
end

-- A folder that moved: where it went last time, or ask.
local function relink_buttons(app, pool, fi, folder)
  local ctx = app.ctx
  local prefix_map = app.browser and app.browser.relink_prefixes or nil
  local remapped = nil
  for _, e in ipairs(prefix_map or {}) do
    local ol = Relink.normalize(e.old):lower()
    if Relink.normalize(folder):lower():sub(1, #ol) == ol then
      local cand = Relink.normalize(e.new) .. Relink.normalize(folder):sub(#Relink.normalize(e.old) + 1)
      if Relink.dir_exists(cand) then remapped = cand break end
    end
  end
  local function relink(to)
    if app.browser then
      app.browser.relink_prefixes = app.browser.relink_prefixes or {}
      local pair = Relink.derive_prefix_pair(folder, to)
      if pair then
        Relink.remember_prefix(app.browser.relink_prefixes, pair.old, pair.new)
        Store.save(app.browser)
      end
    end
    pool.folders[fi] = to
    pool.files = {}
  end
  if remapped then
    if Form.small_button(ctx, "##folder_auto_" .. fi, "Auto", "line", "Relink to remembered location:\n" .. remapped) then relink(remapped) end
    r.ImGui_SameLine(ctx, 0, 6)
  end
  if Form.small_button(ctx, "##folder_relink_" .. fi, "Relink", "line", "Folder not found - locate its new location") then
    local pick = Dialogs.browse_folder("Locate folder for " .. (pool.alias or pool.id), remapped or folder, "source")
    if pick and Relink.dir_exists(pick) then relink(pick) end
  end
end

-- The end of a path says more than its beginning, so that is what is kept.
local function path_end(path, room)
  if S.tw("body", path) <= room then return path end
  local from = 1
  while from < #path and S.tw("body", "..." .. path:sub(from)) > room do
    from = from + 1
    while from < #path and (path:byte(from) & 0xC0) == 0x80 do from = from + 1 end
  end
  return "..." .. path:sub(from)
end

local function draw_folders(app, pool)
  local ctx = app.ctx
  local c = Theme.colors
  local drop, move = nil, nil
  local count = #pool.folders
  for fi = 1, count do
    local folder = pool.folders[fi]
    local missing = not Relink.dir_exists(folder)
    S.use(ctx)
    local x, y = r.ImGui_GetCursorScreenPos(ctx)
    local w = r.ImGui_GetContentRegionAvail(ctx)
    S.rect(x, y, x + w, y + 28, c.well, 6)
    local _, over = S.hit("##folder_path_" .. fi, x, y, math.max(10, w - 84), 28)
    if over then r.ImGui_SetTooltip(ctx, folder .. (missing and "\nThis folder is not there any more." or "")) end
    S.label("body", x + 10, y, 28, missing and c.danger or c.text, path_end(folder, w - 98))
    -- The order matters for the folder bias: top = low end, bottom = high end.
    local bx = x + w - 80
    if S.iconbtn("##folder_up_" .. fi, bx, y + 2, 24, "up", false, fi > 1 and "Move up" or nil, fi == 1 and c.frame_active or nil)
      and fi > 1 then move = { from = fi, to = fi - 1 } end
    if S.iconbtn("##folder_down_" .. fi, bx + 26, y + 2, 24, "down", false, fi < count and "Move down" or nil, fi == count and c.frame_active or nil)
      and fi < count then move = { from = fi, to = fi + 1 } end
    if S.iconbtn("##folder_" .. fi, bx + 52, y + 2, 24, "close", false, "Take this folder out of the pool") then drop = fi end
    r.ImGui_SetCursorScreenPos(ctx, x, y)
    r.ImGui_Dummy(ctx, 1, 28)
    if missing then relink_buttons(app, pool, fi, folder) end
  end
  if drop then
    table.remove(pool.folders, drop)
    pool.files = {}
  elseif move then
    table.insert(pool.folders, move.to, table.remove(pool.folders, move.from))
    pool.files = {}
  end

  if r.ImGui_Button(ctx, "+ Add folder##add_folder") then
    local folder = Dialogs.browse_folder("Select folder for " .. (pool.alias or pool.id), "", "source")
    if folder then pool.folders[#pool.folders + 1] = folder; pool.files = {} end
  end
  r.ImGui_SameLine(ctx, 0, 14)
  local changed, value = Form.check(ctx, "Subfolders##recursive", pool.recursive)
  if changed then pool.recursive = value; pool.files = {} end
end

local function draw_pool(app, pool_id, pool)
  local ctx = app.ctx
  Form.field(ctx, "Name")
  local changed, value = r.ImGui_InputText(ctx, "##alias", pool.alias)
  if changed then pool.alias = value end

  -- A fixed pool is a list of files, not a folder: it came out of a heatmap
  -- cell, where what selects a sample is how it measures rather than where it
  -- lives. The folder editor is hidden for it -- not only because it has
  -- nothing to show, but because "+ Add folder" and the Subfolders tick both
  -- clear pool.files to force a rescan, and for this pool that rescan can never
  -- put anything back.
  if pool.fixed then
    Theme.help(ctx, pool.fixed_origin or "A fixed set of samples.")
  else
    draw_folders(app, pool)
  end

  Form.field(ctx, "Repeats")
  local mode = Form.choice(ctx, "##mode", {
    { label = "Allowed", tip = "A sample may be used more than once." },
    { label = "Use up", tip = "No repeats until every sample was used once, then a reshuffle." },
  }, pool.mode == "use_up" and 2 or 1)
  if mode then pool.mode = mode == 2 and "use_up" or "repeat" end

  Form.field(ctx, "Use")
  local shape = Form.choice(ctx, "##pool_shape", Form.SHAPES, Form.shape_at(pool.shape_mode))
  if shape then
    pool.shape_mode = Form.SHAPE_IDS[shape]
    pool._views = nil
  end

  -- Folder bias orders the pick across folders; a fixed pool has none.
  if not pool.fixed then
    draw_folder_bias(app, pool)
    if r.ImGui_Button(ctx, "Scan##pool_rescan") then Scanner.scan_pool(pool) end
    Form.tip(ctx, "Counts the samples in these folders.")
    r.ImGui_SameLine(ctx)
  end
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), Theme.colors.danger)
  if Theme.ghost_button(ctx, "Delete pool##delete_pool") then app.builder.pool_pending_delete = pool_id end
  r.ImGui_PopStyleColor(ctx)
  r.ImGui_Dummy(ctx, 0, 2)
end

-- Above the list of pools, and always in view.
local function pool_tools(app)
  local ctx = app.ctx
  local b = app.builder
  if Theme.primary_button(ctx, "+ Pool##builder_add_pool", 84, 0) then b.pool_open = add_pool(app) end
  Form.tip(ctx, "A pool points to one or more sample folders.\nOn export each slot gets a random sample from its pool.")

  -- One button for the whole stack. A pool opened out is a folder list, a mode,
  -- a bias and a scan button, and shutting eight of them one at a time is eight
  -- clicks in the exact order you would rather not spend them.
  --
  -- Which way it goes next is remembered here rather than read back off the
  -- headers: ImGui keeps the open state per header id and will not be asked
  -- about it, so a button that tried to work out "are they all open?" would have
  -- to guess. Remembering what it last did is the one answer that is never
  -- wrong about its own effect.
  --
  -- The pools are only forced on the frame the button is pressed, which is what
  -- keeps a single header clickable afterwards -- forcing every frame would nail
  -- them shut.
  if #b.pool_order > 1 then
    r.ImGui_SameLine(ctx)
    local collapsed = b.pools_collapsed == true
    if Theme.ghost_button(ctx, collapsed and "Expand all##builder_pools_all" or "Collapse all##builder_pools_all", 96, 0) then
      b.pool_header_action = collapsed and "expand" or "collapse"
      b.pools_collapsed = not collapsed
    end
    Form.tip(ctx, collapsed and "Open every pool again." or "Fold every pool shut.")
  end
end

local function draw_pools(app)
  local ctx = app.ctx
  local b = app.builder

  if #b.pool_order == 0 then
    Theme.help(ctx, "No pools yet. A pool points to one or more folders with samples: one for kicks, one for snares, and so on. Add one, then link slots to it.")
  end

  for _, pool_id in ipairs(b.pool_order) do
    local pool = app.pools[pool_id]
    if pool then
      r.ImGui_PushID(ctx, pool_id)
      local header = string.format("%s   (%d)", pool.alias or pool_id, pool_sample_count(pool))
      if b.pool_header_action then
        r.ImGui_SetNextItemOpen(ctx, b.pool_header_action == "expand", r.ImGui_Cond_Always())
      elseif b.pool_open == pool_id then
        r.ImGui_SetNextItemOpen(ctx, true, r.ImGui_Cond_Always())
        b.pool_open = nil
      end
      if r.ImGui_CollapsingHeader(ctx, header .. "###header") then draw_pool(app, pool_id, pool) end
      r.ImGui_PopID(ctx)
    end
  end
  b.pool_header_action = nil

  if b.pool_pending_delete then
    -- Taken before, not after: what you want back is the state you had.
    Undo.push(b.undo, app, "delete pool")
    local id = b.pool_pending_delete
    app.pools[id] = nil
    for i, pid in ipairs(b.pool_order) do
      if pid == id then table.remove(b.pool_order, i); break end
    end
    for _, slot in ipairs(app.kitdef.slots) do
      if slot.pool_id == id then slot.pool_id = nil end
    end
    b.pool_pending_delete = nil
  end
end

-- Cached "how many pool files match this filter" lookup for the Filter column.
local function match_count_cached(app, pool, spec)
  local spec_key = spec.keyword and ("k:" .. spec.keyword:lower()) or ("c:" .. tostring(spec.category))
  local key = tostring(pool.id) .. "|" .. spec_key .. "|" .. #pool.files
  local cache = app.builder.match_cache
  local count = cache[key]
  if count == nil then
    count = Categories.match_count(pool.files, spec)
    cache[key] = count
  end
  return count
end

local function draw_filter_cell(app, slot, pool)
  local ctx = app.ctx
  local c = Theme.colors

  local filter_label = "(any)"
  if slot.keyword and slot.keyword ~= "" then
    filter_label = '"' .. slot.keyword .. '"'
  elseif slot.category then
    local cat = Categories.by_id(slot.category)
    filter_label = cat and cat.label or slot.category
  end

  local spec = Categories.spec_for_slot(slot)
  local count, total
  if spec and pool and pool.files and #pool.files > 0 then
    count = match_count_cached(app, pool, spec)
    total = #pool.files
  end

  local zero_matches = count == 0
  if zero_matches then r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), c.danger) end
  r.ImGui_SetNextItemWidth(ctx, -1)
  if r.ImGui_BeginCombo(ctx, "##slot_filter", filter_label) then
    if r.ImGui_Selectable(ctx, "(any)##filter_any", spec == nil) then
      slot.category, slot.keyword, slot.type_label = nil, nil, nil
    end
    for _, cat in ipairs(Categories.list) do
      local selected = slot.category == cat.id and not (slot.keyword and slot.keyword ~= "")
      if r.ImGui_Selectable(ctx, cat.label .. "##filter_" .. cat.id, selected) then
        slot.category, slot.keyword, slot.type_label = cat.id, nil, cat.label
      end
    end
    r.ImGui_Separator(ctx)
    r.ImGui_AlignTextToFramePadding(ctx)
    Theme.label(ctx, "Custom:")
    r.ImGui_SameLine(ctx)
    r.ImGui_SetNextItemWidth(ctx, 110)
    local kw_changed, kw_value = r.ImGui_InputText(ctx, "##filter_custom", slot.keyword or "")
    if kw_changed then
      if kw_value ~= "" then
        slot.keyword, slot.category, slot.type_label = kw_value, nil, kw_value
      else
        slot.keyword = nil
        slot.type_label = slot.category and (Categories.by_id(slot.category) or {}).label or nil
      end
    end
    r.ImGui_EndCombo(ctx)
  end
  if zero_matches then r.ImGui_PopStyleColor(ctx) end

  if count and r.ImGui_IsItemHovered(ctx) then
    r.ImGui_SetTooltip(ctx, string.format("%d of %d samples match", count, total))
  end
end

-- Per-slot character override. Empty by default: the kit-wide setting applies unless a slot says otherwise ("whole kit dark, but this hat
-- short and sharp").
local function draw_slot_character(app, slot)
  local ctx = app.ctx
  local active = Tags.bias_active(slot.tag_bias)

  if active then
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), Theme.colors.accent)
  end
  if Theme.ghost_button(ctx, (active and "On" or "\226\128\148") .. "##slot_char", 36, 0) then
    slot.tag_bias = slot.tag_bias or Tags.new_bias_config()
    r.ImGui_OpenPopup(ctx, "##slot_char_popup")
  end
  if active then r.ImGui_PopStyleColor(ctx) end
  if r.ImGui_IsItemHovered(ctx) then
    r.ImGui_SetTooltip(ctx, active
      and ("Character for this slot: " .. Tags.bias_summary(slot.tag_bias) .. "\nOverrides the kit-wide setting.")
      or "Character for this slot only.\nLeave off to follow the kit-wide setting on Names and picking.")
  end

  if r.ImGui_BeginPopup(ctx, "##slot_char_popup") then
    slot.tag_bias = slot.tag_bias or Tags.new_bias_config()
    Theme.section(ctx, string.format("Slot %d character", slot.number or 0))
    Theme.help(ctx, "Overrides the kit-wide character for this slot only.")
    r.ImGui_Dummy(ctx, 340, 2)
    Character.draw(ctx, slot.tag_bias, "slot")
    r.ImGui_Separator(ctx)
    if Theme.ghost_button(ctx, "Clear##slot_char_clear") then
      slot.tag_bias = nil
      r.ImGui_CloseCurrentPopup(ctx)
    end
    r.ImGui_EndPopup(ctx)
  end
end

local function slot_tools(app)
  local ctx = app.ctx
  local kitdef = app.kitdef
  if Theme.primary_button(ctx, "From pattern\226\128\166##sp_open", 112, 0) then
    r.ImGui_OpenPopup(ctx, "##slot_pattern_popup")
  end
  Form.tip(ctx, "Type Kick, Snare, Hihat, Clap and get slots with the\nfilter and the matching pool already set.")
  Form.flow(ctx, 108)
  -- Quick layout builds slots, so it belongs here rather than as a step of its
  -- own after them -- it REPLACES the table, which read like a refinement when
  -- it sat further down the page.
  if r.ImGui_Button(ctx, "Quick layout\226\128\166##qp_open", 108, 0) then
    r.ImGui_OpenPopup(ctx, "##qp_popup")
  end
  Form.tip(ctx, "Fill a whole keyboard from three pools in one go.\nReplaces the slots you have.")
  Form.flow(ctx, 60)
  if r.ImGui_Button(ctx, "+ Slot##add_slot", 60, 0) then add_slot(app, nil) end
  Form.flow(ctx, 74)
  if r.ImGui_Button(ctx, "+ 16 slots##add_16_slots", 74, 0) then
    for _ = 1, 16 do add_slot(app, nil) end
  end
  Form.flow(ctx, 112)
  if Theme.ghost_button(ctx, "Renumber notes##renote", 112, 0) then
    for i, slot in ipairs(kitdef.slots) do slot.midi_note = math.min(127, 35 + i) end
  end
  Form.tip(ctx, string.format("Numbers the notes upward from %s (36), one per slot.", Naming.note_name(36)))
  draw_pattern_slots_popup(app)
  draw_quick_layout_popup(app)
end

-- `height` nil = as high as the rows are.
local function draw_slots(app, height)
  local ctx = app.ctx
  local c = Theme.colors
  local kitdef = app.kitdef

  if #kitdef.slots == 0 then
    Theme.help(ctx, "No slots yet. A slot is one sound in the kit, and draws from the pool you link it to. 'From pattern' makes them for you out of a line like Kick, Snare, Hihat, Clap.")
    return
  end

  local avail_w = select(1, r.ImGui_GetContentRegionAvail(ctx))
  local narrow = (tonumber(avail_w) or 999) < 430

  local flags = r.ImGui_TableFlags_BordersInnerH() | r.ImGui_TableFlags_ScrollY()
  if narrow then
    flags = flags | r.ImGui_TableFlags_SizingFixedFit() | r.ImGui_TableFlags_ScrollX()
  else
    flags = flags | r.ImGui_TableFlags_SizingStretchProp()
  end
  local row_h = r.ImGui_GetFrameHeight(ctx) + 11
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_CellPadding(), 5, 5)
  if r.ImGui_BeginTable(ctx, "##slots_table", 8, flags, 0, height or math.ceil((#kitdef.slots + 1) * row_h + 14)) then
    local fixed = r.ImGui_TableColumnFlags_WidthFixed()
    local wide = narrow and fixed or r.ImGui_TableColumnFlags_WidthStretch()
    r.ImGui_TableSetupScrollFreeze(ctx, 0, 1)
    r.ImGui_TableSetupColumn(ctx, "#", fixed, 38)
    r.ImGui_TableSetupColumn(ctx, "Pool", wide, narrow and 110 or 1)
    r.ImGui_TableSetupColumn(ctx, "Note", fixed, 38)
    r.ImGui_TableSetupColumn(ctx, "Pad", fixed, 38)
    r.ImGui_TableSetupColumn(ctx, "Filter", wide, narrow and 120 or 1)
    r.ImGui_TableSetupColumn(ctx, "Char", fixed, 36)
    r.ImGui_TableSetupColumn(ctx, "Lock", wide, narrow and 130 or 1.2)
    r.ImGui_TableSetupColumn(ctx, "##del", fixed, 24)
    r.ImGui_TableHeadersRow(ctx)

    local pending_delete = nil
    for i, slot in ipairs(kitdef.slots) do
      r.ImGui_PushID(ctx, i)
      r.ImGui_TableNextRow(ctx)

      r.ImGui_TableNextColumn(ctx)
      r.ImGui_SetNextItemWidth(ctx, -1)
      local n_changed, n_value = r.ImGui_InputInt(ctx, "##slot_number", slot.number, 0)
      if n_changed then slot.number = n_value end

      r.ImGui_TableNextColumn(ctx)
      r.ImGui_SetNextItemWidth(ctx, -1)
      local pool = app.pools[slot.pool_id]
      local pool_label = pool and pool.alias or "(no pool)"
      if not pool then r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), c.warning) end
      if r.ImGui_BeginCombo(ctx, "##slot_pool", pool_label) then
        for _, pool_id in ipairs(app.builder.pool_order) do
          local p = app.pools[pool_id]
          if p then
            local selected = slot.pool_id == pool_id
            if r.ImGui_Selectable(ctx, p.alias .. "##pool_opt_" .. pool_id, selected) then
              slot.pool_id = pool_id
            end
          end
        end
        r.ImGui_EndCombo(ctx)
      end
      if not pool then r.ImGui_PopStyleColor(ctx) end

      r.ImGui_TableNextColumn(ctx)
      r.ImGui_SetNextItemWidth(ctx, -1)
      local note_changed, note_value = r.ImGui_InputInt(ctx, "##slot_note", slot.midi_note, 0)
      if note_changed then slot.midi_note = math.max(0, math.min(127, note_value)) end

      r.ImGui_TableNextColumn(ctx)
      r.ImGui_SetNextItemWidth(ctx, -1)
      local pad_changed, pad_value = r.ImGui_InputInt(ctx, "##slot_pad", slot.pad or slot.number, 0)
      if pad_changed then slot.pad = pad_value end

      r.ImGui_TableNextColumn(ctx)
      draw_filter_cell(app, slot, pool)

      r.ImGui_TableNextColumn(ctx)
      draw_slot_character(app, slot)

      r.ImGui_TableNextColumn(ctx)
      if slot.lock_file then
        local shown = slot.lock_file:match("([^/\\]+)$") or slot.lock_file
        S.use(ctx)
        local lx, ly = r.ImGui_GetCursorScreenPos(ctx)
        local lw = r.ImGui_GetContentRegionAvail(ctx)
        local _, over = S.hit("##locked_file", lx, ly, math.max(8, lw - 30), 30)
        if over then r.ImGui_SetTooltip(ctx, slot.lock_file) end
        S.label("body", lx, ly, 30, c.accent, shown, math.max(8, lw - 32))
        if S.iconbtn("##unlock", lx + lw - 26, ly + 3, 24, "close", false, "Unlock: pick at random again") then slot.lock_file = nil end
      else
        if Theme.ghost_button(ctx, "Lock\226\128\166##lock") then
          local file = Dialogs.browse_file("Select fixed sample", "", nil, "source")
          if file then slot.lock_file = file end
        end
        Form.tip(ctx, "Always use one file here instead of a random pick.")
      end

      r.ImGui_TableNextColumn(ctx)
      S.use(ctx)
      local dx, dy = r.ImGui_GetCursorScreenPos(ctx)
      if S.iconbtn("##delete_slot", dx, dy + 3, 24, "bin", false, "Delete this slot") then pending_delete = i end

      r.ImGui_PopID(ctx)
    end
    r.ImGui_EndTable(ctx)
    if pending_delete then table.remove(kitdef.slots, pending_delete) end
  end
  r.ImGui_PopStyleVar(ctx)
end

local function pool_picker(app, label, key)
  local ctx = app.ctx
  local current = app.builder[key]
  local pool = current and app.pools[current]
  local caption = label:gsub("##.*$", "")
  local suffix = label:match("##(.+)$") or caption
  r.ImGui_AlignTextToFramePadding(ctx)
  Theme.label(ctx, caption)
  r.ImGui_SetNextItemWidth(ctx, fit_w(ctx, 260, 20))
  if r.ImGui_BeginCombo(ctx, "##" .. suffix, pool and pool.alias or "(pick pool)") then
    for _, pool_id in ipairs(app.builder.pool_order) do
      local p = app.pools[pool_id]
      if p then
        local selected = current == pool_id
        if r.ImGui_Selectable(ctx, p.alias .. "##" .. suffix .. "_" .. pool_id, selected) then
          app.builder[key] = pool_id
        end
      end
    end
    r.ImGui_EndCombo(ctx)
  end
end

-- Slots from a pattern -------------------------------------------------------
--
-- The Builder's real cost is the setup: a pool, its folders, sixteen slots, a
-- pool on each, a filter on each. Explosion already solves that with a comma
-- separated pattern, and the same parser works here -- with one addition that
-- matters more than it sounds: the pattern word is matched against the pool
-- ALIASES, so pools called Kick / Snare / Hihat get wired up on their own.

-- Exact alias match first, then a loose one so "Kicks" still answers to "Kick".
local function pool_for_word(app, word)
  word = (word or ""):lower()
  if word == "" then return nil end

  for _, id in ipairs(app.builder.pool_order) do
    local pool = app.pools[id]
    if pool and (pool.alias or ""):lower() == word then return id end
  end
  for _, id in ipairs(app.builder.pool_order) do
    local alias = (app.pools[id] and app.pools[id].alias or ""):lower()
    if alias ~= "" and (alias:find(word, 1, true) or word:find(alias, 1, true)) then
      return id
    end
  end
  return nil
end

local function spec_word(spec, label)
  if spec.keyword and spec.keyword ~= "" then return spec.keyword end
  return (label or ""):gsub('"', "")
end

draw_pattern_slots_popup = function(app)
  local ctx = app.ctx
  local c = Theme.colors
  local b = app.builder
  if not r.ImGui_BeginPopup(ctx, "##slot_pattern_popup") then return end

  Theme.section(ctx, "Slots from a pattern")
  Theme.help(ctx, "Comma-separated categories or keywords, repeated to fill the slots. Each slot gets that filter, and the pool whose alias matches the word.")
  r.ImGui_Dummy(ctx, 420, 2)

  b.slot_pattern = b.slot_pattern or ""
  b.slot_pattern_count = b.slot_pattern_count or 16

  r.ImGui_SetNextItemWidth(ctx, fit_w(ctx, 300, 40))
  local p_changed, p_value = r.ImGui_InputTextWithHint(ctx, "##slot_pattern",
    "e.g. Kick, Snare, Hihat, Clap", b.slot_pattern)
  if p_changed then b.slot_pattern = p_value end
  r.ImGui_SameLine(ctx)
  if Theme.ghost_button(ctx, "+##slot_pattern_add", 26) then
    r.ImGui_OpenPopup(ctx, "##slot_pattern_cats")
  end
  if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "Append a category") end
  if r.ImGui_BeginPopup(ctx, "##slot_pattern_cats") then
    for _, cat in ipairs(Categories.list) do
      if r.ImGui_Selectable(ctx, cat.label .. "##sp_add_" .. cat.id) then
        b.slot_pattern = b.slot_pattern == "" and cat.label or (b.slot_pattern .. ", " .. cat.label)
      end
    end
    r.ImGui_EndPopup(ctx)
  end

  -- The same list Explosion offers, and the same store: a pattern saved on
  -- either page shows up on the other.
  r.ImGui_SameLine(ctx)
  local from_preset = PatternPresets.button(ctx, "slots", b.slot_pattern, b)
  if from_preset then b.slot_pattern = from_preset end

  r.ImGui_SetNextItemWidth(ctx, 180)
  local n_changed, n_value = r.ImGui_SliderInt(ctx, "Slots##slot_pattern_count", b.slot_pattern_count, 1, 128, "%d")
  if n_changed then b.slot_pattern_count = n_value end

  pool_picker(app, "Pool when nothing matches##slot_pattern_pool", "slot_pattern_pool")

  -- Which pool each word resolved to, before anything is created.
  local specs, labels = Categories.parse_pattern(b.slot_pattern)
  local unmatched = 0
  if #labels > 0 then
    r.ImGui_Dummy(ctx, 0, 2)
    local pushed = Theme.push_small(ctx)
    for i = 1, #labels do
      local id = pool_for_word(app, spec_word(specs[i], labels[i])) or b.slot_pattern_pool
      local pool = id and app.pools[id]
      if not pool then unmatched = unmatched + 1 end
      r.ImGui_TextColored(ctx, pool and c.success or c.warning, string.format(
        "%s  \226\134\146  %s", labels[i], pool and (pool.alias or "pool") or "no pool"))
    end
    Theme.pop_font(ctx, pushed)
  end

  local existing = #(app.kitdef.slots or {})
  if existing > 0 then
    r.ImGui_TextColored(ctx, c.warning,
      string.format("Replaces the %d slot%s you have now.", existing, existing == 1 and "" or "s"))
  end

  r.ImGui_BeginDisabled(ctx, #specs == 0)
  if Theme.primary_button(ctx, "Create slots##slot_pattern_go", 150, 0) then
    Undo.push(app.builder.undo, app, "slots from pattern")
    local slots = {}
    for i = 1, b.slot_pattern_count do
      local idx = ((i - 1) % #specs) + 1
      local spec = specs[idx]
      local slot = {
        number = i,
        pool_id = pool_for_word(app, spec_word(spec, labels[idx])) or b.slot_pattern_pool,
        midi_note = math.min(127, 35 + i),
        pad = i,
        lock_file = nil,
      }
      if spec.category then slot.category = spec.category else slot.keyword = spec.keyword end
      -- Same field the filter cell sets by hand: core/naming.lua puts it in the
      -- exported filename, so generated slots name their files like the rest.
      slot.type_label = Categories.spec_label(spec)
      slots[i] = slot
    end
    app.kitdef.slots = slots
    r.ImGui_CloseCurrentPopup(ctx)
  end
  r.ImGui_EndDisabled(ctx)
  if unmatched > 0 and r.ImGui_IsItemHovered(ctx) then
    r.ImGui_SetTooltip(ctx, "Slots with no pool are created anyway; link them in the table.")
  end

  r.ImGui_EndPopup(ctx)
end

draw_quick_layout_popup = function(app)
  local ctx = app.ctx
  local c = Theme.colors
  if not r.ImGui_BeginPopup(ctx, "##qp_popup") then return end

  Theme.section(ctx, "Quick layout (128 slots)")
  Theme.help(ctx, "White keys alternate between pool A/B, all black keys go to one pool (e.g. Kick/Snare/Hi-hat).")
  r.ImGui_Dummy(ctx, 320, 2)

  pool_picker(app, "White keys A (e.g. Kick)##qp_a", "quick_white_a")
  pool_picker(app, "White keys B (e.g. Snare)##qp_b", "quick_white_b")
  pool_picker(app, "Black keys (e.g. Hi-hat)##qp_black", "quick_black")

  local existing = #(app.kitdef.slots or {})
  if existing > 0 then
    r.ImGui_TextColored(ctx, c.warning,
      string.format("Replaces the %d slot%s you have now.", existing, existing == 1 and "" or "s"))
  end

  local can_generate = app.builder.quick_white_a and app.builder.quick_white_b and app.builder.quick_black
  r.ImGui_BeginDisabled(ctx, not can_generate)
  if Theme.primary_button(ctx, "Generate 128 slots##qp_generate", 180, 0) then
    Undo.push(app.builder.undo, app, "quick layout")
    local layout = Engine.quick_preview_kitdef(
      app.builder.quick_white_a, app.builder.quick_white_b, app.builder.quick_black,
      { destination = app.kitdef.export.destination, naming = app.kitdef.naming, export = app.kitdef.export }
    )
    app.kitdef.slots = layout.slots
    r.ImGui_CloseCurrentPopup(ctx)
  end
  r.ImGui_EndDisabled(ctx)
  r.ImGui_EndPopup(ctx)
end

-- Saving and loading is a file operation, not a step in building a kit, so it
-- sits in a bar above the steps rather than interrupting them halfway down.
local function draw_presets_body(app)
  local ctx = app.ctx
  local c = Theme.colors

  r.ImGui_SetNextItemWidth(ctx, fit_w(ctx, 240, 90))
  local name_changed, name_value = r.ImGui_InputText(ctx, "##preset_name", app.builder.preset_name)
  if name_changed then app.builder.preset_name = name_value end
  r.ImGui_SameLine(ctx)
  local can_save = app.builder.preset_name ~= ""
  r.ImGui_BeginDisabled(ctx, not can_save)
  if r.ImGui_Button(ctx, "Save##preset_save") then
    local ok, err = Presets.save(app.builder.preset_name, app.kitdef, app.pools)
    app.builder.preset_status = ok and "Saved." or ("Error: " .. tostring(err))
    app.builder.presets_list = Presets.list()
  end
  r.ImGui_EndDisabled(ctx)
  if app.builder.preset_status then
    r.ImGui_SameLine(ctx)
    r.ImGui_AlignTextToFramePadding(ctx)
    r.ImGui_TextColored(ctx, c.text_dim, app.builder.preset_status)
  end

  if #app.builder.presets_list == 0 then
    r.ImGui_TextColored(ctx, c.text_faint, "(no presets saved yet)")
  end
  for _, name in ipairs(app.builder.presets_list) do
    r.ImGui_PushID(ctx, "preset_" .. name)
    r.ImGui_AlignTextToFramePadding(ctx)
    r.ImGui_Bullet(ctx)
    r.ImGui_SameLine(ctx)
    r.ImGui_Text(ctx, name)
    r.ImGui_SameLine(ctx)
    if r.ImGui_SmallButton(ctx, "Load##load") then load_preset(app, name) end
    r.ImGui_SameLine(ctx)
    if r.ImGui_SmallButton(ctx, "Update##update") then
      local ok, err = Presets.save(name, app.kitdef, app.pools)
      app.builder.preset_status = ok and ("Updated '" .. name .. "'.") or ("Error: " .. tostring(err))
      app.builder.presets_list = Presets.list()
    end
    if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "Overwrite this preset with the current pools and slots.") end
    r.ImGui_SameLine(ctx)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), c.danger)
    if r.ImGui_SmallButton(ctx, "Delete##delpreset") then
      -- Read before removing, so undo has something to write back. A preset is
      -- a file, and the snapshot the other actions take -- pools and slots in
      -- memory -- cannot bring a file back.
      local raw = Presets.read_raw(name)
      local was_loaded = app.builder.loaded_preset == name
      Presets.delete(name)
      if was_loaded then app.builder.loaded_preset = nil end
      app.builder.presets_list = Presets.list()
      if raw then
        Undo.push_action(app.builder.undo, "delete preset", function()
          Presets.write_raw(name, raw)
          if was_loaded then app.builder.loaded_preset = name end
          app.builder.presets_list = Presets.list()
        end)
      end
    end
    r.ImGui_PopStyleColor(ctx)
    r.ImGui_PopID(ctx)
  end
end

local PARTS = {
  { label = "Pools and slots", tip = "What goes in the kit" },
  { label = "Names and picking", tip = "What the files are called, and which way the random pick leans" },
}

-- The row above the page, behind the switch between Explosion and Builder.
-- Returns how much of the page it takes.
function M.header(app, x, y, w)
  if not app.kitdef then return 42 end
  local ctx = app.ctx
  local c = Theme.colors
  local b = app.builder
  S.use(ctx)
  local two_rows = w < 760
  local left, top = two_rows and x or x + 166, two_rows and y + 38 or y
  local picked, pw = S.seg("##part", left, top, 30, PARTS, b.part or 1)
  if picked then b.part = picked end

  local right = x + w
  if S.pill("##builder_presets", right - 88, top, 88, 30, "Presets\226\128\166", nil,
    "Save, load, update and delete pool + slot presets.") then
    r.ImGui_OpenPopup(ctx, "##builder_presets_popup")
  end
  if r.ImGui_BeginPopup(ctx, "##builder_presets_popup") then
    Theme.section(ctx, "Presets")
    r.ImGui_Dummy(ctx, 360, 2)
    draw_presets_body(app)
    r.ImGui_EndPopup(ctx)
  end
  S.use(ctx)
  right = right - 98

  local room = right - (left + pw) - 16
  if room > 60 then
    local name = S.fit("small", b.loaded_preset or "Unsaved kit", math.min(220, room))
    S.right("small", right, top, 30, c.text_dim, name)
    right = right - S.tw("small", name) - 14
  end

  -- Undo appears only when there is something to undo: a permanently dim button
  -- in a corner is one you learn to stop seeing, so when it finally mattered it
  -- was not findable. It names what it will put back, because a bare "Undo"
  -- leaves you guessing whether it means the pool you just deleted or the slots
  -- you replaced before that.
  local label = Undo.label(b.undo)
  if label then
    local to = two_rows and x + w or right
    local words = "Undo " .. label
    local uw = math.min(math.ceil(S.tw("body", words)) + 24, to - (two_rows and x + 166 or left + pw + 12))
    if uw > 40 and S.pill("##builder_undo", to - uw, two_rows and y or top, uw, 30, words, "line",
      "Ctrl+Z -- puts back what was there before you " .. label .. ".") then
      Undo.pop(b.undo, app)
    end
  end
  return two_rows and 80 or 42
end

local function draw_empty_state(app, x, y, w, h)
  local ctx = app.ctx
  Form.cards(ctx, "builder_start", x, y, w, h, {
    { { "start_new", "A new kit", {}, function()
      Theme.help(ctx, "Define the composition yourself: create pools per instrument and link slots to pools. On export each slot gets a random sample from its pool.")
      if Theme.primary_button(ctx, "Fresh start##builder_fresh", 140, 34) then
        app.kitdef = M.new_kitdef()
        app.pools = {}
        app.builder.pool_order = {}
      end
    end } },
    { { "start_preset", "Or load a preset", {}, function()
      if #app.builder.presets_list == 0 then Theme.help(ctx, "No presets saved yet.") end
      for _, name in ipairs(app.builder.presets_list) do
        r.ImGui_PushID(ctx, "empty_" .. name)
        if r.ImGui_Button(ctx, "Load##empty_load", 56) then load_preset(app, name) end
        r.ImGui_SameLine(ctx)
        Form.text(ctx, name, Theme.colors.text)
        r.ImGui_PopID(ctx)
      end
    end } },
  })
end

local function slots_note(app)
  local open = 0
  for _, slot in ipairs(app.kitdef.slots) do
    if not app.pools[slot.pool_id] then open = open + 1 end
  end
  local n = #app.kitdef.slots
  if n == 0 then return nil end
  if open > 0 then return string.format("%d, of which %d without a pool", n, open), Theme.colors.warning end
  return tostring(n)
end

function M.draw(app, x, y, w, h)
  if not app.kitdef then
    draw_empty_state(app, x, y, w, h)
    return
  end

  local ctx = app.ctx

  -- Ctrl+Z, with the same guard the sample list uses: while a field or a slider
  -- is active the keys belong to it. Taking Ctrl+Z off a text box would be a
  -- worse bug than the one this feature exists to soften.
  if r.ImGui_IsKeyPressed and r.ImGui_Key_Z and r.ImGui_Mod_Ctrl then
    local typing = r.ImGui_IsAnyItemActive and r.ImGui_IsAnyItemActive(ctx)
    local ctrl = r.ImGui_GetKeyMods and ((r.ImGui_GetKeyMods(ctx) & r.ImGui_Mod_Ctrl()) ~= 0)
    if ctrl and not typing and r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_Z(), false) then
      Undo.pop(app.builder.undo, app)
    end
  end

  local bar = ExportDialog.bar_height(w)
  local room = h - bar - Form.GAP
  if app.builder.part == 2 then
    ExportDialog.cards(app, x, y, w, room)
  else
    local note, colour = slots_note(app)
    local n_pools = #app.builder.pool_order
    local pools = { note = n_pools > 0 and tostring(n_pools) or nil, tools = function() pool_tools(app) end }
    local slots = { note = note, note_colour = colour, tools = function() slot_tools(app) end }
    if w >= Form.WIDE then
      -- Both as high as the page, each with its own list to scroll.
      local pw = math.floor(S.clamp(w * 0.36, 332, 440))
      pools.h, slots.h, slots.still = room, room, true
      Form.card(ctx, "pools", x, y, pw, "Pools", pools, function() draw_pools(app) end)
      Form.card(ctx, "slots", x + pw + Form.GAP, y, w - pw - Form.GAP, "Slots", slots, function()
        draw_slots(app, select(2, r.ImGui_GetContentRegionAvail(ctx)))
      end)
    else
      Form.cards(ctx, "builder", x, y, w, room, { {
        { "pools_low", "Pools", pools, function() draw_pools(app) end },
        { "slots_low", "Slots", slots, function() draw_slots(app) end },
      } })
    end
  end
  ExportDialog.bar(app, x, y + h - bar, w)
end

return M
