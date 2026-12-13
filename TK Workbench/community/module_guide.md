# Making a module for TK Workbench

**Experimental, module API 1. Anything in here can still change.**

A module is one Lua file. Workbench gives it a panel, the user's colours and scale, and a place to keep its settings. You write what goes in the panel, with REAPER's own API and ReaImGui.

You need to know some Lua and ReaImGui, the library that draws the buttons, sliders and text. Any text editor will do, and no other tools are needed.

- **You have made a ReaImGui script before:** you know almost everything already.
- **You have not:** there are two ways.
  - Learn the basics first. Start from the example and change it step by step. `ReaImGui_Demo.lua`, which ReaPack installs along with ReaImGui, shows every widget together with its code.
  - Let an AI assistant help. Give it this guide and the example script, and describe the module you want. Test the result yourself before you share it, and read what it does to your project.

## Start

1. In Workbench, open Preferences > Modules > **Made by users** and click **Open folder**. That is `Scripts/TK Workbench Modules/` in REAPER's resource folder.
2. Click **Guide and example**, and copy `Track Namer (example).lua` from there to the first folder under a new name and change the tags at the top: id, name, author, version, icon and about.
3. Click **Rescan** and switch your module on.
4. After each change to the file, click **Reload**. Workbench does not need a restart.

## The smallest module

```lua
-- @description Hello
-- @author Your name
-- @version 1.0
-- @workbench_id yourname.hello
-- @workbench_api 1

local r = reaper
local M = {}

function M.draw(wb)
  r.ImGui_Text(wb.ctx, "Hello from my own module")
end

return M
```

## The header

These tags must be in the first 60 lines, each on a line of its own.

| Tag | |
|---|---|
| `@workbench_id` | Required. `yourname.module`: letters, digits, `_` and `-`. Never change it later, the user's settings are stored under it. |
| `@workbench_api` | The API version you wrote it for. Now `1`. |
| `@description`, `@author`, `@version` | Name, maker and version. The same tags ReaPack uses. |
| `@workbench_title` | Optional, if the name in Workbench should differ from `@description`. |
| `@workbench_about` | Optional, one line, shown as a tooltip. |
| `@workbench_icon` | Optional, up to 3 letters for the tile. |

## What the file returns

A table. Only `draw` is required.

| | |
|---|---|
| `draw(wb)` | Every frame, while the module is on screen. |
| `update(wb)` | Every frame while the module is on, also when it is not on screen. Keep it light. |
| `init(wb)` | Once, when the module starts, after its settings are read. |
| `shutdown(wb)` | Once for every start: when the module is switched off or reloaded, when Workbench closes, and also right after an error. Put back here what you changed in REAPER. |
| `defaults` | A table with the settings a new user starts with. A key you add later reaches existing users too. |

Each frame `update` runs first, then `draw`. **Try again** and **Reload** read the file again and start from scratch, so variables in your file are empty again.

A module that does something in the background keeps its state in variables of its own, does the work in `update`, and only shows it in `draw`:

```lua
local ends_at -- nil: not running

function M.update(wb)
  if ends_at and reaper.time_precise() >= ends_at then
    ends_at = nil
    wb.status("Time is up")
  end
end

function M.draw(wb)
  if reaper.ImGui_Button(wb.ctx, ends_at and "Stop" or "Start 5 minutes", -1) then
    ends_at = not ends_at and reaper.time_precise() + 300 or nil
  end
  if ends_at then
    reaper.ImGui_Text(wb.ctx, math.ceil(ends_at - reaper.time_precise()) .. " seconds left")
  end
end
```

## What `wb` offers

| | |
|---|---|
| `wb.ctx` | The ReaImGui context. Read it every time; it can be replaced, so do not keep it in a variable outside your functions. The same goes for images and fonts made with it. |
| `wb.colors` | The user's theme: `text`, `text_dim`, `accent`, `accent_soft`, `warning`, `danger`, `window_bg`, `child_bg`, `popup_bg`, `frame_bg`, `frame_hover`, `header`, `header_hover`, `separator`, `border`, `badge_text` (text on an `accent` background). Numbers as ReaImGui wants them, `0xRRGGBBAA`. Read only. Widgets already have these colours; you need them only for your own drawing. |
| `wb.px(n)` | A size in pixels that follows the user's UI scale. |
| `wb.width()`, `wb.height()` | The room left in the panel. |
| `wb.fit(text, width)` | The text, cut short with `...` if it is too wide. Without `width`: the room left on the line. |
| `wb.columns(min_width, most)` | How many columns fit side by side, `most` at the most (may be left out), and how wide each is. The space between them is already taken off. |
| `wb.same_line(next)` | Like `ImGui_SameLine`, but only if the next widget fits. `next` is its width, or the label of a button. |
| `wb.settings`, `wb.save()` | Your settings. Change the table, then call `save()`; calling it every frame while a slider moves is fine, the file is written when things are quiet. Text, numbers, booleans and plain tables only. They are the same in every project. |
| `wb.track()`, `wb.tracks()`, `wb.item()` | The first selected track, all selected tracks, the first selected item. |
| `wb.undo(label, fn)` | Runs `fn` as one undo step. For changes to the project, not for things like playback or the selection of a tab. |
| `wb.status(text)` | Writes in Workbench's status line. It stays until something else is written there. |
| `wb.folder`, `wb.id`, `wb.api_version` | Where your file is, your id, the API of this Workbench. |

`width`, `height`, `fit`, `columns` and `same_line` only make sense in `draw`, like everything that draws. The rest works in all four functions.

All of REAPER's own functions are there too, as in any ReaScript. The `ImGui_` functions are those of ReaImGui 0.10, and you can look them up in REAPER under Help > ReaScript documentation, or in `Data/reaper_imgui_doc.html` in REAPER's resource folder. Older examples on the internet may have other arguments.

For larger text you do not need a font of your own:

```lua
r.ImGui_PushFont(ctx, nil, wb.px(28))
r.ImGui_Text(ctx, "120%")
r.ImGui_PopFont(ctx)
```

## Fit a narrow panel

Workbench is mostly docked at the left or right of REAPER. At its narrowest `wb.width()` gives 240 pixels (at UI scale 100%). In split view side by side it is 190 at Workbench's normal width, and less if the user makes it narrower. So **make sure your module is usable at 240 pixels, and check that nothing breaks at 190**. A panel scrolls up and down by itself, but not sideways: what does not fit is cut off.

- Give a field or a button the full width with `-1`: `r.ImGui_SetNextItemWidth(ctx, -1)`.
- Labels at the right of a field take room. Put them above it, or in the field itself.
- Use `ImGui_TextWrapped` for sentences and `wb.fit` for names.
- Let buttons move to the next line:

```lua
r.ImGui_Button(ctx, "Rename")
wb.same_line("Undo last")
r.ImGui_Button(ctx, "Undo last")
```

- Or divide them over as many columns as fit:

```lua
local count, width = wb.columns(wb.px(90))
for index, name in ipairs(names) do
  if (index - 1) % count > 0 then r.ImGui_SameLine(ctx) end
  r.ImGui_Button(ctx, name .. "##" .. index, width)
end
```

Drag Workbench narrow before you share the module, and try UI scale 150% once.

## Turn an existing script into a module

With a ReaImGui script most of the code can stay as it is:

| In your script | In a module |
|---|---|
| `ImGui_CreateContext` | Leave it out, use `wb.ctx`. |
| `ImGui_Begin`, `ImGui_End` and the window size | Leave them out. The panel is already there. |
| `reaper.defer(loop)` | Leave it out. What draws goes in `draw(wb)`, what has to go on in the background in `update(wb)`. |
| `reaper.atexit` | `shutdown(wb)` |
| Settings with `SetExtState` or a file of your own | Can stay, but `wb.settings` is less work. |
| Your own theme colours and fonts | Leave them out where you can. The module then follows the user's theme and scale. |
| A wide window | Has to fit a narrow panel, see above. Usually this is most of the work. |

Popups and extra windows still work. A script that draws with `gfx` needs its screen rewritten in ReaImGui; the part that does the actual work in REAPER can stay.

## Rules

- `reaper.defer`, `reaper.atexit` and `ImGui_CreateContext` are switched off in a module. Workbench calls you; use `update` and `shutdown`.
- `require "name"` and `dofile` load files from your own folder. `require "imgui" "0.10"` works as well, if you prefer that way of writing. Workbench's own files are out of reach on purpose: they change without notice, `wb` does not.
- Close everything you open: every `PushStyleColor` its `Pop`, every `BeginTable` its `EndTable`. In ReaImGui `EndChild`, `EndTable` and `EndPopup` are only called when their `Begin` returned true. Workbench checks this and tells you what was left open.
- Give widgets unique labels: `"Delete##" .. index`. They only have to be unique within your module.
- Give sliders `r.ImGui_SliderFlags_AlwaysClamp()`. Otherwise a user can type any number with Ctrl+click, and it is saved as well.

If your module fails, Workbench stops it and shows the error in its panel, with **Try again** and **Reset its settings**. The rest of Workbench keeps running.

Workbench also checks the arguments of ImGui functions. One mistake is easily made: a function that returns several values, used as the last argument, passes all of them on. Put it in an extra pair of brackets: `r.ImGui_SetNextItemWidth(ctx, (r.ImGui_CalcTextSize(ctx, text)))`.

A few errors that ImGui only finds itself cannot be caught. REAPER then shows its own error window and closes Workbench. Start Workbench again: it keeps your module stopped until you press **Try again**.

Errors are also written to `workbench_errors.txt` in the TK Workbench folder.

## Sharing

Post the file on the REAPER forum. People put it in their `Scripts/TK Workbench Modules/` folder, click **Rescan** and switch it on. For a new version they replace the file and click **Reload**; their settings stay. So raise `@version`, and say in your post what changed.

Mention what your module needs (SWS, js_ReaScriptAPI) and on which systems you tested it.

Do you have a ReaPack repository already? Then you can publish it there too, in a category folder called `TK Workbench Modules`; Workbench also looks in `Scripts/<your repository>/TK Workbench Modules/`. Leave out `@noindex` then, ReaPack skips a file that has it.

People should only switch on modules from someone they trust: a module can do anything a ReaScript can.
