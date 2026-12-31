---
id: "FIX.2049"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "the acceptance lines hold in the count and in pictures of the named doors"}
topic_plan: "self"
fast_check: "a test red before the cure"
deep_check: "landing gate"
track: "Bugfixing"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing"]
stage: "in-progress"
branch: "fix/door-ground-bake-1231"
worktree: "mume3d-bf-2300"
stage_note: "W7: ground at doors, bake branch"
assignment: {"session": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-2300", "branch": "fix/door-ground-bake-1231", "started": "2026-12-30T23:25:34Z"}
---

# FIX.2049 — Doors whose foot is far from the ground before them: sort a list of 150 (117802 east, 120663 south, 120878 west, 11993 north)
## Goal and scope

Request: found by the count for FIX.2017.
Outcome: of 763 fronts and side doors 150 have ground more than 0.25 off the door's foot, 40 more than 1.0. An upper bound, unsorted: shafts, caves and stairs are in it. Tool tools/door_foot_probe.gd on probe/2017-ground-at-door-1227 @ 5206ba5907; list in storage/topics/bugfixing-1224b/2017-findings.md.

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Every place over 0.5 is named as wanted (shaft, cave, stair) or as a fault with its cause; the faults are cured by rule.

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

## Worker W7, 31 Dec

Measured on main's baked world: 758 fronts and sides, 66 over 0.5 units between ground and model door or box; a list to look at, not proved faults. 31 are ways down (reach below ground by design), 5 are rock mouths (FIX.2331), 4 pictured village places showed no clear fault; the rest are not pictured. No cure built. Full list: storage/topics/bugfixing-1230/w7-doors.md.
