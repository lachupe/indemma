---
id: "BAKE.151"
kind: "bake"
status: "done"
priority: "P2"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "seconds of a cold run of 7k and its longest task, before and after"}
topic_plan: "self"
fast_check: "tests/test_cave_shell.py"
deep_check: "old against new on a store copy, rehearsal bake, next normal bake"
implementers: ["1708b84f-ec70-4bdd-97e1-36ae2ff2e0e8", "2745cdd2-aab8-5221-8987-7075e448bfa1", "Bake workers"]
landed: "95ea5aae9224 2026-12-23"
landed_work: "95ea5aae9224"
review: {"reviewer": "Fresh reviewer of the laptop session (final branch)", "model": "opus", "day": "2026-12-22", "sha": "c33611c25b", "verdict": "land", "remaining": "by reading only; the merged branch's Python modules, rehearsal and bake follow", "source": "<storage>/bake-review-1221/checks/night/FINAL-REVIEW.md", "topic": {}, "recorded_by": "unregistered", "landed": "95ea5aae9224 2026-12-23"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# BAKE.151 — The cave shell (7k) reads the land point by point: 345 seconds of a cold run for two minutes of work
## Goal and scope

Request: the user, 2026-12-21, on the study of every bake step: "Is the calculation efficient? Is it workin in parallel? May it be simplified, trimmed down?"
On 2026-12-22 the user gave the bake to the Bake session: "Take over, decide what you do."
Outcome: a cold run of step 7k, which makes the rock of 602 caves, takes about 120 s instead of 345, the longest task about 60 s instead of 114, and a change of caves alone does not lay out the map again. Every cave keeps its bytes.

1. **Small groups of points in one call.** The time goes into Python calls on tiny arrays and three values that are worked out again and again. With all shapes of a small read in one numpy call and the three values kept, 57 tasks in all storeys of
   30 rooms or more and 18 whole caves came out byte for byte equal, 2 to 7 times faster (one hidden way of Goblin-town 11 to 17 s today, 1.8 to 2.5 s in the trial). About 200 lines in `field.py`, `mesh.py`, `rooms.py` of `bake/cave_shell/`.
2. **Each set of code is compared once a run**, not once a result (`bake/shared/code_ran.py:580`): 41 sets instead of 5,449 checks.
3. **`mesh.loose_edges()` and `rock_top` run once** on a mesh, not twice (`step.py:186-187`, `mesh.py:787, 1107`).
4. **8s and 8 take the list of cave rooms from the pieces `shell_room`**, not from the finished 49 MB file (`bake/layout_py/map_elevation.py:82`). Today a change of caves alone lays the map out twice more, 164 s.
5. Half-written files of a killed run (`*.part`, 269 of them since 6 December) go with the pruning (`bake/shared/call_cache.py:257`).

Constraints: rules 2.1, 3.1, 3.5 and 4.6 of `docs/contracts/bake-rules.md`. It costs one cold run of 7k: it rides with a package that makes the caves again anyway.
Not in scope: a cave as a result with a version of its own (ADR 0525 says no), C++.

Fact and owner: none changes.

## Acceptance

- The trial's tasks and `cave_shell.bin` of a whole run keep their bytes; the seconds of a cold run, before and after, stand here.
- After a change of caves alone, 8s and 8 lay out no map.

## Validation

Fast: `tests/test_cave_shell.py`, `tests/test_cave_shell_ways.py`, `tests/test_cave_shell_split.py`, `tests/test_code_ran.py`, `tests/test_call_cache.py`. Deeper: `tools/cave_shell_identity.py` on chosen caves, the rehearsal bake, the next normal bake.

## Decisions and evidence

- `<storage>/bake-review-1221/steps/7k.md`, sections 7, 9, 12 and 13.

## Handoff / resume

Updated: 2026-12-22 (Europe/Berlin)
Commit: none
Implemented: nothing yet
Validation: none
Next action: a worker; the trial's code is described in section 7 of the study
Blockers / unverified: none

## Independent review 2026-12-22 · 95ea5aae92 · Fresh reviewer of the laptop session

- reviewer: Fresh reviewer of the laptop session
- day: 2026-12-22
- sha: 95ea5aae92
- verdict: land
- check: test_cave_shell_blocks.py, test_cave_shell.py, test_shell_members.py
- measured: 514 tasks and Goblin-town's mesh byte-equal; 384 to 156 CPU s; rooms of file and pieces equal (3,699); rehearsal bake passed
- remaining: the review judged 4e73b9cbeb by reading, its two fixes in 95ea5aae92 were read by Bake; cold seconds of 7k and that 8s and 8 stay asleep after a cave change, in a normal bake
- source: <storage>/bake-review-1221/checks/bake151/REVIEW.md
- recorded_by: 2745cdd2-aab8-5221-8987-7075e448bfa1

## Independent review 2026-12-22 · c33611c25b · Fresh reviewer of the laptop session (final branch)

- reviewer: Fresh reviewer of the laptop session (final branch)
- model: opus
- day: 2026-12-22
- sha: c33611c25b
- verdict: land
- remaining: by reading only; the merged branch's Python modules, rehearsal and bake follow
- source: <storage>/bake-review-1221/checks/night/FINAL-REVIEW.md
- recorded_by: unregistered

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
