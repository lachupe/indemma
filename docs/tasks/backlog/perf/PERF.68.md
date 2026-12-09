---
id: "PERF.68"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
---

# PERF.68 — The distant map never makes a level whole in one frame (460-600 ms on arriving over ground not made ahead)
## Goal and scope

The user, 2026-12-09: "Check for other things possibly pausing the main thread. Check for other things that may be moved off the main thread. I would not like to raise such a limit, i would prefer to solve it in a way, that there is no pausing on the main thread. This is bad."

MapHorizon.build_level (src/runtime/world/map_horizon.gd) makes the ground under a storey whole in one frame when the body
arrives on a storey over ground that was never kept: build_level_now recurses without `spread`, make_rooms(job, -1) drains the
worker's batch (JobQueue.drain) and keeps the level in the same frame. MapWindow's own note gives 460-600 ms for the same work
(21,000 rooms). Also a level "being made over frames" asked for with spread=false is waited for. Fix: pass `spread` through and
draw the ground below when the level arrives (the level-made signal exists).

Fact and owner: none found (`tools/facts.py who horizon`); add a row if the fix changes what the player sees while the level arrives

## Acceptance

- No path in play calls JobQueue.drain() from MapHorizon; a level is always made over frames.
- Nothing reads level 0's record in the frame that asks for it.

## Validation

A rule smoke: arriving on a storey over unmade ground holds no frame for the level (the job is polled); how often it happens in a warm tour is to be measured first.

## Decisions and evidence

Audit of 2026-12-09 (read only, nothing measured): `mainthread.md` in the storage folder's hunt notes, finding L3, row 3. Branch fix/main-thread-io built the audit's "cheap and certain" list.

## Handoff / resume

Updated: 2026-12-09
Commit: none
Implemented: nothing (filed from the audit)
Validation: none
Next action: build as one ticket in its own session
Blockers / unverified: the audit read code only; estimates are not measures
