---
id: "FIX.1335"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "C++ libraries review and sync"
verification: {"scenario": "indemma-libs readers and rules, fed the ticket's lines, give the result the acceptance names"}
worker_size: "medium"
topic_plan: "self"
fast_check: "the ticket's own test in indemma-libs"
deep_check: "indemma-libs ctest, all suites"
implementers: ["650beea8-1922-568e-b4e9-39c31cd8a06e", "C++ libraries review and sync"]
stage: "in-progress"
branch: "fix/review-batch-1222"
worktree: "mume3d-libs-batch"
stage_note: "Batch of review findings, on FIX.1330"
assignment: {"session": "650beea8-1922-568e-b4e9-39c31cd8a06e", "name": "C++ libraries review and sync", "machine": "archalpha", "worktree": "mume3d-libs-batch", "branch": "fix/review-batch-1222", "started": "2026-12-22T02:26:13Z"}
---

# FIX.1335 — The room's door list grows with every line when two doors share a name
## Goal and scope

The user, 2026-12-21: "Review the C++ libs we use. [...] The review the WHOLE code we use in indemma. For the pieces that we use shared with mmapper - try to avoid changes whatsoever. However warn for real critical things."

Outcome: a door line about a name that two doors share adds at most one entry without a side.

RoomDoorTracker::indexByName returns -1 both for no door and for several; entry() then adds a door. With doors `door` on n and e, 200 lines
of "The door closes quietly." and "Bob opens the door." by turns give 202 doors, and Room.Doors carries the whole list each time.

Constraints: indemma-libs code is also built into the MMapper fork, so its own suites and the fork's ctest both hold.

Fact and owner: the room's doors, owner mumetext/src/mumetext/RoomDoors.cpp.

## Acceptance

- 200 such lines leave at most three doors in the list.
- A line that names a side still changes that side's door only.

## Validation

A RoomDoors reader test in indemma-libs.

## Decisions and evidence

Found by the C++ review of 2026-12-21 on indemma-libs 841c82a: `<storage>/readings/cpp-review-1221/mumetext.md`. M7, read again in the source.

## Handoff / resume

Updated: 2026-12-21 Europe/Berlin
Commit: none
Implemented: nothing yet
Validation: none
Next action: refine, then fix on an indemma-libs branch.
Blockers / unverified: none

## Fixed 2026-12-22

indemma-libs fix/review-batch-1222 @ 923a4f244776ea2f516f8dd54a7d271f8eb30c88, on FIX.1330. Worker's run: all 35 suites. A fresh review is running. FIX.1336's items one by one: <storage>/readings/cpp-review-1221/fix-1336-items.md. FIX.1333 adds complete:false to a listing left at the pager; the protocol spec must name it. PERF.163: an edited rule 77-103 ms before, 0.007 ms after.

## Ready to land 2026-12-22

indemma-libs fix/review-batch-1222 @ 56b0a5aad199a52d72dcfd38a3392589dca5b502: review findings repaired and read again by the lead session, 35 of 35 suites (worker's run). Lands after FIX.1406 and FIX.1330, on which it is built.
