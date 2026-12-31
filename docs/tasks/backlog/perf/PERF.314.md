---
id: "PERF.314"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "Performance tickets"
verification: {"scenario": "In the laptop's next play log no long frame of props.nodes waits for the graphics card"}
topic_plan: "self"
fast_check: "batch_poses_smoke, gpu_readback_smoke"
deep_check: "the laptop's play log before and after"
implementers: ["Performance tickets", "d166a7ab-cd58-5fc9-98a4-64cf6941fdbb"]
stage: "in-progress"
branch: "perf/batch-readback-1230"
worktree: "mume3d-under-body"
assignment: {"session": "d166a7ab-cd58-5fc9-98a4-64cf6941fdbb", "name": "Performance tickets", "machine": "archalpha", "worktree": "mume3d-under-body", "branch": "perf/batch-readback-1230", "started": "2026-12-30T21:54:36Z"}
---

# PERF.314 — The game never waits for the graphics card to read back what it wrote itself: plants moved in a batch, points of basic shapes
## Goal and scope

Request: the user, 2026-12-30: "We had cases of unnecessary readbacks in unpredictable places. Review the code, i guess.
trace usage of gpu"
Outcome: nothing the game wrote itself is asked back from the graphics card. Two hidden kinds were left after FIX.1001
(mesh and picture reads go through GpuReadback, which counts them):
- a batch filled whole (`MultiMesh.buffer`) has no copy on the CPU in the renderer; the first read or write of ONE piece
  of it finishes every frame in flight and copies the batch back (`MeshStorage::_multimesh_make_local`). Props clearing
  the plants under them, a play zone's dressing and rooms drawn stretched did it, uncounted;
- the points of a basic shape (`PrimitiveMesh.get_mesh_arrays()`) are read from the graphics card too, uncounted.
Not here: waits for uploads while the world fills in (`fill.room_tiles`), and pictures decoded on the CPU
(`readback.source`, PERF.205).
Constraints: ADR 0404, PERF.154 (loaded before play); no limit for blocking calls is raised; nothing drawn changes.

Fact and owner: `mesh.arrays`, src/runtime/core/gpu_readback.gd, src/runtime/core/batch_poses.gd and
src/runtime/core/shape_points.gd

## Acceptance

- Pieces of a batch filled whole are moved in the kept rows, given to the renderer once; no reader or writer of a single
  piece is left outside the owner (a rule in facts.json).
- The points of box, cylinder, sphere, plane, prism, capsule and torus equal the engine's and are not read back.
- The same plants, shapes and window lights are drawn as before; in a stretched room the window lights follow the night.
- In a play log of the laptop the `props.nodes` frames no longer wait for the graphics card.

## Validation

- tests/batch_poses_smoke.gd, tests/gpu_readback_smoke.gd, tests/window_light_smoke.gd; tools/facts.py check.
- The next real play log of the laptop: long frames with `props.nodes` and their wait for the graphics card, against
  28 and 29 December (0.35 to 0.58 s at almost every start, about half of it waiting).

## Note 2026-12-30

GPU trace, 2026-12-30. Main dd87acf460, headless on the rented machine, login and walks in Bree, Fornost and Moria (probe/readback-trace-1230, log readback-review-1230/trace-1.log). 7371 hidden reads: 6269 of a simple shape's points (BoxMesh 4397, CylinderMesh 1446, SphereMesh 224, QuadMesh 122, TorusMesh 54, 1 capsule), 5495 of them asked by PropPrefabs, all but 25 on the main thread; 1102 first single-piece writes to a batch filled whole (873 PropSlots.clear_scatter, 229 LocalSpaceRoot.unstretch_by). 4166 shape reads fall in four frames in a row (3167-3170), PropsAhead.prepare_some in the first room fill. Every caller found is one the branch perf/batch-readback-1230 covers. Counts only: a headless run has no card, so it does not say how long each waits. The same walk on the branch is queued.

## Note 2026-12-31

Handed over 2026-12-31: perf/batch-readback-1230 @ 1659193976 (reviewed LAND at d4b04210f7, same code; gate passed on the tip; runtime only, no bake). dwarven_hall_smoke, props_smoke and buildings_smoke are red with the same checks on main dd87acf460. Stays open: a laptop play log must show props.nodes frames without a wait for the card.

## Note 2026-12-31

2026-12-31, the same walk (login, Bree, Fornost, Moria; headless on the rented machine) on the handed-over code 1659193976: a basic shape's points were asked of the graphics card 0 times, before 6,269 times (probe ac2bc88a95 on dd87acf460). No mesh, picture or screen was read back either: the 847 lines the log gave are held or decoded copies, no card reads. Rooms dressed 1,135, before 1,154. The walk does not show the other half, writes into plant batches (before 1,102): the landed code prints no line for them; the tests on the branch hold that part. Still owed: a play log from the laptop, since headless has no card to wait for.
