---
id: "FIX.994"
kind: "fix"
status: "superseded"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Superseded: solved on main by the shared GPU readback owner"}
closed: "2026-12-16"
---

# FIX.994 — Triangle queries and SurfaceTool append read GPU mesh data outside the shared readback owner
## Goal and scope

Follow-up to FIX.991 (foliage bounds), under PERF.14 and PERF.50: runtime geometry consumers call engine helpers that
read GPU buffers internally even when GpuReadback already keeps their CPU arrays. These reads are neither counted nor
attributed by the shared readback owner and can stall the main thread for pending GPU work.

The user, 2026-12-07: "Anything else, worth noting? shaders? other gpu stalls? models HLOD or LOD?"

Callers include SightLand, ModelSight and CaveKit.opening (first triangle-tree request); FloorClear (first face request);
and SurfaceTool.append_from in MapRoof, TownModel, Smial, WayObject, RoomBorders, GrowthStems, WayOpenings, RoomPlinths
and TerrainDressing.limb. Triangle trees are cached after first use; append_from reads its input arrays on every call,
including PrimitiveMesh sources. Do not classify these calls as GPU-free just because they do not spell a readback API.

Fact and owner: new: `render.cpu_geometry`; owner to be the shared CPU geometry/readback API alongside GpuReadback.
Consumers must derive triangles and append data from that owner. The root fix must cover indirect engine helper reads,
not only direct mesh_get_surface calls. Preserve each consumer's geometry and cache invalidation semantics.

## Acceptance

- Geometry already available on the CPU produces triangle trees, faces and transformed appended surfaces without a
  synchronous GPU readback, including first use and primitive inputs.
- Source surfaces, indices, primitive types, winding, transforms and attributes retain their current semantics.
- Geometry mutation invalidates derived data; unsupported inputs use an explicit counted/attributed fallback if needed.
- The architecture contract covers indirect readback helpers outside their owner, with runtime behavior checks in
  addition to counters that could not observe the original bypasses.

## Validation

Reproduce the idle/pending-work experiment in section 7 of the linked study; test CPU geometry equivalence and the
camera/clearance/build consumers affected, then the required gate. Measure a controlled warm tour to establish how
often the paths run and their contribution; the microbenchmark proves the mechanism, not the tour-level gain.

## Decisions and evidence

[Rendering study](../../../perf/rendering-proof-2026-12-07.md), section 7. Installed Godot 4.7.2 on main 151fe3ff5,
nine-call medians idle → pending dispatch: first triangle tree 5.371 → 31.997 ms; first faces 5.417 → 31.636 ms;
ArrayMesh append 1.862 → 27.351 ms; SphereMesh append 1.864 → 27.091 ms. Cached triangle tree 0.012 → 0.015 ms and kept
CPU arrays 0.014 → 0.019 ms. All GPU readback counters remain zero. Both controlled jobs exited 0. Source traces in the
exact engine confirm surface_get_arrays inside these helpers. Findings were shared with the existing performance agents.

## Handoff / resume

Updated: 2026-12-07 Europe/Berlin
Commit: evidence only, main studied at 151fe3ff5
Implemented: nothing; confirmed bypass class recorded separately from FIX.991's implementation
Validation: jobs codex-implicit-idle1207 and codex-implicit-pending1207 exited 0; script/logs in
`<storage>/perf/render-proof-1207/implicit_readback_probe.gd` and `implicit-idle/`, `implicit-pending/`
Next action: implement CPU-derived triangle/append operations through one owner and remove the bypasses
Blockers / unverified: call frequency and gain in a corrected whole tour are unmeasured

## Branch notes 2026-12-16 (branch cleanup)

Notes from branch docs/render-proof-1207 copied 2026-12-16; branch deleted. Status set to superseded: main has the shared readback owner (src/runtime/core/gpu_readback.gd, tests/gpu_readback_smoke.gd; docs/plan/hardening-old-gpus-draft.md cites this ticket) and FIX.1001 (done) followed. Check the bypass class against current main only if a readback stall shows again.
