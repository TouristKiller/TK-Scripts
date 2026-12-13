-- Batch export options + progress for the Kit Builder (milestone 2/3):
-- naming convention, kit count, optional logs, and a per-frame batch runner
-- so large batches (100+ kits) don't freeze the ReaImGui loop.

local r = reaper
local Engine  = require("core.engine")
local Dialogs = require("core.dialogs")
local Theme   = require("core.theme")
local Naming  = require("core.naming")
local Bias    = require("core.bias")
local Tags    = require("core.tags")
local Character = require("ui.character")
local Form    = require("ui.form")
local Rng     = require("core.rng")

local M = {}

local function trim(s)
  return (tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", ""))
end

local STEPS_PER_FRAME = 2

local PREFIX_STYLES = { "1", "01", "001" }
-- The example is spelled out by Naming rather than typed in, so it cannot drift
-- from what the filenames actually get -- which is exactly what happened when
-- the octave numbering moved and this label still said C1.
local NOTE_STYLES   = {
  { id = "name",   label = "Note name (" .. Naming.note_name(36) .. ")" },
  { id = "number", label = "Note number (36)" },
  { id = "none",   label = "None" },
}

function M.init(app)
  app.export_batch = nil
end

local function name_preview(app)
  local kitdef = app.kitdef
  local slot = kitdef.slots and kitdef.slots[1]
  if not slot then return nil end
  local pool = slot.pool_id and app.pools[slot.pool_id]
  local ok, name = pcall(Naming.build, slot, "kick_punchy.wav", pool, kitdef.naming)
  return ok and name or nil
end

-- Kit-wide character and length. Individual slots can override the character
-- (see the Char column in the slots table); this is the default they follow.
local function pick_card(app)
  local ctx = app.ctx
  local export = app.kitdef.export
  export.tag_bias = export.tag_bias or Tags.new_bias_config()
  export.length_bias = export.length_bias or Bias.new_config()
  local analysed, total = Engine.tag_coverage(app.pools)
  Character.draw(ctx, export.tag_bias, "export", { analysed = analysed, total = total })
  Form.rule(ctx)
  Form.length(ctx, export.length_bias, "export", export, true)
end

local function names_card(app)
  local ctx = app.ctx
  local kitdef = app.kitdef

  Form.field(ctx, "Kit name", -91)
  local changed, value = r.ImGui_InputTextWithHint(ctx, "##export_name_prefix", "Empty = a random name for every kit", kitdef.name_prefix or "")
  if changed then kitdef.name_prefix = (value ~= "") and value or nil end
  Form.tip(ctx, "What the name of every kit starts with.")
  r.ImGui_SameLine(ctx)
  local taken = kitdef.name_prefix ~= nil and kitdef.name_prefix ~= ""
  r.ImGui_BeginDisabled(ctx, taken)
  if r.ImGui_Button(ctx, "Generate##export_name_generate", 82) then
    kitdef.name_prefix = Engine.suggest_kit_name(kitdef, app.pools, app.script_path, trim(kitdef.name_seed))
  end
  r.ImGui_EndDisabled(ctx)
  if r.ImGui_IsItemHovered(ctx, r.ImGui_HoveredFlags_AllowWhenDisabled()) then
    r.ImGui_SetTooltip(ctx, taken and "Only works when Kit name is empty."
      or "Fills in a made-up kit name.\nWith a start word it builds around that word.")
  end

  Form.field(ctx, "Start word", 110)
  changed, value = r.ImGui_InputTextWithHint(ctx, "##export_name_seed", "Optional", kitdef.name_seed or "")
  if changed then kitdef.name_seed = trim(value) end
  Form.tip(ctx, "The word a made-up name is built around.")
  r.ImGui_SameLine(ctx, 0, 14)
  Form.text(ctx, "Words")
  r.ImGui_SameLine(ctx)
  r.ImGui_SetNextItemWidth(ctx, -1)
  Form.name_mode(ctx, kitdef, "export")
end

local function files_card(app)
  local ctx = app.ctx
  local export, naming = app.kitdef.export, app.kitdef.naming

  Form.field(ctx, "Number", 76)
  if r.ImGui_BeginCombo(ctx, "##export_prefix_style", naming.prefix_style) then
    for _, style in ipairs(PREFIX_STYLES) do
      if r.ImGui_Selectable(ctx, style .. "##prefix_" .. style, naming.prefix_style == style) then
        naming.prefix_style = style
      end
    end
    r.ImGui_EndCombo(ctx)
  end
  Form.tip(ctx, "How the number at the start of a filename is written.")
  r.ImGui_SameLine(ctx, 0, 14)
  Form.text(ctx, "Note")
  r.ImGui_SameLine(ctx)
  r.ImGui_SetNextItemWidth(ctx, -1)
  local note_label = "None"
  for _, opt in ipairs(NOTE_STYLES) do
    if opt.id == naming.note_style then note_label = opt.label end
  end
  if r.ImGui_BeginCombo(ctx, "##export_note_style", note_label) then
    for _, opt in ipairs(NOTE_STYLES) do
      if r.ImGui_Selectable(ctx, opt.label .. "##note_style_" .. opt.id, naming.note_style == opt.id) then
        naming.note_style = opt.id
      end
    end
    r.ImGui_EndCombo(ctx)
  end

  Form.field(ctx, "Separator", 76)
  local changed, value = r.ImGui_InputText(ctx, "##export_separator", naming.separator)
  if changed then naming.separator = value end
  r.ImGui_SameLine(ctx, 0, 14)
  changed, value = Form.check(ctx, "Pool name in filename##export_include_type", naming.include_type)
  if changed then naming.include_type = value end

  local preview = name_preview(app)
  Form.field(ctx, "Looks like")
  Form.text(ctx, preview or "Add a slot to see a filename.", preview and Theme.colors.accent or Theme.colors.text_faint)

  Form.rule(ctx)
  Form.field(ctx, "Also make")
  Form.stitched(ctx, export, "write_stitched", "export")
  Form.field(ctx, "Logs")
  changed, value = Form.check(ctx, "MIDI##export_midilog", export.write_midilog)
  if changed then export.write_midilog = value end
  Form.flow(ctx, 80, 16)
  changed, value = Form.check(ctx, "Sources##export_sourcelog", export.write_sourcelog)
  if changed then export.write_sourcelog = value end
  Form.flow(ctx, 120, 16)
  changed, value = Form.check(ctx, "Used samples##export_usedlog", export.write_usedlog)
  if changed then export.write_usedlog = value end
  Form.tip(ctx, "Avoids repeats across sessions.")
end

-- Batch progress + result summary in a modal popup. Keeps stepping the batch
-- per frame while open; Cancel stops a running batch, Close dismisses the
-- summary when done.
local function draw_progress_modal(app)
  local ctx = app.ctx
  local c = Theme.colors
  local batch = app.export_batch

  if not r.ImGui_IsPopupOpen(ctx, "Batch export###export_progress") then
    r.ImGui_OpenPopup(ctx, "Batch export###export_progress")
  end
  local visible, popup_open = r.ImGui_BeginPopupModal(ctx, "Batch export###export_progress", true, r.ImGui_WindowFlags_AlwaysAutoResize())
  if not visible then return end

  for _ = 1, STEPS_PER_FRAME do
    if batch.done then break end
    batch:step()
  end

  if batch.prefetch then
    local pf = batch.prefetch
    r.ImGui_ProgressBar(ctx, pf.total > 0 and (pf.index / pf.total) or 0, 380, 0, string.format("Analyzing sample lengths  %d / %d", pf.index, pf.total))
    r.ImGui_Dummy(ctx, 0, 2)
  end

  r.ImGui_ProgressBar(ctx, batch.index / batch.total, 380, 0, string.format("%d / %d", batch.index, batch.total))

  local close_requested = false
  if batch.done then
    r.ImGui_Dummy(ctx, 0, 2)
    r.ImGui_TextColored(ctx, c.success, string.format("Done: %d kits generated.", #batch.kits))

    if #batch.kits > 0 then
      if r.ImGui_BeginChild(ctx, "##export_result_kits", 380, math.min(150, #batch.kits * 20 + 8)) then
        for _, kit in ipairs(batch.kits) do
          r.ImGui_Text(ctx, (kit.stitched_only_removed or 0) > 0
            and string.format("%s  (%d samples \226\134\146 cue file)", kit.name, #kit.results)
            or string.format("%s  (%d samples)", kit.name, #kit.results))
          if #kit.errors > 0 then
            r.ImGui_SameLine(ctx)
            r.ImGui_TextColored(ctx, c.warning, string.format("%d errors", #kit.errors))
          end
        end
        r.ImGui_EndChild(ctx)
      end
    end

    local all_errors = {}
    for _, err in ipairs(batch.errors) do all_errors[#all_errors + 1] = err end
    for _, kit in ipairs(batch.kits) do
      for _, err in ipairs(kit.errors) do all_errors[#all_errors + 1] = kit.name .. ": " .. err end
    end
    if #all_errors > 0 then
      r.ImGui_TextColored(ctx, c.danger, string.format("%d errors:", #all_errors))
      if r.ImGui_BeginChild(ctx, "##export_result_errors", 380, math.min(120, #all_errors * 20 + 8)) then
        for _, err in ipairs(all_errors) do
          r.ImGui_TextWrapped(ctx, err)
        end
        r.ImGui_EndChild(ctx)
      end
    end

    r.ImGui_Dummy(ctx, 0, 4)
    if r.CF_ShellExecute then
      if r.ImGui_Button(ctx, "Open folder##export_open_folder", 120, 0) then
        r.CF_ShellExecute(batch.kitdef.export.destination)
      end
      r.ImGui_SameLine(ctx)
    end
    if Theme.primary_button(ctx, "Close##export_close_progress", 120, 0) then
      close_requested = true
    end
  else
    if r.ImGui_Button(ctx, "Cancel##export_cancel", 120, 0) then
      close_requested = true
    end
  end

  if close_requested or not popup_open then
    app.export_batch = nil
    r.ImGui_CloseCurrentPopup(ctx)
  end
  r.ImGui_EndPopup(ctx)
end

-- Names, files and how to pick: what the Builder keeps behind its second tab.
function M.cards(app, x, y, w, h)
  local tag_bias = app.kitdef.export.tag_bias
  Form.cards(app.ctx, "export", x, y, w, h, {
    { { "export_pick", "Lean the pick", { note = tag_bias and Tags.bias_summary(tag_bias) or nil }, function() pick_card(app) end } },
    { { "export_names", "Kit names", {}, function() names_card(app) end },
      { "export_files", "Files", {}, function() files_card(app) end } },
  })
end

local function export_now(app)
  Engine.rescan_pools(app.pools, false)
  -- Rolled before the run, so the field ends up showing the seed that built
  -- the kits you have, not the one for the next press.
  if app.kitdef.seed_auto ~= false or not tonumber(app.kitdef.seed) then
    app.kitdef.seed = Rng.new_seed()
  end
  -- Remembered here rather than when the batch finishes: a cancelled run has
  -- still written the kits it got through, and that half-finished folder is
  -- exactly the one you want to go and look at.
  Dialogs.set_last_export_folder(app.kitdef.export.destination)
  app.export_batch = Engine.new_batch(app.kitdef, app.pools, app.script_path)
end

-- Readiness at a glance. A slot with no pool is silently skipped on export,
-- and finding those meant reading down the whole table.
local function standing(app)
  local c = Theme.colors
  local slots = app.kitdef.slots or {}
  local no_pool = 0
  for _, slot in ipairs(slots) do
    if not slot.pool_id or not app.pools[slot.pool_id] then no_pool = no_pool + 1 end
  end
  local dest = app.kitdef.export.destination
  if #slots == 0 then return "Add slots first.", c.warning, false end
  if not dest or dest == "" then return "Choose where to save the kits.", c.warning, false end
  local many = #slots == 1 and "1 slot" or #slots .. " slots"
  if no_pool > 0 then return string.format("%s, %d without a pool stay empty", many, no_pool), c.warning, true end
  return many .. ", all linked to a pool", c.success, true
end

M.bar_height = Form.bar_height

-- The bar at the foot of the Builder, and what opens once it is pressed.
function M.bar(app, x, y, w)
  local ctx = app.ctx
  local kitdef = app.kitdef
  local export = kitdef.export
  local status, colour, ready = standing(app)
  -- The seed lives on the kitdef rather than on the dialog, so a preset carries
  -- it: a saved Builder setup and its seed rebuild the same kits together.
  if Form.bar(ctx, x, y, w, {
    id = "export", dest_id = "##export_destination", browse_id = "export_dest_browse",
    dest = export.destination or "", hint = "Where the kits should end up",
    set_dest = function(path) export.destination = path end,
    extra_w = w < 560 and 84 or 150,
    extra = function()
      r.ImGui_SetNextItemWidth(ctx, -1)
      local n = export.kit_count or 1
      local changed, value = r.ImGui_SliderInt(ctx, "##export_kit_count", n, 1, 200, n == 1 and "%d kit" or "%d kits")
      if changed then export.kit_count = value end
      Form.tip(ctx, "How many different kits to make in one go.")
    end,
    seed = kitdef,
    seed_tip = "The same seed over the same samples builds the same kits --\n"
      .. "on any machine. A batch runs on consecutive seeds, so kit 34\n"
      .. "of seed 84213 is simply seed 84246 on its own.",
    auto_tip = "On: different kits every export, with the seed left here afterwards.\n"
      .. "Off: the same kits every export, until you change the seed.",
    pack = Engine.pack_fingerprint(app.pools),
    pack_tip = "Identifies the samples in your pools. A seed only rebuilds\n"
      .. "the same kits for someone whose pools show this same code.",
    status = status, status_colour = colour,
    button = "Batch export", ready = ready,
  }) then export_now(app) end
  if app.export_batch then draw_progress_modal(app) end
end

return M
