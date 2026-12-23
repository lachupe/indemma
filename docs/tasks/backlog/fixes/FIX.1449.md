---
id: "FIX.1449"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "A reading's place that names a wall answers walls"}
topic_plan: "self"
fast_check: "a test of place_of()"
deep_check: "tools/quick_gate.sh --landing"
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bugfixing"]
stage: "in-progress"
branch: "fix/1431-1449-client-1223"
worktree: "mume3d-bf-edit"
assignment: {"session": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-edit", "branch": "fix/1431-1449-client-1223", "started": "2026-12-23T20:02:50Z"}
---

# FIX.1449 — A reading's place that names a wall is not read as along the walls (196 readings, 14 sets lose their piece numbers)
## Goal and scope

Request: none from the user; the review of FIX.1389 (stabilize-1221/REVIEW-13.md), 2026-12-22.
Outcome: A stored reading's place that names a wall is read as along the walls; the 14 sets keep their piece numbers. Places that name no wall do not change.
Depends on: none
Constraints: none beyond AGENTS.md

Fact and owner: found with tools/facts.py who src/runtime/rooms/prop_arrangement.gd

## Acceptance

- The readings whose place names a wall answer 'walls' (census before and after, 196 pairs).
- No reading that names no wall changes its answer.
- The 14 sets keep their piece numbers.

## Validation

- A smoke or Python test on place_of() with the words of the census.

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

## Found 2026-12-22 (Big Stabilization)

From the review of FIX.1389 (stabilize-1221/REVIEW-13.md): place_of() reads a stored reading's 'where' without knowing a wall word as 'walls'. 196 room and thing pairs; in 14 sets a lost piece number.
