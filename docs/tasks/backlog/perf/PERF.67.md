---
id: "PERF.67"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
---

# PERF.67 — A dropped wait never waits in play: one Workers call for letting go of a task
## Goal and scope

The user, 2026-12-09: "Check for other things possibly pausing the main thread. Check for other things that may be moved off the main thread. I would not like to raise such a limit, i would prefer to solve it in a way, that there is no pausing on the main thread. This is bad."

A wait on a pool task never runs on the main thread in play. Branch fix/main-thread-io made CompileWait.finish() let its
markers go (kept, freed once done). Left: one owner for the pattern. LandBake._finish_marker (src/runtime/world/land_bake.gd)
and the hand-written `is_task_completed` then `wait_for_task_completion` pairs in zone_controller.gd, horizon_view.gd,
map_filler.gd, barrier_preload.gd are WorkerThreadPool calls outside Workers. Proposal: Workers.take(task) -> bool (frees it when
done, never waits) and Workers.release(task) (freed later by a sweep); Workers.wait() stays for leaving the tree only.
src/shared/core/workers.gd is a bake input: the change needs a bake.

Fact and owner: start.batch_through -> src/runtime/render/compile_wait.gd:through (settled); unchanged

## Acceptance

- `wait_for_task_completion` and `is_task_completed` are called in workers.gd alone (an architecture kind, 0 elsewhere).
- CompileWait, LandBake and the four pairs call Workers.take/release.

## Validation

tests/architecture_smoke.gd; tests/main_thread_writes_smoke.gd (markers).

## Decisions and evidence

Audit of 2026-12-09 (read only, nothing measured): `mainthread.md` in the storage folder's hunt notes, finding L1, L2, ticket draft T2. Branch fix/main-thread-io built the audit's "cheap and certain" list.

## Handoff / resume

Updated: 2026-12-09
Commit: none
Implemented: nothing (filed from the audit)
Validation: none
Next action: build as one ticket in its own session
Blockers / unverified: the audit read code only; estimates are not measures
