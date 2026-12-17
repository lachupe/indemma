---
id: "PERF.70"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
---

# PERF.70 — Model data ahead of the build: mesh arrays decoded and cave room maps read on a worker
## Goal and scope

The user, 2026-12-09: "Check for other things possibly pausing the main thread. Check for other things that may be moved off the main thread. I would not like to raise such a limit, i would prefer to solve it in a way, that there is no pausing on the main thread. This is bad."

Two reads still run on the room build's thread (the main thread) at the first use of a model or cave frame:
- GpuReadback._from_source()/_from_disk() (src/runtime/core/gpu_readback.gd): the imported file read and every surface decoded,
  or the disk copy read (est. 1-20 ms a model). Decode ahead on a worker when KitLoad delivers the model.
- CaveShellFile.field_of() from room_build.gd: seek, read, zstd and parse of a cave frame's room maps under a lock workers
  share (est. few to tens of ms). Read ahead on a worker from the reach (ReachPreload knows rooms ahead).
Goes with FIX.1001 (the GPU reads themselves). The disk write is already on the writer (fix/main-thread-io).

Fact and owner: none found

## Acceptance

- FrameBudget scope `readback.source` no longer appears in room-build frames of a tour; a scope round CaveShellFile.field_of shows no main-thread read.

## Validation

Measure first: `readback.source` per tour and a new scope round field_of.

## Decisions and evidence

Audit of 2026-12-09 (read only, nothing measured): `mainthread.md` in the storage folder's hunt notes, finding L6, L12, rows 4, 12. Branch fix/main-thread-io built the audit's "cheap and certain" list.

## Handoff / resume

Updated: 2026-12-09
Commit: none
Implemented: nothing (filed from the audit)
Validation: none
Next action: build as one ticket in its own session
Blockers / unverified: the audit read code only; estimates are not measures

Note 2026-12-17 (audit): still open. GpuReadback._from_source (src/runtime/core/gpu_readback.gd) still decodes on the caller's thread under the `readback.source` scope.
