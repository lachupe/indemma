---
id: "FIX.1001"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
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

## Handoff / resume

Updated: 2026-12-09 CET
Commit: none yet
Implemented: nothing; filed from the FIX.994 review. FIX.994 itself is on main (CpuMesh, `triangles()`), so the blocker is gone.
Validation: none
Next action: list the meshes read back with INDEMMA_READBACK_LOG=1 on a tour of main, then the one maker
Blockers / unverified: none. The old-GPU hand-over of 2026-12-09 listed this as landed; only the ticket landed. Part of the goal row "Old GPUs".
