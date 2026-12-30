---
id: "FIX.2449"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Bugfixing"
track: "Bugfixing"
verification: {"scenario": "A rock in a wide room keeps others off only the ground it covers as drawn"}
topic_plan: "self"
fast_check: "stretched_footprint_smoke"
deep_check: "none: the rule is one pure reader of a room view, held by the fast smoke"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing"]
stage: "in-progress"
branch: "fix/hall-ceiling-props-1231"
worktree: "mume3d-bf-1784"
stage_note: "worker W1, after FIX.2438"
assignment: {"session": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-1784", "branch": "fix/hall-ceiling-props-1231", "started": "2026-12-30T23:25:48Z"}
---

# FIX.2449 — In a room drawn wider than one cell, a rock or plant keeps figures and props off more ground than it covers
## Goal and scope

Request: found by the review of PERF.314 on 2026-12-30 by reading, not seen in play.
`PropSlots._scatter_taken()` (src/runtime/rooms/prop_slots.gd) keeps a circle of the piece's own radius in the room's own
units. A room drawn wider than one cell stretches those units, so on the ground the circle is as much too large as the
room is wide: figures and props find fewer places there. 341 rooms are wider than one cell, 158 of them over 1.5.
Outcome: a piece keeps the ground it covers as drawn, in a stretched room as in any other.

## Acceptance

- In a room 3 cells wide a rock of 1 m keeps others 1 m away on the ground, along the room and across it.
- In a room of one cell nothing changes.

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
