# Tests

```bash
python tests/run_all.py
```

Prints a summary and exits non-zero if anything fails.

**REAPER is not involved.** Each suite stubs the handful of REAPER functions it
needs, so this runs with REAPER closed and never reads or writes your samples.
The exceptions are `test_stale.lua`, `test_tagsave.lua` and `test_lengths.lua`,
which write a few dummy files to a folder under `%TEMP%`.

## Setup, once

Python plus [lupa](https://pypi.org/project/lupa/), which supplies the Lua
interpreter:

```bash
pip install lupa
```

## What runs

| | |
|---|---|
| `syntax_check.py` | Compiles every `.lua` in the project. |
| `forward_refs.py` | Finds calls to a `local function` defined further down. |
| `test_analyzer.lua` | The DSP, against synthetic one-shots: attack, decay, spectrum, tonality, stereo width. |
| `test_zoom.lua` | Size of text and buttons: what is multiplied and divided, and that every ReaImGui function in use is accounted for. |
| `test_naming.lua` | Note names and export filenames. |
| `test_tagfilter.lua` | Tag filtering and the faceted counts; the SOURCE keyword rules. |
| `test_uidata.lua` | What the tags panel reads; the tone axis spread and the tonality boundaries. |
| `test_heatmap.lua` | Grid placement, the cell walk, cell↔pad mapping, projecting a kit. |
| `test_charbias.lua` | Character bias: that it weights and never excludes, and the focus curve. |
| `test_patternslots.lua` | "From pattern": parsing, and matching a word to a pool alias. |
| `test_pools.lua` | Pool id allocation after loading a preset. |
| `test_fixedpool.lua` | A heatmap-cell pool keeping its files through a scan and a preset round-trip. |
| `test_channels.lua` | The MONO/STEREO filter axis reaching the filter, the counts and the popup. |
| `test_seed.lua` | Seeded generation: reproducibility, the frozen sequence, and that neighbouring seeds are unrelated. |
| `test_groovescan.lua` | Finding groove files: subfolders and their names, depth, built-ins, and that the extension is kept rather than assumed. |
| `test_groove.lua` | Reading a groove out of a real MIDI file: swing, pushes, running status, refusals. |
| `test_gmemmap.lua` | That the shared-memory map in core/seq/engine.lua and the JSFX engine still agree. |
| `test_transport.lua` | The beat that plays on while the sequencer is off screen, and that every name the sequencer files take from each other exists. |
| `test_longpattern.lua` | Patterns of one to four bars, fills, When, and which step a recorded hit lands on. |
| `test_groovesched.lua` | A model of the engine's groove scheduling, against block boundaries and buffer sizes. |
| `test_slice.lua` | Slicing a loop across pads: seams, bar counts, truncation and the nudge limits. |
| `test_rs5kparams.lua` | Finding RS5K parameters by name against its real list, including the two that collide. |
| `test_undo.lua` | The Builder undo: snapshots that do not share tables, and restores that keep references. |
| `test_wavcues.lua` | Reading cue points out of a WAV, and slicing on them instead of evenly. |
| `test_sliceexport.lua` | Writing a trimmed pad out as its own WAV: frame alignment, headers kept, and what it refuses. |
| `test_sortlist.lua` | Ordering the sample list: numbered names, unmeasured lengths, a stable order, and that the scan order survives. |
| `test_subfolders.lua` | Adding a folder's subfolders as collections: audio counted through the subtree, non-pack folders skipped, and a second run offering only what is new. |
| `test_colgroups.lua` | Grouping collections: one heading however it is spelled, pinned staying on top, and Move Up acting on what is on screen. |
| `test_peaks.lua` | Transient detection: hits found once each, level independence, and that a steady tone is not sliced. |
| `test_lengths.lua` | How long a sample is: from the start of a plain WAV, from REAPER for the rest, and kept while the measuring goes on. |
| `test_tagsave.lua` | How measurements are kept: new ones added to the file, the last one counting, and reading it in pieces. |
| `test_stale.lua` | Detecting an edited sample, and that a cache without the stamp still loads. |
| `test_catfolder.lua` | Which name a category filter reads: the file first, the folder only when the file names nothing, and plural folders. |
| `test_copies.lua` | A copy of a kit in a container: which sampler is which pad, its names and its sound, once REAPER gave them all new GUIDs. |
| `test_cueonly.lua` | "Cue file only": that it removes exactly what the stitcher took in, and nothing it skipped. |
| `test_lane.lua` | What a lane resolves to, and that a container address moves when the FX chain around it does. |
| `test_rack.lua` | Finding the rack you are pointing at: the folder walk at any nesting depth, and a container found by GUID rather than by index. |
| `test_padnames.lua` | Pad names in a container rack: a name you typed survives the next sample, one nobody touched follows it. |
| `test_slotprefix.lua` | Taking a slot number off a name before Save kit adds a fresh one, without eating the 808 in 808_kick. |
| `test_buildcontainer.lua` | Building a container rack, and that it refuses when a pad lands on the track instead of inside the container. |

## Why these two extra checks

A Lua syntax error only surfaces when the offending screen is drawn, which in a
UI script can be days later.

The forward-reference check exists because Lua resolves a `local function` used
above its definition as a **global** — nil at run time, "attempt to call a nil
value", and the file compiles cleanly. It has caught that here more than once.

## Writing another

Copy the shape of an existing one:

```lua
local KIT = assert(TEST_DIR, "run these through tests/run_all.py") .. "/../"
package.path = KIT .. "?.lua;" .. package.path
reaper = { --[[ only what the code under test calls ]] }

local fail = 0
local function check(label, ok, got)
  if not ok then fail = fail + 1 print("FAIL: " .. label .. "  (got " .. tostring(got) .. ")") end
end

-- ... checks ...

print(fail == 0 and "ALL CHECKS PASSED" or (fail .. " CHECK(S) FAILED"))
TEST_FAILED = fail   -- the runner reads this; printing alone is not enough
```

`TEST_DIR` is set by the runner, so nothing has a path baked into it.

To stub the analyser rather than feed it audio, replace the one function:

```lua
local Analyzer = require("core.analyzer")
Analyzer.analyze = function(path) return my_metrics[path] end
local Tags = require("core.tags")   -- picks up the replacement
```

## Worth knowing

Say what the failure would cost, not what the code does — a check named
*"a kit stuck in one corner projects into one cell"* explains itself when it
goes red two years from now; *"test project 3"* does not.

## The window itself

`tests/window` opens the real main window on a stand-in for REAPER and
ReaImGui. It is not part of `run_all.py`: it needs a `lua` on the path, the
ReaImGui Python bindings ReaPack installs, and Python with Pillow and fontTools.

```bash
bash tests/window/run.sh clicks.lua                       # presses every button, checks what happened
bash tests/window/run.sh big_folder.lua tracks            # six thousand samples coming in while the window goes on (also: one)
BIG=1 bash tests/window/run.sh fuzz.lua 1 1280 900 400 browser  # random clicks in a folder that is still being read
bash tests/window/run.sh fuzz.lua 1 1280 900 1500         # random clicks: seed, width, height, how many
bash tests/window/run.sh clicks_engine.lua tracks         # the same for a kit on the drum engine, or: one
bash tests/window/run.sh audition.lua tracks              # trying samples on a pad, sounds like, the level (also: one, rs5k)
bash tests/window/run.sh slicer.lua tracks                # the slicer: its place, cuts by hand, onto the pads
bash tests/window/run.sh clicks_extras.lua tracks         # bars, When, fills, humanize, recording, resampling
bash tests/window/run.sh library.lua tracks               # the pads beside the Library
bash tests/window/run.sh envelope.lua tracks              # the envelope over the sample (also: one, rs5k)
python tests/window/scale.py                              # the window at 75% to 200% against the window at 100%
bash tests/window/run.sh scale_pick.lua                   # choosing a size: the window grows along and comes back
TK_SCALE=150 bash tests/window/run.sh moves.lua one       # any of them with everything at another size
bash tests/window/run.sh lists.lua one 1280 900          # every list opens inside the window, at any size
bash tests/window/run.sh bars_outputs.lua one            # bars side by side, no steps, outputs, space (also: tracks, rs5k; and a size)
bash tests/window/run.sh follow.lua one                   # which kit is on screen, the lock, effects, hidden tracks, closing (also: tracks, rs5k; 1000 wide or more)
bash tests/window/run.sh copies.lua one                   # copies of a kit, note names, small tracks (also: tracks, rs5k)
bash tests/window/run.sh moves.lua tracks                 # moving, swapping and copying pads (also: one, rs5k)
bash tests/window/run.sh short_kit.lua                    # a kit with fewer than sixteen pads, and samples on the others
bash tests/window/run.sh make_kits.lua x 1148 805     # every control of Explosion and Builder, at a size of your choice
bash tests/window/run.sh make_shot.lua main.jsonl 1148 805 builder 2  # records those pages, filled in (page, tab)
bash tests/window/run.sh extdrag.lua tracks               # samples dragged in from TK Workbench and TK Media Browser
bash tests/window/run.sh convert.lua                      # moves an RS5k kit to the drum engine
TK_ENGINE=one bash tests/window/run.sh fuzz.lua 1 1280 900 1500  # any of them on an engine kit: tracks or one
bash tests/window/run.sh shot.lua main.jsonl 1280 900     # records a frame
python tests/window/draw.py tests/window/main.jsonl main.png 1280 900  # ... and draws it
```

It checks what ReaImGui would punish: Begin without End, leftover styles, two
items with one id, wrong arguments. It never writes to the disk. What it cannot
tell is how anything sounds, or how fast it runs inside REAPER.
