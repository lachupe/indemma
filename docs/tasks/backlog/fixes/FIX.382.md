---
id: "FIX.382"
kind: "fix"
status: "superseded"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.382 — Intermittent futex deadlock in the parallel layout load (layout_pipeline.gd after line 462, WorkerThreadPool)
## Goal and scope

On arch on 2026-11-07, a full-map Godot sometimes hung for good while loading the layout: a futex deadlock in the parallel WorkerThreadPool section of `src/shared/map/layout_pipeline.gd`, just after line 462. Batch C's capture deadlocked arch through an exclusive import and had to be killed by hand. Goal: find the lock order or the shared state that deadlocks, and remove it at the source.

## Decisions and evidence

- 0 hangs in 20 forced reproduction runs (session fix-intermittent-deadloc, 2026-11-07), so there is no reliable repro yet.
- `hang_watch.sh` in arch:~/mume/storage/laptop-channel/ reports a Godot that used under 10 s of CPU in 10 minutes. It reports only and never kills, and it must be restarted after a reboot. Collect a stack (`gdb -p` / `eu-stack`) from the next hang it reports.
- Branch `fix/layout-load-deadlock` holds the earlier investigation (no fix).

## Handoff / resume

Updated: 2026-11-07 CET
Commit: none
Implemented: nothing
Validation: no repro (0/20)
Next action: on the next hang hang_watch reports, take thread stacks of the hung Godot before it is killed
Blockers / unverified: no repro

## Superseded 2026-12-11

Closed on the user's order of 2026-12-11 (obsolete): a rewrite replaced the cause. Evidence: 0/20 repros; src/shared/map/layout_pipeline.gd gone (now bake/layout/); parallel load rewritten.
