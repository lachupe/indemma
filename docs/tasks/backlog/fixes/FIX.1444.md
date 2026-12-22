---
id: "FIX.1444"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bake"
worker_size: "small"
verification: {"test": "A removed room leaves the room step's pieces and files as in a cold run, with a changed area and with a changed head of the layout"}
topic_plan: "self"
fast_check: "tests/test_room_facts.py"
deep_check: "tools/rehearsal.py (FEAT.708), edited against cold"
stage: "in-progress"
branch: "fix/1444-removed-room-1222"
worktree: "mume3d-bakeslow"
assignment: {"session": "2745cdd2-aab8-5221-8987-7075e448bfa1", "name": "Bake", "machine": "archalpha", "worktree": "mume3d-bakeslow", "branch": "fix/1444-removed-room-1222", "started": "2026-12-22T04:07:28Z"}
implementers: ["2745cdd2-aab8-5221-8987-7075e448bfa1", "Bake"]
review: {"reviewer": "Fresh reader of the four tickets, 2026-12-22", "day": "2026-12-22", "sha": "eaf3b2be12", "verdict": "land", "check": ["test_room_facts.py"], "source": "<storage>/bake-review-1221/checks/review/REVIEW-FOUR.md", "topic": {}, "recorded_by": "2745cdd2-aab8-5221-8987-7075e448bfa1"}
---

# FIX.1444 — Step 3r keeps a removed room's facts when every room is to be asked
## Goal and scope

Found 2026-12-22 by the rehearsal bake (FEAT.708), read in the code by the Tests session.
Outcome: a room taken off the map leaves `room_fact`, `room_encoded`, `room_fact_reads`, `rooms.json.gz` and `rooms.var` in the next bake.
Cause: `wakes()` in `bake/rooms/transform_rooms.py` has two early `return set(keys)` (an `entry` whose rooms are not known; a changed `layout_room` `meta`). `keys` holds today's rooms only, so the removed room's call is never made and its pieces are never taken out. The last line of the function has the right rule (`k in keys or tx.made(NAME, k)`).

## Acceptance

- Every way out of `wakes()` answers the rooms made before too.
- One edit that removes a room on a kept store gives the bytes of a cold run, for step 3r's pieces and files.
- The rehearsal's `KNOWN` row for step 3r is gone.

## Validation

`tests/test_room_facts.py` (a removed room on a kept store against a cold run), test only: no picture, no room on today's map is affected.

## Decisions and evidence

No harm on 2026-12-22: the kept store and the shipped world hold exactly the map's 30057 rooms, and the 13:00 bake of that day removes none.
Reproduce: `python3 tools/rehearsal.py --out=DIR --beside=1 --keep`, then `python3 tools/rehearsal.py verdict DIR` (branch feat/708-rehearsal-bake-1222).

## Handoff / resume

Updated: 2026-12-22
Commit: none
Implemented: nothing yet
Validation: none
Next action: the Bake session, which owns the steps
Blockers / unverified: none

## Independent review 2026-12-22 · eaf3b2be12 · Fresh reader of the four tickets, 2026-12-22

- reviewer: Fresh reader of the four tickets, 2026-12-22
- day: 2026-12-22
- sha: eaf3b2be12
- verdict: land
- check: test_room_facts.py
- source: <storage>/bake-review-1221/checks/review/REVIEW-FOUR.md
- recorded_by: 2745cdd2-aab8-5221-8987-7075e448bfa1
