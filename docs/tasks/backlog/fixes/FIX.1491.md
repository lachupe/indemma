---
id: "FIX.1491"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "mume-9f"
verification: {"scenario": "After arriving in a kept frame a miniature's lid built ahead stands at its rooms' wall height, also when the grid mode changed in between"}
topic_plan: "self"
fast_check: "a case in lids_ahead_smoke or lid_seat_smoke"
deep_check: "tools/quick_gate.sh --landing"
review: {"reviewer": "indemma-reviewer agent, fresh context, wrote none of it", "model": "opus", "day": "2026-12-23", "sha": "f850ae58f205", "verdict": "land", "check": ["lids_ahead_smoke"], "source": "<storage>/topics/bugfixing-1223/review-1491.md; review started by the Bugfixing session, which led the builder", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5"}
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bugfixing", "Opus worker of the Bugfixing session", "mume-9f"]
stage: "handed-over"
branch: "fix/bugfixing-batch2-b-1223@ab81e8e34c245337a736767e20f0ae52fc1b1657"
worktree: "mume3d-bf-tasks"
stage_note: "In the second batch; reviewed LAND; gate passed 2026-12-23 on the rented machine (11 smokes, 20 Python modules)."
assignment: {"session": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "name": "mume-9f", "machine": "archalpha", "worktree": "mume3d-bf-tasks", "branch": "fix/bugfixing-batch2-b-1223@ab81e8e34c245337a736767e20f0ae52fc1b1657", "started": "2026-12-23T20:01:05Z"}
---

# FIX.1491 — A miniature's roof lid built ahead keeps the default eave height when the grid mode changed before the arrival
## Goal and scope

Request: none from the user; found in review, words in the title.
Outcome: A miniature's roof lid is measured against its rooms' walls whenever they stand, also when the lid was built ahead of them. No other roof changes.
Depends on: none
Constraints: none beyond AGENTS.md

Fact and owner: roof.seat, `src/runtime/rooms/map_roof.gd` (`fit`)

## Acceptance

- After arriving in a kept frame, a miniature's lid built ahead stands at its rooms' wall height, also when the grid mode changed in between.
- Each room view is measured once per lid; lids are refitted only on a frame or storey switch and when their rooms come, never per frame.
- `lids_ahead_smoke` holds both arrivals; the one with the grid changed fails without the fix.

## Validation

- `lids_ahead_smoke` or `lid_seat_smoke`: a case that fails without the fix.

## Decisions and evidence

2026-12-23, builder and independent review: the ordinary arrival with rooms built ahead was never broken. Two routes are: the grid mode changed between building
ahead and arriving (`refresh()` then runs `update_boundaries()`, which fits no lid; tested), and rooms already in a kept frame whose miniature is built only later
(by reading, no test). `fit_arrived_lids()` on the switch covers both. Title and acceptance reworded to that. Evidence: `<storage>/topics/bugfixing-1223/review-1491.md`.

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Independent review 2026-12-23 · f850ae58f205 · indemma-reviewer agent, fresh context, wrote none of it

- reviewer: indemma-reviewer agent, fresh context, wrote none of it
- model: opus
- day: 2026-12-23
- sha: f850ae58f205
- verdict: land
- check: lids_ahead_smoke
- source: <storage>/topics/bugfixing-1223/review-1491.md; review started by the Bugfixing session, which led the builder
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5
