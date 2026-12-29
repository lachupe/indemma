---
id: "FIX.1670"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "House kit"
verification: {"visual": "106417 draws the remains of the ceiling on the east and north walls"}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "Tests not named, not decided"
deep_check: "Look at 106417 after the bake"
implementers: ["1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "House kit"]
stage: "in-progress"
branch: "main"
worktree: "mume3d-homes-1444"
stage_note: "Assigned to House kit on the user's word (2026-12-24); not started"
assignment: {"session": "1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "name": "House kit", "machine": "archalpha", "worktree": "mume3d-homes-1444", "branch": "main", "started": "2026-12-24T21:56:05Z"}
track: "House kit track"
---

# FIX.1670 — 106417: what is left of the ceiling is not drawn on the east and north walls
## Goal and scope

Request: Rest of FIX.1526 after the bake nb1233, 2026-12-24.
Outcome: 106417: what is left of the ceiling, as the room's own words name it, is drawn on the east and north walls.
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Inside 106417 the remains of the ceiling stand on the east and north walls; the wrong whole roof stays gone.

## Validation

A look at 106417 after the bake; tests: not named, not decided. Review: storage/topics/feat-633/review-43/claude-1221/review-after-bake-closing-1224.md.

Capture rooms: 106417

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

## Origin, 2026-12-24

Rest of FIX.1526 after the bake nb1233: the wrong whole roof is gone, but the room's own words name what is left of the ceiling on the east and north walls, and nothing of it is drawn. Review: storage/topics/feat-633/review-43/claude-1221/review-after-bake-closing-1224.md
