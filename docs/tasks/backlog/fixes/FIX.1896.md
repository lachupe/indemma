---
id: "FIX.1896"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "the whole-map count of house ways without a front is 0 or named"}
topic_plan: "self"
fast_check: "house_door_point_smoke"
deep_check: "landing gate"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "handed-over"
branch: "fix/bugfixing-joint-1225k@8d8984495c88824c3dce11692600fe1c71cd16f0"
worktree: "mume3d-bf-1776"
stage_note: "Joint branch 1225k with main (nr1614) merged in, needs a bake; smokes on the merge still to run (rented machine lacks the new props pack)."
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-1776", "branch": "fix/bugfixing-joint-1225k@8d8984495c88824c3dce11692600fe1c71cd16f0", "started": "2026-12-26T16:53:32Z"}
---

# FIX.1896 — Ten house fronts in Bree are missing: the house's frame and its space disagree
## Goal and scope

Outcome: Ten faces of houses in Bree have no front because the house's frame and its space differ: 2356 N, 2427 E, 2428 W, 2432 N, 2432 W, 2433 S, 2463 E, 2476 S, 2479 E, 2482 E.
Constraints: the cause is cured where it arises, for every place it affects; no room list, no hand row over a rule.

## Acceptance

- A figure walking each of the ten ways stops before the house instead of going through it.
- Marks and labels of these ways stand before the house.
- The whole map is asked for every way where frame and space differ, not Bree alone.

## Validation

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Decisions and evidence

The ten are not in Bree but in hand-made miniature spaces of the Shire, Hobbiton and Bywater. Built at 559e872c80 (needs the layout bake, step 8): nine of ten cured, 23 fronts added over the map, none lost. 2428 W stays: its room lies inside hobbitonsquare's hand-set front_fit, which is a map edit, not this rule.

## Independent review 2026-12-26 · 3549f9cbf450 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: 3549f9cbf450
- verdict: land
- check: test_way_window_clear.py, house_door_point_smoke
- remaining: needs the bake (3l 8 8x 8t 8tp 8te); then test_way_window_clear.py must run, not skip; 2428 W is a map edit
- source: storage/topics/bugfixing-1224b/review-independent-1896.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Audit against git 2026-12-27

Checked against git: 8d8984495c (fix/bugfixing-joint-1225k) is part of origin/main da3e28cd31, so the stage handed-over was out of date and is cleared. The landing left it because it settles only `Fixes:` trailers. The ticket stays open: its acceptance is still to be judged. It was with Bugfixing, who can pick it up again for what is left. Its last stage note was: Joint branch 1225k with main (nr1614) merged in, needs a bake; smokes on the merge still to run (rented machine lacks the new props pack).
