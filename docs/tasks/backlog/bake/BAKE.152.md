---
id: "BAKE.152"
kind: "bake"
status: "open"
priority: "P2"
area: "bake"
renamed_from: []
owner: "Bake"
verification: {"measurement": "a full run of 3r is shorter with equal bytes"}
topic_plan: "self"
fast_check: "tests/test_room_facts.py"
deep_check: "old and new rows and rooms.var, equal at 1 and 4 workers"
implementers: ["Bake", "af654083-97a6-5dbc-ba28-41be259894a9"]
stage: "in-progress"
branch: "perf/bake-152-1227"
worktree: "mume3d-bake-152"
assignment: {"session": "af654083-97a6-5dbc-ba28-41be259894a9", "name": "Bake", "machine": "archalpha", "worktree": "mume3d-bake-152", "branch": "perf/bake-152-1227", "started": "2026-12-27T00:31:58Z"}
---

# BAKE.152 — The room step (3r) packs every row a second time on one core
## Goal and scope

Request: the user, 2026-12-21, on the study of every bake step: "Is the calculation efficient? Is it workin in parallel? May it be simplified, trimmed down?"
On 2026-12-22 the user gave the bake to the Bake session: "Take over, decide what you do."
Outcome: step 3r, which decides what each room looks like and holds, gives finished rows out of its workers. Today `update_rows()` (`bake/rooms/transform_rooms.py:165-176`) reads the JSON of every room back, parses it, writes the same JSON again,
drops the defaults, walks each value in Python and deflates it, on one core, at every change of code: 11 to 14 of 38 seconds.
The workers return the packed bytes; the parent only compares and puts. `update_rows()` goes.

Constraints: rules 3.4 and 3.5 of `docs/contracts/bake-rules.md`. Only 3r and 9 have the file in their key.

Fact and owner: none changes.

## Acceptance

- `rooms.var` and every row keep their bytes with one worker and with four.
- The seconds of a full run of 3r, before and after, stand here.

## Validation

Fast: `tests/test_room_facts.py`. Deeper: the rehearsal bake, the next normal bake.

## Decisions and evidence

- `<storage>/bake-review-1221/steps/3r.md`, sections 7, 8 and 13 (the seconds are estimates from the bake's log and one trial).

## Handoff / resume

Updated: 2026-12-22 (Europe/Berlin)
Commit: none
Implemented: nothing yet
Validation: none
Next action: a worker; about 50 lines in two files
Blockers / unverified: none

## Note 2026-12-27

Taken next, on Performance's advice of 2026-12-27: the surest gain on a full run, 11 to 14 of 38 s of 3r by the old estimate.

## Note 2026-12-27

perf/bake-152-1227 @ b2e15e5342: workers of 3r encode room_encoded rows directly via store.Encoded, update_rows() removed, produced/old freed before export. Whole-map 30057-room parity 1w/4w full+inc byte-for-byte identical, code_ran 59 recorded / 11 dynamic identical, 4w full 3r median 50.90s -> 38.67s (-12.23s, -24.0%), parent peak RSS 2616.7MB -> 2321.7MB (-295.0MB). Rented landing gate PASSED in 43s (34/34).

## Note 2026-12-27

perf/bake-152-1227 @ b3c05c220c: merged origin/perf/bake-205-1225 (3f25f8e5ec) and dropped duplicate store.Encoded (grep count=1, trial merge with origin/bake/nb2-check-1226 clean with count=1), kept produced/old release before export. Whole-map 30057-room 1w/4w full+inc parity vs 7f21d64c93+3f25f8e5ec byte-for-byte identical; 4w calm pair 43.71s -> 37.95s (-5.76s, -13.2%), parent RSS 2505.9MB -> 2206.9MB (-299.0MB). Rented landing gate PASSED in 42s (41/41).
