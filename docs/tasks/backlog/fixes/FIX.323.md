---
id: "FIX.323"
kind: "fix"
status: "done"
priority: "P1"
area: "bake"
legacy_id: "FIX.323"
owner: "unassigned"
closed: "2026-10-31"
---

# FIX.323 — BAKE.3 One WorldFolder reader-writer: step 1, the reader (bake/world_io.py) and a release's found pass 2 leaves its bake fresh
## Goal and scope

Draft BAKE.3 of the 2026-10-28 review (umbrella FEAT.133; `mume3d-knowledge/proposals/review-2026-10-28/bake/tickets.md`):
`data/world` has no owner per file; many tools decode, patch and rewrite the same files with their own code. The draft says
"land the reader (`WorldFolder`, EQUAL) before the writer (byte change)", and no landing mixes the two, so it lands in steps:

1. **This step: the reader**, and the coordinator's fix of 2026-10-29: after a release's found pass 2, `world_bake.py --status` /
   `bake/manifest.py status` called data/world stale on `data/overlays/found.json`.
2. The writer, in two landings (EQUAL first, the byte change after):
   - **2a (landed with this record's second branch, EQUAL)**: the planes stage's passes after the tiles (massifs, word cliffs,
     the join, contract, face kinds, the side facts' heights) read and write the world through one held
     `WorldFolder(world, held=True)` and `folder.flush()` writes each file once at the end; `WorldFolder.put_fine()` is the one
     writer of the grid (height_fine.bin by `fineio.encode_fine()`, height.bin derived, world.json's ranges and the file's
     sha256); the inline zstd writers of massifs, word_cliffs and the join, contract's height.bin and stage_bisect's deflate
     writer go. heights.json has one final writer: the stage's flush (BAKE.5 adds its verdicts before it).
   - **2b (byte change)**: paint after planes (contract()'s paint revert and the corridors.bin patch go) and
     `bake/water_model.py` (reach joining, `step_kind(drop)`, `is_fall()`, the water write).
3. `bake.json` input only (`artifacts`, `record_artifact()` go; the sums in manifest.json), `readings_sides.json` with the outputs,
   `timing` out of the committed JSON. A byte change of bake.json and world/surface JSON.

Step 1:
- `bake/world_io.py`: `WorldFolder(path)` (lazy `meta`, `box`, `fine`, `coarse`, `runs`, `wet`, `labels`, `raster()`,
  `json()`) and the functions under it (`inflate`, `read_raster`, `read_coarse`, `read_fine_grid`, `read_runs`, `runs_mask`,
  `runs_labels`, the runs vectorised with `np.repeat`). The hand decoders go from bake/verify (7), pits, face_kinds,
  landmarks (2), held_over_drops, snapshots (2), settle, hand, straight_faces, shape_checks (4, and its `read_deflated`),
  planes_faces_stage (5), planes_faces' sea mask, word_cliffs (3), massifs (2), water_spikes, see_through (its zstandard
  and raw-deflate fallbacks), updown_steps, readings_sides, relief_read, relief_show, side_kinds, sea_mask.
  Left: the writers (step 2), planes_faces' in-memory `world_raw()` (the kept world, step 2), the two study scripts
  (block_texts_study.py, one_place/land_diff.py), bake/selfcheck's round trip of fineio itself.
- found.json is summed by what the bake reads of it: `bake/spaces.py found_read()` (the `bake` section and the header's
  map sha256, rules and layers but `land`), used by both `found_bake()` and `manifest.input_sums()` (PART_SUMS). Found pass 2,
  the recipe's last step, writes only the header's `made` and `layers.land` (seen on release 2026-10-29b: 41983879d's
  found.json against 014d93910's), so the bake stays fresh after it; a change of the `bake` section is still stale.
  world.json's `found.layers` no longer records `land` (the land stamp of the previous bake, which the bake never used).

## Acceptance

- `tests/test_world_io.py`: `runs_mask`/`runs_labels` equal the readers' loops (rows off the grid, runs cut at the east
  edge, a reach code); a folder reads back what was written; no tool but world_io/fineio decodes with
  `frombuffer(zlib.decompress` (the study scripts aside).
- `tests/test_bake_manifest.py` `test_found_pass_2_leaves_the_bake_fresh`: the land stamp, the header's time and the placement
  answers changed leave `status()` fresh; a change of the `bake` section is `stale: data/overlays/found.json`.
- A release trial from the branch against one from origin/main: every output the same but world.json's `found.layers.land`
  and manifest.json (the code keys, the found sum's new form).

## Validation

2026-10-29: quick gate PASSED (73 Python modules; no Godot test touched). `tests.test_world_io` 3, `tests.test_bake_manifest` 12.
Identity: `release.sh --run --no-push --no-found --out=` from the branch and from origin/main 7a9e0526f
(`storage/tmp/bake-lane-a/{bake3-b96ab38,base-7a9e052}`): compare.py same for 24 of 26 files, every .bin included. The two
differences, both meant: world.json `$.found.layers.land` (8762d01d9435, the previous land's stamp, no longer recorded) and
manifest.json (`code.world`/`code.planes`: the new module and the edited readers; `inputs` found.json and `arg:found` now
`read:<key>` of found_read() instead of the file's sha256; so `key`).

## Decisions and evidence

The data/world shipped now still records found.json's whole-file sha; its status says stale on found.json until the next
release bake writes the new sum (no fallback kept: one meaning of the sum).

## Step 2a (2026-10-29)

Branch fix/bake3-step2-writer. tests/test_world_io.py `Held`: three held passes leave the disk untouched, read each other's
writes, and flush() opens each file for writing once (an audit hook), world.json naming the grid as stored; the stage's
join_tiles/contract, massifs.apply, word_cliffs.apply and face_kinds.run hold no open(..., "w") nor zstd.compress. Quick gate
PASSED (60 Python modules). Release trial against origin/main 5226be3b7 (`storage/tmp/bake-lane-a/{bake3b-2a,base-5226be3}`):
compare.py same for 25 of 26 files, every .bin byte for byte; manifest.json differs in `code.world`/`code.planes` only
(world.json, surface.json, planes_faces.json differ only in their timings).

## Step 3 (2026-10-29)

Branch fix/bake3-step3-recipe-input. bake.json is input only: `verify.record_artifact()` and its two calls in world_bake.py
go, contract() no longer rewrites bake.json, data/world/bake.json's `artifacts` block is gone (the rest byte for byte), the
Arda cache keys the whole recipe (the same key: the recipe had nothing else to strip), `manifest.release_commits()` no longer
names bake.json; `--verify` holds every output to manifest.json's sha256 instead of bake.json's paint sums. The committed
world.json carries no `timings` (the write stage logs `the clock:`). Tests: test_bake_manifest RecipeInputOnly (no tool writes
the recipe, no `artifacts`, world.json without the clock); test_bake_speedups' Arda key test without artifacts.
Left for BAKE.16: readings_sides.json to the outputs (side_facts.py and face_kinds.py read it as a bake input, and the
client's src/rooms, src/map, src/world read it from data/overlays: moving it is BAKE.16's "no bake input reads a bake output"
and lane B's src).
Validation: quick gate PASSED (69 Python modules, architecture and overlay_source smokes). Release trial
(`storage/tmp/bake-lane-a/bake3c`) against the step 2a reference `base-5226be3` (no bake code landed between but 2a, itself
EQUAL): every .bin byte for byte, compare.py same for 25 of 26 (manifest.json's code keys); world.json differs only by the
`timings` it no longer has; the trial's verify passed its new manifest check.

## Handoff / resume

Updated: 2026-10-29 CET
Commit: fix/bake3-step3-recipe-input (step 3)
Implemented: step 1 (landed 57861d39f), step 2a (landed ac2bdc8c9), step 3
Validation: quick gate, release trial (two meant differences)
Next action: land step 3; 2b (paint after planes, water_model) held for an accepted rebake
Blockers / unverified: none
Proposed TODO / changelog text: BAKE.3 step 1: one reader of a world folder (bake/world_io.py); a release's found pass 2 leaves its bake fresh

Done (2026-10-31, bake tails): Shipped: steps 1, 2a, 3 (57861d39f, ac2bdc8c9, 67b4ae502) and step 2b 7fab75677 (paint after the planes stage, bake/water_model.py); acceptance held at 2026-10-31: tests/test_world_io.py and the RecipeInputOnly tests exist.
