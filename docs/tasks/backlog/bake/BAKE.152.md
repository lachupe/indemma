---
id: "BAKE.152"
kind: "bake"
status: "open"
priority: "P2"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "seconds of a full run of 3r, before and after"}
topic_plan: "self"
fast_check: "tests/test_room_facts.py"
deep_check: "old against new on a store copy, rehearsal bake, next normal bake"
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
