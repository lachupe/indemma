---
id: "FIX.2580"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.2580 — Reading a model's mesh from its file on two background threads at once can still crash the game the first time
## Goal and scope

Request: found by the independent review of FIX.2576 on 2027-01-02 (W1, W2); read in the code, not reproduced.
Outcome: no two worker threads can be the first to run the mesh reader's file route, or the far levels, together.
Depends on: FIX.2576
Constraints: godot#124010 as in docs/current/architecture.md; no reading of every wall model on the main thread, which is the stall the workers avoid.

Fact and owner: none new

## Acceptance

- Every worker job that reaches GpuReadback.arrays(), ModelMeshes.leveled() or FarLevels runs after one complete first run on one thread, or those functions hold no operator on untyped values.
- The reader, freshly compiled and run by 8 threads at once, survives 3000 rounds.

## Validation

Fast: gpu_readback_smoke. Deeper: kit_box_piece_smoke, side_draw_smoke, landing gate.

## Decisions and evidence

FIX.2576 warms the cutter and the far levels for SideKitDraw.cut_ahead() only, on a wall whose arrays are in memory.
Not warmed: GpuReadback._from_disk() (`file == null`, `fields[0] != DISK_VERSION`, `fields[1] != source_path(mesh)`), _from_source(), ImportedSource.
Other jobs running leveled, FarLevels or GpuReadback on workers with no first run: BarrierPreload, outside_draft, house_draft.
Possible ways: one first run of all of them while the game loads, or comparisons on typed values.

## Handoff / resume

Updated: 2027-01-02
Commit: none
Implemented: nothing
Validation: none
Next action: see which of these jobs can really be first together at a start
Blockers / unverified: not reproduced

