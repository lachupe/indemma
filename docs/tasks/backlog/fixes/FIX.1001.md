---
id: "FIX.1001"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "6b36b691cf23 2026-12-10"
stage: "shots"
branch: "fix/1001-no-readbacks"
stage_note: "landed 2026-12-10; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.1001 — GPU readbacks left after FIX.994: meshes made without a kept CPU copy, and MultiMesh buffer reads
## Goal and scope

Fable's review of FIX.994 (2026-12-08, the coordinator's copy: laptop <storage>/perf/perf-review-1208/FABLE-REVIEW.md) found two classes
of GPU readback left on the room build's path after FIX.994. The Mac tester (Radeon Pro 5300M, MoltenVK) dies on a GPU timeout around
room building, so every synchronous read of GPU data on that path counts.

- B1, meshes with no CPU copy: GpuReadback._cpu_arrays() falls through to mesh.surface_get_arrays() (a readback) for a mesh that is not a
  primitive and has no KEPT/HELD/disk/imported copy: model meshes with blend shapes, a path-less copy(), Compatibility where
  ImportedSource.renderer() is "". The arch tours count COPIES meshes=30 before FIX.994 (a702f9c41b) and meshes=50 after (28210be9f6,
  486e41e99d). Proven case: barrier_opening.gd appends WayObject.gate_mesh(), a plain SurfaceTool.commit() (way_object.gd). About 97 plain
  .commit() and 42 plain add_surface_from_arrays() sites in src against 31 through GpuReadback.made/commit/add_held/add_surface.
- B2, MultiMesh buffer reads: side_draw.gd sets piece_multi.buffer and then reads get_instance_transform(0) (the value is already in row 0);
  the same class in side_kit_draw.gd, prop_slots.gd, zone_dressing.gd, local_space_root.gd. The architecture ratchet's regex does not see
  get_instance_transform/color/custom_data or MultiMesh.buffer reads, lets x().get_faces() through, and does not match
  create_trimesh*/create_convex*.

Fact and owner: GpuReadback (src/runtime/core/gpu_readback.gd) owns every read of mesh data on the CPU.

## Acceptance

- Every mesh the game makes is born with its arrays kept, through one maker; the ratchet forbids plain commit() and
  add_surface_from_arrays() outside it (to 0). _cpu_arrays() fails loudly in a test build when a mesh has no CPU source.
- No MultiMesh value is read back from the GPU: the caller keeps the rows it wrote; the ratchet matches get_instance_* and buffer reads,
  x().get_faces(), create_trimesh*/create_convex*.
- A room build reads nothing back: a test asserts GpuReadback's meshes count does not grow across building rooms from a cold cache.

## Validation

gpu_readback_smoke and architecture_smoke; one tour with INDEMMA_READBACK_LOG=1 naming the meshes read, and a cold-cache run (no
user://cache/readback) printing COPIES meshes=0 on the room path. Then the Mac tester.

## Decisions and evidence

- Review risks to keep in view: the TRIANGLES cache key is vertex counts only (stale triangles if arrays change at equal sizes; no live case:
  clear_surfaces only in exit_lines.gd and maze_mist.gd); full arrays kept per mesh with no eviction; the first touch decodes in GDScript
  and writes to disk on the calling thread; mesh meta written from the BarrierPreload worker and the main thread unsynchronised.
- The review asked that the walk p99 (116.8 -> 114.2, noise) and the single-run triangles timing not be quoted as FIX.994's gains;
  dress.lay.mesh 2.94 -> 1.63 s held over repeats on arch.

Design calls, decided by Fable, 2026-12-09 (the branch fix/1001-no-readbacks, stacked on perf/42-levels-at-the-memo):

- **One maker, three declared forms** (facts row `mesh.arrays`, owner `GpuReadback`). A mesh built in code is born through
  `GpuReadback` and the call says what is kept: `made(tool, onto)` / `add_held()` hold the arrays it was made from until first
  read; `commit(tool)` / `add_surface()` keep them as given with their levels (as before); `shown(tool, onto)` / `add_shown()`
  keep none. `made()` is `SurfaceTool.commit()` with the same result (material, custom channels, a surface added onto a
  mesh), so the swap at a call site is mechanical. The two older forms were not folded into one: a reader of a `made()` mesh
  gets what the renderer would give back (bit for bit, as since FEAT.154), a reader of a `commit()` mesh the arrays as given;
  folding them changes vertices by rounding in places only pictures can judge.
- **No GPU fall-through for a held mesh any more.** Where what the renderer gives back cannot be worked out (custom
  channels, bones, Compatibility's renderer, which `ImportedSource` does not follow) the held arrays are given as made;
  before, such a mesh was read back. A copy (`copy()`) of a held mesh is made from its arrays (custom channels and the
  compress flag carried from the surface's format); before, it read `_surfaces` back.
- **What is kept, and why (memory, PERF.2).** One CPU copy a mesh, on the mesh (every node drawing it shares it; a copy
  shares the arrays until one is written), in one form at a time (held, then kept after the first read). Kept: everything
  under rooms/ and bodies/ that a generic reader can reach (FloorClear reads every mesh under a prop; SightLand its marked
  cliffs, faces and rock; ModelSight, Palette, the kits' own `arrays()` / `append()` / `copy()`), and small meshes elsewhere.
  Not kept (`shown`): the sheets nothing reads and that are large or many: the land's rings and ring-0 tiles, the frame
  land, the horizon, the surround, place covers and envelopes, banks, water chunks and falls, the maze's mist, a room's
  floor (FloorJob, relief, lay_floor), the soil skirt, the lava sheet, the warm-up's meshes: 23 call sites. A read of one
  still works (from the GPU, counted) and is an error line in a debug build naming the mesh and its callers.
- **Loud, not fatal.** A read with nothing at hand prints `READBACK mesh|shown mesh ...` with INDEMMA_READBACK_LOG=1 and is
  a `push_error` in a debug build; a release build reads the GPU as before. An assert would have ended the caller mid-build.
- **MultiMesh.** The real GPU read was side_draw's `get_instance_transform(0)` straight after `buffer =` (the engine reads
  the whole buffer back to make its CPU cache): the scale is now read from the row (`BatchPoses.from_rows()`). The other
  sites wrote their instances one by one, which keeps the engine's CPU-side cache, so they waited for no GPU; still the
  rule is one owner: prop_slots and zone_dressing lost their fall-back to the MultiMesh (the eyes batch, the one batch
  they reached without poses, now keeps them), side_kit_draw's fading towers read their poses.
- **The ratchets.** Plain births and MultiMesh reads: the row's three `forbid` patterns (Python, `tools/facts.py check`),
  comments not counted, the non-mesh `.commit(` receivers named in the pattern (LayoutPipeline, BarrierBatch and its
  `batch` / `stones` / `rocks`, the overlay `editor`, `cycles`). Mesh reads: the architecture ratchet's `gpu_readback` kind
  (allowlist 0) now also refuses any `.get_faces(` (FloorClear calls `GpuReadback.faces()`) and `create_trimesh*` /
  `create_convex*` / `create_multiple_convex*`.
- **A side effect to measure.** Every `made()` mesh is now "at hand", so a memo mesh built in code (a wall-course slice, a
  side kit's turned piece) gets levels from `ModelMeshes.leveled()` on the main thread: PERF.65's second kind, without its
  worker. Watch `kit.mesh` and `room.ways` in the tour's long frames.

Counted (static, src/ code lines, before the branch): 76 plain SurfaceTool `.commit(`, 40 plain `.add_surface_from_arrays(`
outside the owner, 8 MultiMesh reads in 6 files, 2 `x().get_faces()`, 0 `create_trimesh*` / `create_convex*`.
Converted: 76 of 76 (71 `made`, 5 `shown`), 39 of 40 (21 `add_held`, 18 `add_shown`), 4 of 8 MultiMesh reads, 2 of 2.

Left in the row's `known` (the ratchet's start, measured; only falls):

- `src/shared/map/cave_shell_file.gd` `add_batch()`: one plain `add_surface_from_arrays` in a bake input folder (the cave
  shell, drawn only). To convert with the next bake package: `GpuReadback.add_shown(mesh, ...)`.
- `src/runtime/world/local_space_root.gd` (three reads: a miniature's plants copied with a turned basis): needs each room
  batch to keep its colours and custom data beside its poses (BatchPoses holds transforms only; five makers).
- `src/runtime/world/map_horizon.gd` `grow_level()` (one `batch.buffer` read): `take_batch()` sets one instance first, so
  the engine answers from its CPU cache; to remove it the level keeps its own buffer and the fog and hide writers write it.

Bake package (feat/edges-python-main) redo list: each of these files it also changes got only the call swap (a line each
unless noted): bodies/object_bridges, ground/placement, rooms/{barrier_opening, bridge_abutment, bridge_arch,
ground_way_builder, lava_pool, low_wall_run, map_roof, map_terrain, portal_icon, prop_slots (the fall-back's three lines
deleted), room_borders, room_ceiling, room_cliffs, room_exits, room_faces, room_plinths, room_sides, room_trees,
room_ways_builder, sea_cliffs, shaft_liner, smial, soil_skirt, terrain_dressing (the eyes' poses: four lines),
wall_pieces, way_looks/inlay_look, way_looks/way_looks, way_mouth, way_object, way_openings, zone_dressing (two lines)},
world/{cave_formation_draw, cave_secret_draw, chimney_shaft, cover_clutter, frame_land, horizon_view, local_space_root,
maze_mist, place_cover, place_envelope, side_draw (one more line: the scale from the row), surround_mesh, water_reaches,
waterfalls, world_terrain}; tests/architecture_smoke.gd (the `gpu_readback` regex line), tests/tiers.txt
(`tools/tiers.py --write`), docs/contracts/facts.json (`tools/facts.py merge`),
docs/architecture/where-things-are-decided.md (`tools/facts.py table --write`), docs/current/performance.md (one new
part, "Mesh arrays without the GPU"). After the merge `python3 tools/facts.py check` names any plain call the package
brought back. Comments in the package's files were left alone (the package strips them).

## Handoff / resume

Updated: 2026-12-09
Branch: fix/1001-no-readbacks, stacked on perf/42-levels-at-the-memo (PERF.42 lands first or with it). The gate is not run;
no `Fixes:` trailer yet.
Implemented: the one maker (`GpuReadback.made(tool, onto)`, `add_held()`, `shown()`, `add_shown()`, beside `commit()` and
`add_surface()`), a held mesh never falling through to the GPU, `copy()` of a held mesh from its arrays, the error line
for a read with nothing at hand, `GpuReadback.faces()`, 115 call sites swapped, side_draw's buffer row read from the row
(`BatchPoses.from_rows()`), prop_slots / zone_dressing / side_kit_draw reading BatchPoses only, facts row `mesh.arrays`
with three forbids, the architecture ratchet's wider `gpu_readback` regex, tests/room_build_readback_smoke.gd (fast tier,
a made-up map through the game's own window), tests/gpu_readback_smoke.gd `check_born()`, docs/current/performance.md
"Mesh arrays without the GPU".

Run on the test machine, each alone through `tools/godot_slot.sh ./run.sh --headless --script tests/<name>.gd`, no map, all
exit 0: gpu_readback_smoke (73 checks), room_build_readback_smoke (8; meshes=0, copy_reads=0 over six rooms' windows),
architecture_smoke (31), scripts_compile_smoke (1736), local_spaces_synthetic_smoke (1030), barrier_preload_smoke (286),
model_levels_smoke (41), far_levels_smoke (20), way_kit_smoke (87), wall_kits_smoke (3283). The error lines in
gpu_readback_smoke (8), model_levels_smoke (1) and far_levels_smoke (1) are those tests' own meshes made outside the maker,
read on purpose. Python: test_fact_owners, test_tiers_declared, test_folder_split, test_doc_tool_paths, test_uid_check,
test_user_paths, test_tools_outputs_not_in_docs: passed. `tools/facts.py check`: no problem. gdlint on the 76 changed
scripts: nothing new.

NOT run (the lead's window):

- The gate: `tools/quick_gate.sh`, then `tools/handover_check.sh`.
- The tour naming what is still read back, one Godot, off screen, on this branch and on origin/main for the before
  (the tour's own user:// folder, so `--cold` is also the cold cache: no `user://cache/readback`):

      INDEMMA_READBACK_LOG=1 tools/perf_tour.sh --mode=gpu --preset=full --cold --no-table --label=FIX.1001-<tree>

  Read in the run's godot.log every `READBACK mesh` and `READBACK shown mesh` line (each names the mesh and its callers)
  and each leg's `COPIES ... meshes=` (wanted: 0 on the room path). A `shown mesh` line means a sheet declared unread has
  a reader: change that call site to `made()` / `add_held()`. The walk the Mac died on (the Blue Mountains' halls) is
  worth a leg of its own if the tour's legs do not pass there.
- Memory and time against PERF.2 and PERF.3, both trees, `tools/perf_quick.sh --room=117089 --label=fix1001-<tree>`: RSS
  after loading and after the tour (the held arrays of every `made()` mesh are new CPU memory, about the mesh's own
  uncompressed size, until PERF.2 decides an eviction), loading ms and the long frames `kit.mesh`, `room.ways`,
  `room.dressing` (`made()` builds the tool's arrays twice, once for the renderer and once to hold; memo meshes built in code
  now get levels on the main thread).
- Pictures: none needed for the swaps (the same arrays reach the renderer); a look at a town's wall-course slices and a
  side kit's turned pieces at play distance, since they get levels for the first time.
- Then the Mac tester.

Next action: the lead runs the gate and the tour; a `READBACK` line left is fixed at its maker.
Blockers / unverified: no map was loaded by any run here; the room-build smoke's map is made up (a street, a house, a
cottage, a tower, a cave, a hamlet), so kits it does not reach (ships, bridges, smials, waterfalls, the far ground) are
covered only by the compile check and the static rule. Whether the room-build smoke was red before this branch was not
measured. Left in the ratchet: the three `known` files above. Part of the goal row "Old GPUs".

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (6b36b691cf 2026-12-09 Merge origin/wide14/client into fix/1001-no-readbacks); not re-verified by picture.
