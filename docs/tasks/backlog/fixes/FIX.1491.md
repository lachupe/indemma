---
id: "FIX.1491"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "A miniature roof built before its rooms is measured once they stand, also when they were not in the changed list"}
topic_plan: "self"
fast_check: "a case in lids_ahead_smoke or lid_seat_smoke"
deep_check: "tools/quick_gate.sh --landing"
stage: "in-progress"
branch: "fix/1491-arrived-lids-1223"
worktree: "mume3d-bf-tasks"
assignment: {"session": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-tasks", "branch": "fix/1491-arrived-lids-1223", "started": "2026-12-23T17:09:13Z"}
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bugfixing", "Opus worker of the Bugfixing session"]
review: {"reviewer": "indemma-reviewer agent, fresh context, wrote none of it", "model": "opus", "day": "2026-12-23", "sha": "f850ae58f205", "verdict": "land", "check": ["lids_ahead_smoke"], "source": "<storage>/topics/bugfixing-1223/review-1491.md; review started by the Bugfixing session, which led the builder", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5"}
---

# FIX.1491 — On arrival a miniature's lids are measured only over the rooms that changed, so a roof built ahead can keep the default eave height
## Goal and scope

Request: none from the user; found in review, words in the title.
Outcome: A miniature's roof lid is measured against its rooms' walls whenever they stand, also when the lid was built ahead of them. No other roof changes.
Depends on: none
Constraints: none beyond AGENTS.md

Fact and owner: roof.seat, `src/runtime/rooms/map_roof.gd` (`fit`)

## Acceptance

- A lid built before or beside its rooms ends at the height of their walls after arrival, although its rooms are not in the changed list.
- Each lid is measured once: no work per frame.

## Validation

- `lids_ahead_smoke` or `lid_seat_smoke`: a case that fails without the fix.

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

## Independent review 2026-12-23 · f850ae58f205 · indemma-reviewer agent, fresh context, wrote none of it

- reviewer: indemma-reviewer agent, fresh context, wrote none of it
- model: opus
- day: 2026-12-23
- sha: f850ae58f205
- verdict: land
- check: lids_ahead_smoke
- source: <storage>/topics/bugfixing-1223/review-1491.md; review started by the Bugfixing session, which led the builder
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5
