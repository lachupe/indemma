---
id: "BAKE.249"
kind: "bake"
status: "open"
priority: "P2"
area: "bake"
renamed_from: []
owner: "Performance tickets"
verification: {"measurement": "the next full bake: step 8f against 262.9 s of bake1231b, every verify step green"}
topic_plan: "self"
fast_check: "tests of cover_field and far_levels"
deep_check: "next normal bake (no trial, the user)"
stage: "handed-over"
branch: "perf/249-far-inputs-0101@ec70bb82df"
worktree: "mume3d-far-inputs"
stage_note: "Together with BAKE.248/249 on one branch, gate passed on ec70bb82df. Needs a bake (5, 5h, 7, 7c, 7p, 7s, 8f, 8n), only one that is run anyway."
assignment: {"session": "d166a7ab-cd58-5fc9-98a4-64cf6941fdbb", "name": "Performance tickets", "machine": "archalpha", "worktree": "mume3d-far-inputs", "branch": "perf/249-far-inputs-0101@ec70bb82df", "started": "2027-01-01T04:48:27Z"}
implementers: ["Performance tickets", "d166a7ab-cd58-5fc9-98a4-64cf6941fdbb"]
review: {"reviewer": "fresh reviewer, 1 January evening", "model": "Claude Opus", "day": "2027-01-01", "sha": "2aaf4f500740", "verdict": "land", "check": ["test_step_schedule.py", "test_gate_lists.py", "room_steps_smoke"], "measured": "8f took 642 s on 1 worker in bake0101b; after the change not measured", "remaining": "8f's time in the next full bake", "source": "<storage>/topics/gate-44-0101/REVIEW.md", "topic": {}, "recorded_by": "d166a7ab-cd58-5fc9-98a4-64cf6941fdbb"}
---

# BAKE.249 — Far view (8f): no work for points without cover, pictures held whole, miniatures compared in their own box
## Goal and scope

Request: the user, 2026-12-31, on the bake's time: "How the heck. We implemented a bunch of NUmpy fixes, which got us to like 20."; on trying changes: "No trials, do and see how it performs in the next bake." The far view was named to the user as the next target.
Outcome: step 8f does less needless work on one core, with the same bytes. Four parts, each its own commit:

1. `cover_field.at_points()`: a point with no cover within REACH gets its zeros without the sum (57.5 % of the near points, 93.9 % of the far ones).
2. `Window.from_cover()`: contiguous pictures, so a cut no longer copies the whole map's picture.
3. `minis_of()`: each of the 122 footprints is compared in its own box, not over the whole map.
4. Clock lines for the digests and for the time Godot waits for inputs (rule 3.6).

Not in this ticket: BAKE.104 (8i's pictures taken over, about 9 s), packing beside the drawing, one Godot start, the card's own 190 s.
Depends on: none.
Constraints: docs/contracts/bake-rules.md; every byte of 7c's and 8f's files and pieces the same.

## Acceptance

- Cover fields, digests and miniature boxes of every tile are equal before and after.
- The next full bake's step 8f is about 28 s shorter than the 262.9 s of bake1231b (an estimate), and its log says how long Godot waited.

## Validation

A test for each of parts 1 to 3 against the plain form (points beside cover, at REACH exactly, in a window's corner, no cover at all). All tiles' fields and digests compared once on the kept world. No trial bake (the user); then the next normal bake.

## Decisions and evidence

Study with measurements and what was ruled out: <storage>/topics/far-view-0101/STUDY.md. Steps this wakes once, with the same bytes: 7c (23 s), 8f (263 s) and 8n (24 s, it runs land_shown.py); `bake.needs` on main said "fresh" on 2027-01-01, so it goes only into a bake that is run anyway. The card, not the preparation, set the pace of the drawing on 31 December.

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Independent review 2027-01-01 · efd2b4e33417 · fresh reviewer, 1 January

- reviewer: fresh reviewer, 1 January
- model: Claude Opus
- day: 2027-01-01
- sha: efd2b4e33417
- verdict: land
- check: test_cover_field.py, test_land_drawn.py
- remaining: The speed is measured in the next full bake. Before landing: scripts_compile_smoke green (the landing gate); wakes 7c, 8f and 8n once
- source: <storage>/topics/far-view-0101/REVIEW.md
- recorded_by: d166a7ab-cd58-5fc9-98a4-64cf6941fdbb

## Note 2027-01-01

First part of bake0101b (2027-01-01, two steps at once, BAKE.248 and 249 in; stopped at 7y by map and check faults, none from these tickets). 16 steps with 1,297 s of step time, 7y included, ended about 1,143 s after the bake began. Step 5: 486 s against 502 (bake1231b), less than the 70 to 80 s hoped for: fine_field_stage 220 to 177, room_planes.solve 19.5 to 8.1, the rest taken up elsewhere, not yet traced. Side steps ran as built: nothing waited for, no step fell back to running in order, peaks 2,324 (coarse_bodies), 2,860 (land_keep.surface), 1,077 MB (land_keep.stamp): FLOOR_MB 1900 for land_keep.surface is too low by about 1 GB. Final comparison only after a whole bake.

## Note 2027-01-01

Step 8f in the last part of bake0101b (2027-01-01 19:15): 642 s against 263 s, and the cause is two steps at once (BAKE_STEPS=2), not the ticket's drawing. 8t's five Godots held 15 GB when 8f sized its pool, so it got 1 worker (before: 12) and kept it for 600 s, though 8t ended after 109 s; Godot waited 328 s for an input. Cure on local branch bake/249-far-after-tiles-0101 (scheduler only, in no step's code set, wakes nothing): 8f waits for 8t. Expected from these times: 8t's start to 8n's end about 400 s, against 671 s in this run and about 496 s one step at a time. Left out: letting the pool grow while it runs (bake/shared/piece_runner.py is in the code set of most steps, so the change would wake nearly the whole bake). The step 10 red of the same run (28_2/28_3, one cliff texel) is not from this ticket: the check judged the found land on the unfound land's sheer mask; Bugfixing repairs it on fix/bake0101b-borders-0101.

## Note 2027-01-01

The cure is on branch perf/300-gate-list-44-0101 @ dd17b3409c (pushed; replaces the local branch named above): bake/step_schedule.py AFTER. Review LAND at 2aaf4f5007 (<storage>/topics/gate-44-0101/REVIEW.md); its findings mended after it: the whole-release test guards the order, a schedule whose steps wait for each other fails instead of ending with 0. Two corrections to the figures: the run of 1 January drew 1203 tiles, the one of 31 December 1088, so 642 s against 263 s is not the same work; and 8tp and 8u can still run beside 8f, so its whole pool is likely, not certain. Not measured before the next full bake.

## Note 2027-01-01

Handed over 21:18 on perf/300-gate-list-44-0101 @ 9308e19b0f; its landing gate is red only in old_kit_smoke and test_old_kit_list (room 101801, red on main, MAPEDIT.1857).

## Independent review 2027-01-01 · 2aaf4f500740 · fresh reviewer, 1 January evening

- reviewer: fresh reviewer, 1 January evening
- model: Claude Opus
- day: 2027-01-01
- sha: 2aaf4f500740
- verdict: land
- check: test_step_schedule.py, test_gate_lists.py, room_steps_smoke
- measured: 8f took 642 s on 1 worker in bake0101b; after the change not measured
- remaining: 8f's time in the next full bake
- source: <storage>/topics/gate-44-0101/REVIEW.md
- recorded_by: d166a7ab-cd58-5fc9-98a4-64cf6941fdbb

## Note 2027-01-01

Step 7 in bake0101b, 36 s in bake1231b against 96 s: no fault in the step. It ran twice that evening with the same input counts (75465 edges), first 96.3 s by the clock and 97 s of processor time, then 46.6 s and 82 s. The step's own work grew little; the first run mostly waited, for the disk or for other work on the machine, which of the two is not known. Nothing to repair; compare it again in the next bake that runs through. Logs: storage/bake-logs/20270101-184536-world/step7.log and 20270101-190016-world/step7.log.
