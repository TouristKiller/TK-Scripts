-- Milestone 1: Folder Explosion -- the "5-click flow".
-- Fills the SAME KitDef/Pool/Slot structures as the full Kit Builder via
-- Engine.kitdef_from_explosion(); Detonate calls the SAME Engine.generate_kit().

local r = reaper
local Engine   = require("core.engine")
local Dialogs  = require("core.dialogs")
local Scanner  = require("core.scanner")
local Theme    = require("core.theme")
local Naming   = require("core.naming")
local Categories = require("core.categories")
local Bias     = require("core.bias")
local Tags     = require("core.tags")
local Rng      = require("core.rng")
local Character = require("ui.character")
local PatternPresets = require("ui.pattern_presets")
local Form = require("ui.form")
local S = require("ui.studio")
local SampleShape = require("core.sample_shape")

local M = {}

local MAX_SLOTS = 128
local DETONATE_STEPS_PER_FRAME = 3

local function trim(s)
  return (tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", ""))
end

function M.init(app)
  app.explosion = {
    source_folder = "",
    destination   = "",
    alias         = "",
    kit_name      = "",
    name_seed     = "",
    name_mode     = "variable",
    count         = 16,
    start_note    = 36,
    recursive     = true,
    shape_mode    = "all",
    stitched      = false,
    stitched_only = false,
    max_sample_seconds = 0,
    length_bias   = Bias.new_config(),
    tag_bias      = Tags.new_bias_config(),
    pattern       = "",
    -- Every detonate runs on a seed, whether or not you chose it. Rolling a new
    -- one each time is the old behaviour -- a different kit every press -- but
    -- the number is left in the field afterwards, so a kit you liked is never
    -- unrecoverable. Untick to keep the seed and rebuild the same kit.
    seed          = Rng.new_seed(),
    seed_auto     = true,
    found_files   = nil,
    result        = nil,
  }
end

local function rescan_preview(state)
  if state.source_folder == "" then
    state.found_files = nil
    state.files = nil
    state.cat_counts = nil
    state.keyword_counts = nil
    return
  end
  local pool = { folders = { state.source_folder }, recursive = state.recursive }
  local files = Scanner.scan_pool(pool)
  if state.shape_mode ~= "all" then
    local shaped = {}
    for _, path in ipairs(files) do
      if SampleShape.matches(path, state.shape_mode, Tags.get(path), true) then shaped[#shaped + 1] = path end
    end
    files = shaped
  end
  state.found_files = #files
  state.files = files
  -- Computed here rather than per frame: a seed only describes a kit together
  -- with the samples it drew from, and this is what tells two people whether
  -- they are holding the same pack.
  state.fingerprint = Rng.fingerprint(files)
  state.cat_counts = Categories.count_all(files)
  state.keyword_counts = {}
end

local function split_pattern(str)
  local out = {}
  for part in tostring(str or ""):gmatch("[^,]+") do
    local word = part:match("^%s*(.-)%s*$")
    if word ~= "" then out[#out + 1] = word end
  end
  return out
end

local function spec_count(state, spec)
  if not state.cat_counts then return nil end
  if spec.category then return state.cat_counts[spec.category] end
  if spec.keyword and spec.keyword ~= "" then
    state.keyword_counts = state.keyword_counts or {}
    local key = spec.keyword:lower()
    if state.keyword_counts[key] == nil then
      state.keyword_counts[key] = Categories.match_count(state.files, spec)
    end
    return state.keyword_counts[key]
  end
  return nil
end

-- What every run is made from. Generate only wants a name out of it, Detonate
-- adds how to pick.
local function run_options(state, more)
  local options = {
    source_folder = state.source_folder,
    shape_mode    = state.shape_mode,
    recursive     = state.recursive,
    alias         = state.alias,
    count         = state.count,
    start_note    = state.start_note,
    destination   = state.destination,
    stitched      = state.stitched,
    max_sample_seconds = state.max_sample_seconds,
    pattern       = state.pattern ~= "" and Categories.parse_pattern(state.pattern) or nil,
    name_seed     = state.name_seed,
    name_mode     = state.name_mode,
  }
  for key, value in pairs(more or {}) do options[key] = value end
  return options
end

-- ---------------------------------------------------------------------------
-- The cards
-- ---------------------------------------------------------------------------

local function samples_card(app)
  local ctx, state = app.ctx, app.explosion
  Form.field(ctx, "Folder", -91)
  local changed, value = r.ImGui_InputTextWithHint(ctx, "##expl_src", "Pick or paste a folder with samples", state.source_folder)
  if changed then state.source_folder = value; rescan_preview(state) end
  Form.tip(ctx, "A folder full of kicks, a whole sample pack -- anything you like.")
  r.ImGui_SameLine(ctx)
  if r.ImGui_Button(ctx, "Browse##expl_src_browse", 82) then
    local folder = Dialogs.browse_folder("Select source folder", state.source_folder, "source")
    if folder then state.source_folder = folder; rescan_preview(state) end
  end

  Form.field(ctx, "Use")
  local picked = Form.choice(ctx, "##expl_shape", Form.SHAPES, Form.shape_at(state.shape_mode))
  if picked then state.shape_mode = Form.SHAPE_IDS[picked]; rescan_preview(state) end
  Form.flow(ctx, 140, 14)
  local sub_changed, sub_value = Form.check(ctx, "Include subfolders##expl_recursive", state.recursive)
  if sub_changed then state.recursive = sub_value; rescan_preview(state) end
  Form.flow(ctx, 66, 10)
  if Theme.ghost_button(ctx, "Rescan##expl_rescan") then rescan_preview(state) end
  Form.tip(ctx, "Looks in the folder again, after you added or removed samples there.")
end

local function pattern_words(app)
  local ctx, state = app.ctx, app.explosion
  local c = Theme.colors
  local specs, labels = Categories.parse_pattern(state.pattern)
  local words = split_pattern(state.pattern)
  if #labels == 0 then return end
  local missing = {}
  S.use(ctx)
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_ItemSpacing(), 6, 6)
  -- Under the field they come from, when there is the room.
  local under = r.ImGui_GetContentRegionAvail(ctx) > 420 and Form.LABEL or 0
  if under > 0 then r.ImGui_Indent(ctx, under) end
  for i = 1, #labels do
    local n = spec_count(state, specs[i])
    if n == 0 then missing[#missing + 1] = words[i] end
    local name = string.format("%d  %s", i, labels[i])
    local found = n and tostring(n) or ""
    local tw = S.tw("small", name)
    local w = math.ceil(20 + tw + (found ~= "" and 8 + S.tw("small", found) or 0))
    if i > 1 then Form.flow(ctx, w, 6) end
    local x, y = r.ImGui_GetCursorScreenPos(ctx)
    r.ImGui_Dummy(ctx, w, 24)
    S.rect(x, y, x + w, y + 24, c.well, 12)
    S.frame(x, y, x + w, y + 24, n == 0 and c.danger or c.border, 12)
    S.label("small", x + 10, y, 24, n == 0 and c.danger or c.text, name)
    if found ~= "" then S.label("small", x + 18 + tw, y, 24, n == 0 and c.danger or c.success, found) end
    if r.ImGui_IsItemHovered(ctx) then
      r.ImGui_SetTooltip(ctx, n == 0
        and "No matching samples in the source folder.\nThese slots will be skipped on Detonate."
        or (n and string.format("%d samples match.", n) or "Choose a folder to see how many samples match."))
    end
  end
  if #missing > 0 then
    Form.flow(ctx, 92, 6)
    if Form.small_button(ctx, "##expl_pattern_clean", string.format("Drop %d empty", #missing)) then
      local kept = {}
      for i = 1, #words do
        if spec_count(state, specs[i]) ~= 0 then kept[#kept + 1] = words[i] end
      end
      state.pattern = table.concat(kept, ", ")
    end
    Form.tip(ctx, "Removes: " .. table.concat(missing, ", "))
  end
  if under > 0 then r.ImGui_Unindent(ctx, under) end
  r.ImGui_PopStyleVar(ctx)
  r.ImGui_Dummy(ctx, 0, 0) -- the rows above stood closer together than the card counts on
end

local function slots_card(app)
  local ctx, state = app.ctx, app.explosion
  Form.field(ctx, "How many")
  local changed, value = r.ImGui_SliderInt(ctx, "##expl_count", state.count, 1, MAX_SLOTS, state.count == 1 and "%d slot" or "%d slots")
  if changed then state.count = value end

  local max_start = math.max(0, 127 - state.count + 1)
  Form.field(ctx, "First note")
  changed, value = r.ImGui_SliderInt(ctx, "##expl_note", state.start_note, 0, max_start, "%d")
  if changed then state.start_note = value end
  state.start_note = math.min(state.start_note, max_start)

  Form.field(ctx, "Pattern", -121)
  changed, value = r.ImGui_InputTextWithHint(ctx, "##expl_pattern", "Anything goes. Or: Kick, Snare, Hihat, Clap", state.pattern)
  if changed then state.pattern = value end
  Form.tip(ctx, "Comma-separated categories or keywords, assigned to slots in order.\nThe pattern repeats to fill all slots (4 entries x 16 slots = 4 rounds).\nEmpty = any sample. Unknown words match as 'name contains'.")
  r.ImGui_SameLine(ctx)
  if r.ImGui_Button(ctx, "+##expl_pattern_add", 30) then r.ImGui_OpenPopup(ctx, "##expl_pattern_popup") end
  Form.tip(ctx, "Append a category")
  if r.ImGui_BeginPopup(ctx, "##expl_pattern_popup") then
    for _, cat in ipairs(Categories.list) do
      local n = state.cat_counts and state.cat_counts[cat.id] or nil
      r.ImGui_BeginDisabled(ctx, n == 0)
      if r.ImGui_Selectable(ctx, (n and string.format("%s  (%d)", cat.label, n) or cat.label) .. "##pat_add_" .. cat.id) then
        state.pattern = state.pattern == "" and cat.label or (state.pattern .. ", " .. cat.label)
      end
      r.ImGui_EndDisabled(ctx)
    end
    r.ImGui_EndPopup(ctx)
  end
  r.ImGui_SameLine(ctx)
  -- Shared with the Builder; see ui/pattern_presets.lua.
  local picked = PatternPresets.button(ctx, "expl", state.pattern, state, 73)
  if picked then state.pattern = picked end
  pattern_words(app)
end

local function lean_card(app)
  local ctx, state = app.ctx, app.explosion
  state.tag_bias = state.tag_bias or Tags.new_bias_config()
  state.length_bias = state.length_bias or Bias.new_config()
  local analysed, total = Engine.tag_coverage({ source = { files = state.files or {} } })
  Character.draw(ctx, state.tag_bias, "expl", { analysed = analysed, total = total })
  Form.rule(ctx)
  Form.length(ctx, state.length_bias, "expl", state)
end

local function names_card(app)
  local ctx, state = app.ctx, app.explosion
  Form.field(ctx, "Kit name", -91)
  local changed, value = r.ImGui_InputTextWithHint(ctx, "##expl_kit_name", "Empty = a random name", state.kit_name or "")
  if changed then state.kit_name = value end
  Form.tip(ctx, "Names the folder the kit is saved in.")
  r.ImGui_SameLine(ctx)
  if r.ImGui_Button(ctx, "Generate##expl_name_generate", 82) then
    local kitdef, pools = Engine.kitdef_from_explosion(run_options(state))
    state.kit_name = Engine.suggest_kit_name(kitdef, pools, app.script_path, state.name_seed)
  end
  Form.tip(ctx, "Fills in a made-up kit name.\nWith a start word it builds around that word.")

  Form.field(ctx, "Start word", 110)
  changed, value = r.ImGui_InputTextWithHint(ctx, "##expl_name_seed", "Optional", state.name_seed or "")
  if changed then state.name_seed = trim(value) end
  Form.tip(ctx, "The word a made-up name is built around.")
  r.ImGui_SameLine(ctx, 0, 14)
  Form.text(ctx, "Words")
  r.ImGui_SameLine(ctx)
  r.ImGui_SetNextItemWidth(ctx, -1)
  Form.name_mode(ctx, state, "expl")

  Form.field(ctx, "In filename")
  changed, value = r.ImGui_InputTextWithHint(ctx, "##expl_alias", "Optional, e.g. Kick", state.alias)
  if changed then state.alias = value end
  Form.tip(ctx, "Added to every copied sample's filename.\nThe kit name above names the folder.")

  Form.field(ctx, "Also make")
  Form.stitched(ctx, state, "stitched", "expl")
end

-- ---------------------------------------------------------------------------
-- The page
-- ---------------------------------------------------------------------------

local function detonate(app)
  local state = app.explosion
  -- Rolled before the run, not after, so the field shows the seed that built
  -- the kit you are looking at rather than the one for the next press.
  if state.seed_auto ~= false or not tonumber(state.seed) then
    state.seed = Rng.new_seed()
  end
  local name = trim(state.kit_name)
  local kitdef, pools = Engine.kitdef_from_explosion(run_options(state, {
    stitched_only = state.stitched_only,
    name_prefix   = name ~= "" and name or nil,
    length_bias   = state.length_bias,
    tag_bias      = state.tag_bias,
    seed          = math.floor(tonumber(state.seed) or 0),
  }))
  Engine.rescan_pools(pools, true)
  Dialogs.set_last_export_folder(state.destination)
  state.batch = Engine.new_batch(kitdef, pools, app.script_path)
end

-- What Detonate is going to do, or what it still needs.
local function standing(state)
  if state.source_folder == "" then return "Choose a folder with samples first.", false end
  if state.destination == "" then return "Choose where to save the kit.", false end
  if state.found_files == 0 then return "No samples in that folder.", true end
  return string.format("%d slot%s from %d samples", state.count, state.count == 1 and "" or "s", state.found_files or 0), true
end

function M.draw(app, x, y, w, h)
  local ctx = app.ctx
  local state = app.explosion
  local c = Theme.colors

  if state.source_folder ~= "" and state.found_files == nil then rescan_preview(state) end

  local found = state.found_files
  local last = math.min(127, state.start_note + state.count - 1)
  local samples = { "expl_samples", "Samples", {
    note = found and string.format("%d found", found) or "Choose a folder to start",
    note_colour = found and (found > 0 and c.success or c.warning) or nil,
  }, function() samples_card(app) end }
  local slots = { "expl_slots", "Slots", {
    note = string.format("%s to %s", Naming.note_name(state.start_note), Naming.note_name(last)),
  }, function() slots_card(app) end }
  local lean = { "expl_lean", "Lean the pick", {
    note = Character.summary(state.tag_bias),
  }, function() lean_card(app) end }
  local names = { "expl_names", "Names and files", {}, function() names_card(app) end }

  local bar = Form.bar_height(w)
  Form.cards(ctx, "expl", x, y, w, h - bar - Form.GAP, { { samples, slots }, { lean, names } })

  local status, ready = standing(state)
  if Form.bar(ctx, x, y + h - bar, w, {
    id = "expl", dest_id = "##expl_dst", browse_id = "expl_dst_browse",
    dest = state.destination, hint = "Where the kit should end up",
    set_dest = function(path) state.destination = path end,
    seed = state,
    seed_tip = "The same seed over the same samples builds the same kit --\n"
      .. "on any machine, so a kit can be shared as a number\ninstead of as files.",
    auto_tip = "On: a different kit every press, and the seed it used is left\n"
      .. "here afterwards -- so a kit you liked can always be rebuilt.\n"
      .. "Off: the same kit every press, until you change the seed.",
    pack = state.fingerprint,
    pack_tip = "Identifies the samples this seed will draw from: how many\n"
      .. "there are, and their names. A seed only rebuilds the same kit\n"
      .. "for someone whose pack shows this same code.",
    status = status, status_colour = not ready and c.warning or nil,
    button = "Detonate", ready = ready,
  }) then detonate(app) end

  if state.batch then
    local batch = state.batch
    if not r.ImGui_IsPopupOpen(ctx, "Detonating###expl_progress") then
      r.ImGui_OpenPopup(ctx, "Detonating###expl_progress")
    end
    if r.ImGui_BeginPopupModal(ctx, "Detonating###expl_progress", nil, r.ImGui_WindowFlags_AlwaysAutoResize()) then
      for _ = 1, DETONATE_STEPS_PER_FRAME do
        if batch.done then break end
        local reading = batch.prefetch ~= nil
        batch:step()
        if reading then break end   -- (that takes its time by itself)
      end

      local pf = batch.prefetch
      if pf then
        r.ImGui_ProgressBar(ctx, pf.total > 0 and (pf.index / pf.total) or 0, 340, 0, string.format("Analyzing sample lengths  %d / %d", pf.index, pf.total))
        r.ImGui_Dummy(ctx, 0, 2)
        if Theme.ghost_button(ctx, "Cancel##expl_progress_cancel") then
          state.batch = nil
          r.ImGui_CloseCurrentPopup(ctx)
        end
      else
        r.ImGui_ProgressBar(ctx, 1, 340, 0, "Building kit...")
      end

      if state.batch and batch.done then
        state.batch = nil
        state.result = batch.kits[1] or {
          name = (trim(state.kit_name) ~= "") and trim(state.kit_name) or "Kit",
          dest = state.destination,
          results = {},
          errors = batch.errors,
        }
        r.ImGui_CloseCurrentPopup(ctx)
      end
      r.ImGui_EndPopup(ctx)
    end
  end

  -- Result popup (modal): opens after Detonate, stays until closed
  if state.result then
    if not r.ImGui_IsPopupOpen(ctx, "Kit exported###expl_result") then
      r.ImGui_OpenPopup(ctx, "Kit exported###expl_result")
    end
    local visible, popup_open = r.ImGui_BeginPopupModal(ctx, "Kit exported###expl_result", true, r.ImGui_WindowFlags_AlwaysAutoResize())
    if visible then
      local res = state.result
      Theme.section(ctx, res.name)
      Theme.label(ctx, res.dest)
      r.ImGui_Dummy(ctx, 0, 2)
      r.ImGui_TextColored(ctx, c.success, string.format("%d samples copied", #res.results))
      -- The recipe, next to the result: this number and the same samples
      -- rebuild this exact kit, here or on anyone else's machine.
      if res.seed then
        local recipe = "Seed " .. tostring(res.seed)
        if state.fingerprint then recipe = recipe .. "   pack " .. state.fingerprint end
        r.ImGui_Text(ctx, recipe)
        r.ImGui_SameLine(ctx)
        if Theme.ghost_button(ctx, "Copy##expl_result_seed", 56, 0) then
          if r.ImGui_SetClipboardText then r.ImGui_SetClipboardText(ctx, recipe) end
        end
        if r.ImGui_IsItemHovered(ctx) then
          r.ImGui_SetTooltip(ctx, "Copy the recipe. Someone whose pack shows the same\ncode can rebuild this exact kit from the seed.")
        end
      end
      if res.stitched then
        local stitched_name = res.stitched:match("([^/\\]+)$") or res.stitched
        r.ImGui_Text(ctx, "Stitched: " .. stitched_name)
      end
      -- Said out loud, because deleting files is not something to leave to be
      -- discovered: the option is a checkbox two rows up on a page you may not
      -- have looked at since last week.
      if (res.stitched_only_removed or 0) > 0 then
        r.ImGui_TextColored(ctx, c.text_dim, string.format(
          "Cue file only: %d one-shot%s removed, the stitched WAV and its cues kept.",
          res.stitched_only_removed, res.stitched_only_removed == 1 and "" or "s"))
      end
      if #res.errors > 0 then
        r.ImGui_TextColored(ctx, c.danger, string.format("%d errors:", #res.errors))
        if r.ImGui_BeginChild(ctx, "##expl_result_errors", 420, math.min(150, #res.errors * 20 + 8)) then
          for _, err in ipairs(res.errors) do
            r.ImGui_TextWrapped(ctx, err)
          end
          r.ImGui_EndChild(ctx)
        end
      end
      r.ImGui_Dummy(ctx, 0, 4)
      if r.CF_ShellExecute then
        if r.ImGui_Button(ctx, "Open folder##expl_open_folder", 120, 0) then
          r.CF_ShellExecute(res.dest)
        end
        r.ImGui_SameLine(ctx)
      end
      if Theme.primary_button(ctx, "Close##expl_result_close", 120, 0) or not popup_open then
        state.result = nil
        r.ImGui_CloseCurrentPopup(ctx)
      end
      r.ImGui_EndPopup(ctx)
    end
  end
end

return M
