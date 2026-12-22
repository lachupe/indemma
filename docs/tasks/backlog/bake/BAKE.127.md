---
id: "BAKE.127"
kind: "bake"
status: "open"
priority: "P2"
area: "feature"
renamed_from: ["FEAT.602"]
owner: "unassigned"
---

# BAKE.127 — Draw far tiles without Godot (8f)
## Goal and scope

Step 8f (367.9 s cold) draws dirty tiles in `bake/steps/far_tiles.gd`. Replace the draw in
`bake/far/far_levels.py` with Python or a native kernel called by Python. Read land and layout pieces,
retain selective drawing and packing, and leave the binary files to the final exporter. Part of FEAT.586.

## Acceptance

- 8f starts no Godot. Compare with an independent Godot draw of the same inputs. Require identical level
  specifications and tile keys. The four `far_levels.*.bin` parts contain three levels (texel sizes 2, 8, 32),
  each with passes 0, 1 and 2.
- Pack both draws through the same mip builder and BC3 encoder. For each level and pass report the maximum
  absolute RGBA8 channel difference across every tile, mip and texel including the apron, after decoding BC3
  and cropping block padding. Each maximum must be **at most 2 out of 255** (`bake/far/far_levels_file.py`,
  `hold()` and `TOLERANCE`). Compressed bytes may differ.
- Keep the separate check that exported blobs match `far_packed.tile`. That check in
  `bake/tools/verify.py` alone cannot detect an incorrect renderer.

## Validation

Set `work` to a prepared scratch run through 8x with its matching store and the same ground pictures.

```sh
python3 -m bake.step_folders try 8f --work="$work"
```

Keep the old Godot run separate from the candidate store so the candidate draws every reference tile cold.
Run the comparison above and test that a missing tile or an over-limit channel fails.

Run the Python rule tests and quick gate. For FEAT.586 the coordinator compares a cold release with the same-input
whole-map reference, replays unchanged inputs with no recomputation, then checks a one-room edit against a clean
bake of the edit. Record which pieces changed. Timings are advisory.

## Decisions and evidence

Cold times come from [The release steps, one by one](../../../current/bake-pipeline.md#the-release-steps-one-by-one-measured-2026-12-12) (2026-12-12).

## Handoff / resume

Updated: 2026-12-13
Branch: feat/bake-602b-draw (w602b)
Implemented: the verification side only. `bake/far/far_levels_file.py` `hold_blobs()` and `worst_by_pass()` report the worst
RGBA8 channel per level and pass after BC3 decode (`hold()` reads two folders through them); tests in
`tests/test_far_levels_file.py` (class Hold) show a missing tile and a channel over `TOLERANCE` fail and a draw at the tolerance holds.
Not done, by the owner's ruling 2026-12-13: no numpy port of the draw. The LAND_BAKE shader is loaded by the game
(`src/runtime/world/land_bake.gd`) and GroundRaster is runtime code, so a Python twin would be a second owner of the land's look
(AGENTS principle 1). 8f stays a Godot step under the folder rule; its "no Godot" goal moves to a C++ core ticket.
Evidence: the bake build's active shader is about 5030 lines after includes and defines (Forward+, GROUND_SURFACE and
MOUNTAIN_SURFACE on), with 159 texture reads and 30 derivative calls.
Validation: `python3 -m pytest -q tests/test_far_levels_file.py tests/test_far_levels.py` on the test machine, 39 passed.

Updated: 2026-12-13 (w8fdirty, branch feat/bake-8f-real-changes; ADR 0350)
Implemented: 8f redraws only tiles whose shader-ready inputs changed. Step 8g (`bake/far/far_rasters.py`, `bake/steps/far_rasters.gd`)
stores GroundRaster's grounds, roads, offsets, mask chain and the cover cells as pieces; 8f binds them and its planner keys every tile
by the exact bytes of each bound texture in that texture's footprint (from the LAND_BAKE reads), its field picture and the uniforms.
No plate cuts, water mapping, fine heights, water rasters or world.json denylist. A store drawn on two drivers is drawn again whole.
`python3 -m bake.far.far_levels --plan --in=DIR` lists the tiles to draw with every changed part and room. `--from` keeps reuse
records, `--cold` forgets them. code_ran: a module's main guard is no import time (the draw's code set no longer holds the packer).
Measured on the test machine (store copy of sf-time, 678 tiles), one room (100) given another terrain kind and tint: before 3 tiles
(window rows), after 3 tiles (window fields.grounds), 8g 4 s, plan 11 s, 8f 34 s with 19.3 s drawing. A cosmetic world.json field:
before 678 tiles (ctx spec.world), after 0. 30 random skipped tiles drawn cold again: 30 of 30 byte-equal.
Open: the footprint table follows the shader's reads today; a shader edit makes every tile cold and must keep it true.

Updated: 2026-12-13 (w8fd, branch fix/bake-8f-driver; review feat-bake-8f-real-changes HOLD)
Implemented: the GPU driver is asked of the harness once before planning (`GodotDraw.driver()`, a zero-tile run of
`bake/steps/far_tiles.gd`) and is the ctx part `driver` of every tile, so another driver plans every tile dirty and `--plan` shows it.
A draw whose harness names another driver than planned keeps none of its tiles; a harness that fails raises even when it wrote every
tile. The `far_levels.drawn_by` kind, the mixed-store pass and the second stale draw are gone (every kept tile was drawn on the
recorded ctx driver). A machine with `FAR_TILES=off` can not name its driver and refuses before planning. `CoverCells.of` returns no
layers for a cover of the wrong size or format (`CoverCells.misfit` says why), so 8g's existing empty check stops on it.
Measured on the test machine (store copy of stepfolders, 678 tiles): 8g 4 s; 8f cold 439 s (330 s drawing); warm plan 0 tiles,
13 s with the driver probe; the store's recorded driver faked: plan 678 of 678 (ctx driver).
Open: the review's SHOULD 5 (key the mip bytes the shader samples, not the base texels: over-draw only, never a missed change) and
SHOULD 6 (a shader-read reference independent of `reaches()` for the fake draw) are not done.

## Branch review 2026-12-16

Branch origin/fix/bake-8f-driver (reviewed 2026-12-16): (8f far tiles) the GPU driver key = vendor + adapter + driver name/release + API (OS.get_video_adapter_driver_info), an unknown driver is an error; step_folders gets a `Code.machine` machine fact that makes a step stale when it changes; tests for far_levels, step_folders and recipe. Main's far_tiles.gd:26 still keys adapter name + API only and has no machine_fact in bake/. Left: re-apply by hand on the current step_folders (far_tiles.gd 8 lines, a machine-fact check in the stale test, far_levels 4 lines, 3 tests; conflicts in bake/step_folders.py and tests/test_bake_recipe.py), the review's optional SHOULD 5/6; the keys change, so the 8f far tiles rebake once: batch it with a bake.

## Measured 2026-12-21: the drawing is not the slow part

The log line this ticket starts from counts Python time as drawing. In a cold run of 678 tiles (rt030) Godot and the card took 16.3 of 405 s; 352 s went into the plant cover, worked out in Python on one core before Godot starts. Over a week of 46 runs Godot had 11.5 of 244 minutes. PERF.174 takes the plant cover and the log line. What is left for this ticket is the Godot start, about 12 s a run: decide whether that is still worth it.
