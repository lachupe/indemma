---
id: "FIX.1545"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "House kit"
verification: {"visual": "17260 and 103023 are drawn by the house kit"}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "Tests not named, not decided"
deep_check: "Look at 17260 and 103023 after the bake"
implementers: ["1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "House kit"]
stage: "in-progress"
branch: "main"
worktree: "mume3d-homes-1444"
stage_note: "Assigned to House kit on the user's word (2026-12-24); not started"
assignment: {"session": "1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "name": "House kit", "machine": "archalpha", "worktree": "mume3d-homes-1444", "branch": "main", "started": "2026-12-24T21:55:46Z"}
---

# FIX.1545 — Legend homes 17260 and 103023 drawn the new way (house kit), then FIX.1359 comes back
## Goal and scope

Request: Title of the ticket; reserved for House kit 2026-12-24 (agreed with Laptop Stabilization and Mapedits on the board).
Outcome: The legend homes 17260 and 103023 are drawn the new way, by the house kit, and the failure of FIX.1359 (a legend home on a two-cell room gets only a door, not its house) does not come back. Starts after the cities package feat/house-kit-all-1223 has landed.
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- 17260 and 103023 each show a house of the house kit.
- The home of a two-cell room is not reduced to a door (FIX.1359's symptom); no house of a one-cell room moves.

## Validation

Tests: not named, not decided; look at 17260 and 103023 after the bake.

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

## Rooms to look at

Capture rooms: 17260, 103023

## Reserved 2026-12-24

House kit takes this ticket (agreed with Laptop Stabilization and Mapedits on the board, 2026-12-24). Work starts after the cities package feat/house-kit-all-1223 has landed; please do not start it elsewhere.
