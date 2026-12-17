---
id: "PERF.75"
kind: "perf"
status: "open"
priority: "P3"
area: "perf"
renamed_from: []
owner: "unassigned"
---

# PERF.75 — Measure the plan lane taken on the main thread in room-build frames
## Goal and scope

The user, 2026-12-09: "Check for other things possibly pausing the main thread. Check for other things that may be moved off the main thread. I would not like to raise such a limit, i would prefer to solve it in a way, that there is no pausing on the main thread. This is bad."

RoomPlans.compute_job takes plan_lane on the main thread (src/runtime/rooms/room_plans.gd, from plan() and finish()); a
worker's batch holds the lane for each GDScript job body, so the main thread waits one body's length (est. 1-10 ms a wait,
unverified). Measure only: MainThreadWaits' "futex" share in room-build frames of a tour. The cure is PERF.14 / PERF.36 (room
building off the main thread), not a ticket of its own.

Fact and owner: none

## Acceptance

- A number: main-thread ms per tour waiting on the lane, written into PERF.14 or PERF.36.

## Validation

One tour with MainThreadWaits on.

## Decisions and evidence

Audit of 2026-12-09 (read only, nothing measured): `mainthread.md` in the storage folder's hunt notes, finding L13, row 13. Branch fix/main-thread-io built the audit's "cheap and certain" list.

## Handoff / resume

Updated: 2026-12-09
Commit: none
Implemented: nothing (filed from the audit)
Validation: none
Next action: build as one ticket in its own session
Blockers / unverified: the audit read code only; estimates are not measures

2026-12-17 audit: still open; RoomPlans.compute_job still takes plan_lane on the main thread (src/runtime/rooms/room_plans.gd:188) and no PERF.14/PERF.36 text holds the measured wait number.
