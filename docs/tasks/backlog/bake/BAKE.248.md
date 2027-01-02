---
id: "BAKE.248"
kind: "bake"
status: "needs-verification"
priority: "P1"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "the next full bake: step 5 against 501.7 s and 1,295 processor seconds of bake1231b, every verify step green, no undeclared read or write"}
topic_plan: "self"
fast_check: "tests/test_beside.py and the tests of the touched bake modules"
deep_check: "next normal bake (no trial, the user)"
implementers: ["Performance tickets", "d166a7ab-cd58-5fc9-98a4-64cf6941fdbb", "worker of Performance tickets"]
landed: "d980f76e40 2027-01-02"
review: {"reviewer": "fresh reviewer, 31 December", "model": "Claude Opus", "day": "2026-12-31", "sha": "5ba0ebece562", "verdict": "land", "check": ["test_beside.py", "test_coarse_bodies.py", "test_constraint_pieces.py", "test_land_sides.py", "test_land_hand_over.py"], "remaining": "findings F0 to F2, F4 to F7 and F9 fixed on d980f76e40; F3 (the surface writer's memory) and the seconds from the next bake's log", "source": "<storage>/topics/land-step-1231/REVIEW.md", "topic": {}, "recorded_by": "d166a7ab-cd58-5fc9-98a4-64cf6941fdbb", "landed": "d980f76e40 2027-01-02"}
stage: "live"
stage_note: "Missing to close: the rest of the work: findings F0 to F2, F4 to F7 and F9 fixed on d980f76e40; F3 (the surface writer's memory) and the seconds from the next bake's log; a review of what landed (it judged 5ba0ebece562, the work is d980f76e40) \u00b7 planned: measurement \u00b7 the next full bake: step 5 against 501.7 s and 1,295 processor seconds of bake1231b, every verify step green, no undeclared read or write"
---

# BAKE.248 — Land step (5): the side answers and the coarse bodies beside other work, kept states saved in the background, the room constraints built once
## Goal and scope

Request: the user, 2026-12-31, on "the bake alone takes 37 minutes": "How the heck. We implemented a bunch of NUmpy fixes, which got us to like 20."; then "start study on the land step"; then, on the study's proposals and a trial bake: "No trials, do and see how it performs in the next bake."
Outcome: the land step (5) spends less time on one core, with the same bytes. Four parts, each its own commit so that one can be left out:

1. `land_sides` (24.8 s) runs beside the work that follows it; its answer is waited for where it is first read.
2. `coarse_bodies` (23.2 s) runs beside the stamp.
3. The room planes take the constraints the surface stage built instead of building or reading them a second time (11.2 s), and the 248 MB of inputs are not written and read again where that can be avoided.
4. Kept states and pieces (stamp 8.0, surface 12.7, pieces about 13.7 s) are saved beside the work; a failed save still fails the step.

With them: clock lines for the stretches that have none (about 32 s of step 5 outside its clocks, 10.9 s in the planes stage, 7.3 s in the fine stage, 22 s of 5h).
Not in this ticket: the join's passes on a pool, the land pass of 5h in NumPy, any change of what a stage computes.
Depends on: none. BAKE.200 (two steps at once) is switched on for the same bake.
Constraints: the world stays byte for byte the same; docs/contracts/bake-rules.md; every pool and every process beside another is sized by `bake/shared/pool_size.py`; the store takes one writer, and with BAKE_STEPS=2 a neighbour step may write too.

## Acceptance

- The files and pieces of step 5 are the same bytes as before for the same inputs.
- The next full bake's step 5 log shows the four parts beside other work and its seconds, against 501.7 s and 1,295 processor seconds on 31 December (bake1231b).
- A part that fails or is stopped beside the main work fails the step with its own message and leaves nothing half written that a resume would trust.

## Validation

Tests of the touched modules, one new test for each part (same result as in order; a failure beside the work fails the step). Replays of single functions on a kept bake's inputs, no trial bake (the user). Then the next normal bake.

## Decisions and evidence

Study with the timeline, causes and estimates: <storage>/topics/land-step-1231/STUDY.md. Estimated saving of the four parts together: about 55 to 85 s of step 5.

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Independent review 2026-12-31 · 5ba0ebece562 · fresh reviewer, 31 December

- reviewer: fresh reviewer, 31 December
- model: Claude Opus
- day: 2026-12-31
- sha: 5ba0ebece562
- verdict: land
- check: test_beside.py, test_coarse_bodies.py, test_constraint_pieces.py, test_land_sides.py, test_land_hand_over.py
- remaining: findings F0 to F2, F4 to F7 and F9 fixed on d980f76e40; F3 (the surface writer's memory) and the seconds from the next bake's log
- source: <storage>/topics/land-step-1231/REVIEW.md
- recorded_by: d166a7ab-cd58-5fc9-98a4-64cf6941fdbb

## Note 2027-01-01

bake0101b is on main (0821cb0411, 2027-01-01 20:42). Step 5 took 486 s of a full run against 502 (bake1231b); of two figures read from the log fine_field_stage fell 220 to 177 s and room_planes.solve 19.5 to 8.1 s; what took up the rest is not traced. The bake ran in parts, so its total says nothing: compare the next unbroken one.
