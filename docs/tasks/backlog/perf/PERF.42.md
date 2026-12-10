---
id: "PERF.42"
kind: "perf"
status: "needs-verification"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
landed: "6b36b691cf23 2026-12-10"
stage: "shots"
branch: "perf/42-levels-at-the-memo"
stage_note: "landed 2026-12-10; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# PERF.42 — every drawn mesh has levels of detail (HLOD study, package 3)
Depends on: PERF.40. Study: docs/perf/hlod-lod-study.md.
## Goal and scope

Import levels are on for every model (generate_lods=true) and FarLevels makes levels where the kits copy meshes, yet
only 584 of 2,601 prop nodes at Bree and 527 of 994 in Fangorn have meshes with levels (scatter 1,094 of 1,966). Find
which paths draw meshes without levels (copies that skip FarLevels.with_levels(), pieces under TRIANGLES_LEAST, the
importer's early stop on Meshy meshes) and route them through it. A census line "drawn meshes over 200 triangles
without levels" as a ratchet to 0. Source models stay untouched (levels are index data only; mesh buffers are ~0.1 GB in all).

## Acceptance

- The census at 0; primitives in the map view down by the measured share; pictures at play distance unchanged.

## Validation

The study probe before and after; quick gate. No bake. Lands with PERF.41 as one code package.

## Decisions and evidence

Design calls, decided by Fable, 2026-12-09 (reading: `<storage>/perf/draw-cost-1206/poc/READING.md` section c):

- **One owner**: `ModelMeshes.leveled()` (facts row `mesh.levels`). The memo calls it in `of()`, `keep()`, `derived()` and
  `adopt()`; BarrierPreload calls it on its worker for the meshes it makes ahead, so `adopt()` finds them made. The three
  `FarLevels.with_levels()` calls in nature_kit, cave_kit and side_kit_draw are deleted; the row forbids the call anywhere
  else in src/ (known: none). `FarLevels` moved from rooms/ to render/ so the memo names it without an upward edge.
- **Never a GPU read back for levels**: the memo gives levels only where the arrays are at hand (`GpuReadback.at_hand()`:
  kept, held, or an imported file's). `with_levels()` reads no arrays of a mesh with no heavy surface (it read every
  surface before counting; a wall kit's plain box cost a read back). A copy of an imported mesh now reads its file's
  arrays (`GpuReadback.FROM`): it went to the GPU before.
- **Once**: a mesh carries the meta `far_levels` when it was examined (true: made; false: nothing won), a
  `GpuReadback.copy()` carries its source's levels, a mesh shared under two keys stays one mesh. No twin memo by source
  mesh: a maker that wants its own copy (CaveKit's open gate) gets its own.
- **A found bug, fixed at its source**: `SideKitDraw.mirrored()` copied every meta of its source, the levels' mark and
  the source's kept arrays with it, so `with_levels()` returned at once: mirrored wall kit pieces were drawn with no
  levels, and far_levels_smoke passed on the copied meta. It now makes its surfaces through `GpuReadback.add_surface()`
  and leaves the read back's metas and the mark behind; the memo gives it its own levels.
- **Hedge crowns and masses** get levels for the first time (they are memo meshes); BarrierBatch therefore sets
  `lod_bias = FarLevels.bias_of(placements)` as the other batch drawers do.
- **What has no levels** is one list with reasons, `FarLevels.WITHOUT` (`FarLevels.without(mesh)` names a mesh's):
  not_array, stand_in, blend_shapes, nothing_won, scene, built.
- **Out of this ticket, PERF.65**: models drawn as their own scene (houses, smials, ships, bridges, weapons: the row's
  `known` list of eight `KitLoad.scene()/instance()` files) and wall-course slices. Clustering a 10-50 thousand
  triangle house at first show on the main thread would bring back the long frames PERF.3 removed; it needs a worker
  and a swap.
- **The census ratchet is not in this branch**: its starting value needs a map-loading run. The census itself is
  (`FC levels` lines of tools/frame_cost_probe.gd).

## Handoff / resume

Updated: 2026-12-09
Branch: perf/42-levels-at-the-memo (the gate is not run; no `Fixes:` trailer yet)
Implemented: levels at the memo (`ModelMeshes.leveled()`), the three kit calls deleted, `FarLevels` in render/, facts row
`mesh.levels` with two forbids, `GpuReadback.at_hand()` and `FROM`, `SideKitDraw.mirrored()` fixed, BarrierBatch's
`lod_bias`, the wall slab through `ModelMeshes.derived()`, `FarLevels.WITHOUT` / `without()`, the `FC levels` census lines,
tests/model_levels_smoke.gd (fast tier, no map), docs/current/performance.md "Levels of detail for meshes".

Run on the test machine, each alone through `tools/godot_slot.sh ./run.sh --headless --script tests/<name>.gd`, no map:
model_levels_smoke (41 checks), far_levels_smoke (20), barrier_preload_smoke (286), kit_load_smoke, wall_kits_smoke,
gpu_readback_smoke, way_kit_smoke, architecture_smoke: all exit 0. `--check-only` of tools/frame_cost_probe.gd: parses.
Python: test_fact_owners, test_tiers_declared, test_folder_split and 14 convention modules: passed. gdlint on the changed
scripts: nothing new. `tools/facts.py check`: no problem.

NOT run (the lead's window):

- The gate: `tools/quick_gate.sh`, then `tools/handover_check.sh`.
- The census and the triangles in view, before (origin/main) and after (this branch), one Godot at a time, off screen:

      OUT=$(tools/store_paths.py storage)/perf/perf42
      tools/godot_slot.sh tools/headless_gpu_run.sh --gpu=auto --out=$OUT/<tree>-117089 --method=forward_plus --size=1920x1080 --timeout=1500 --done='^FC done' -- --script res://tools/frame_cost_probe.gd -- --map=$(tools/store_paths.py map) --rooms=117089 --only=base --census=40

  and the same with `--rooms=8778`. Read `FC room=.. row=base vis_prims=` (both trees) and, on this branch,
  `FC levels room=.. without=<reason> class=ALL meshes= nodes= tris=`. The census lines were never run with a map
  (the script parses); `FarLevels.without()` is covered by the smoke. origin/main prints no `FC levels` line: its
  `FC census ... with_lods=` per class is the before.
- Start time and memory against PERF.3 (levels are made where the mesh is made; newly: town kit pieces, wall-piece
  models, hedge crowns and masses, containers, door leaves, turned way models, mirrored kit pieces, wall slabs):
  `tools/perf_quick.sh --room=117089 --label=perf42-<tree>` on both trees for loading ms and RSS, and the tour's
  long frames (`kit.mesh`, `room.ways`).
- Pictures at play distance in a town and a hall with mirrored wall kit pieces (they have levels for the first time).

The measured-later ratchet: "drawn meshes over 200 triangles without levels" = the `meshes=` of
`FC levels ... without=built class=ALL` plus `without=scene class=ALL` at 117089 and 8778 from the run above. No
ratchet file is in this branch: its start is a measured number, never a guess. With the numbers, add
`tests/levels_census_ratchet.json` (falling) and its reader in the same landing, or decide that a count at two rooms is
map state and keep it as a probe line only (principle 2).

Next action: the lead runs the gate and the measuring run; then PERF.65 is built or closed by the `without=scene` number.
Blockers / unverified: none for the gate. On the bake package's tree (feat/edges-python-main) redo: cave_kit.gd
`_file_mesh()` returns `GpuReadback.copy(found) if copied else found` (the comment above FILE_KEY that names the old call
is gone there already); way_looks.gd `slab_mesh()` merges clean; facts.json merges by `tools/facts.py merge`;
tests/tiers.txt by `tools/tiers.py --write`; docs/architecture/where-things-are-decided.md by `tools/facts.py table --write`.
