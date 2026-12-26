---
id: "FIX.1905"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "the eight named ways stop at the house's front"}
topic_plan: "self"
fast_check: "house_door_point_smoke"
deep_check: "landing gate"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "in-progress"
branch: "fix/1774-bree-fronts-gate-hut-1226"
worktree: "mume3d-bf-935"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-935", "branch": "fix/1774-bree-fronts-gate-hut-1226", "started": "2026-12-26T13:24:58Z"}
---

# FIX.1905 — In rooms larger or smaller than one cell the house's inner footprint is read in the wrong unit: in eight of them figures walk into the house
## Goal and scope

Outcome: SpaceRead.inner_footprint() hands world units to readers that take them for the room's own units. 57 of 412 inner faces are in rooms that are not one cell in size; in 8 the figure walks into the house: 101335 N and S, 101329 N, 8030 E, 105212 N, 110813 S, 97326 W, 111185 N. Found by FIX.1896 (storage/topics/bugfixing-1224b/1774-findings.md).
Constraints: cured at the owner of the unit, for every reader; no room list.

## Acceptance

- The eight named ways stop at the house's front.
- Every reader of inner_footprint() gets one unit, stated at its owner; house_front() needs no conversion of its own for one of its two sources.
- Rooms of one cell do not change.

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

FIX.935 goes out in today's release before this cure (decided by Bugfixing on the worker's count from stored data): of the 57 faces 7 stop 0.1 to 0.6 units deeper in a house than main already does, 117674 S stops short of its door (0.89 instead of 2.47, front 2.66), 110813 S gets much better, the other 48 are no worse. Add 117674 S to the test.
