---
id: "FIX.991"
kind: "fix"
status: "superseded"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Superseded: solved on main by the shared GPU readback owner"}
closed: "2026-12-16"
---

# FIX.991 — Foliage bounds repeatedly read GPU mesh surfaces before the material cache, outside readback accounting
## Goal and scope

Part of PERF.14 (room construction) and PERF.50 (main-thread holds below about 15 ms). A cached foliage material can wait
for all pending GPU frames during room construction, with no `gpu.readback` time or readback count recorded.

The user, 2026-12-07: "Please, study the rendering code thoroughly and try to prove or disprove your readings."

`DressingLook.material_of()` calls `Palette.crowned()`, which calls `Palette.surface_box()` before checking its crowned
material cache. `surface_box()` calls `RenderingServer.mesh_get_surface()` and only uses its AABB. The engine retrieves
the surface's GPU buffers, flushing and waiting for in-flight work. This bypasses GpuReadback and repeats on warm requests.

Fact and owner: new: `render.surface_bounds`; the implementation must put exact per-surface CPU bounds under one owner
alongside the kept geometry/readback path. Current caller deciding it: `Palette.surface_box`; existing readback owner:
`GpuReadback`. Do not replace leaf-surface bounds with the whole mesh's bounds or add per-caller workarounds.

## Acceptance

- Repeated foliage material requests on a prepared mesh perform no synchronous GPU readback, including material-cache hits.
- Multi-surface meshes preserve their correct leaf-surface bounds and crown lighting.
- Custom culling bounds do not change a leaf surface's crown center; rebuilding a mesh in place invalidates its cached
  surface bounds.
- Any permitted fallback readback is counted and attributed through the single readback owner.
- A contract forbids renderer surface retrieval bypasses elsewhere; meaningful runtime checks cover warm requests.

## Validation

Reproduce the pending-work probe from the linked study; check multi-surface bounds and material identity. After the fix,
run a controlled same-preset warm tour on each machine and compare held tails and exclusive scopes, then the required gate.
The study's microbenchmark proves the mechanism, not the percentage of tour time a fix will recover.

## Decisions and evidence

[Rendering proof, 2026-12-07](../../../perf/rendering-proof-2026-12-07.md), section 1. On installed Godot 4.7.2,
the test machine's warm `Palette.crowned()` request takes 1.199 ms without synthetic pending work and 26.384 ms with a
roughly 25 ms pending dispatch; the geometry-copy control takes 0.301 ms with that dispatch. The slow bounds/material
requests leave every GpuReadback read counter at zero. Jobs `codex-palette-idle1207b` and `codex-palette-pending1207` exited 0.

## Handoff / resume

Updated: 2026-12-07 Europe/Berlin
Commit: evidence only, main studied at 151fe3ff5b
Implemented: nothing; confirmed defect recorded
Validation: code and exact engine source traced; two serial off-screen microbenchmarks passed; raw evidence under
`<storage>/perf/render-proof-1207/`
Next action: coordinate the existing PERF.14 implementation's gate and controlled two-machine tours with its owner
Blockers / unverified: corrected whole-tour gain and edit-machine microbenchmark are not measured

### Implementation coordination, 2026-12-07

The existing test-machine performance agent implemented shared bounds in 839ba6fb00 (PERF.14 branch), then removed the
Palette forwarding wrapper in 8ac1e93fa2. Independent job `codex-palette-fixed1207` exited 0 and reduced the same warm
pending-dispatch crowned-material call from 26.384 to 0.057 ms. The active branch advanced during/after script loading,
so this is a behavioral corroboration with the wrapper present, not an exact-HEAD gate. Section 6 of the linked study
records provenance and the custom-AABB/invalidation cases sent to the implementer. No duplicate fix should be built.

## Branch notes 2026-12-16 (branch cleanup)

Notes from branch docs/render-proof-1207 copied 2026-12-16; branch deleted. Status set to superseded: the code was solved on main by the shared bounds owner in src/runtime/core/gpu_readback.gd (`surface_box`, used by palette.gd) with FIX.994 and FIX.1001 (done); the evidence above stays as the record. The whole-tour gain of removing the readback is still unmeasured.
