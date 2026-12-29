---
id: "FIX.1463"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "House kit"
verification: {"visual": "Angmar's keep 28 and the spiders' trunk 17 wear no house lid"}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "Tests not named, not decided"
deep_check: "Look at rooms 28 and 17 after the bake"
implementers: ["1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "House kit"]
stage: "in-progress"
branch: "main"
worktree: "mume3d-homes-1444"
stage_note: "Assigned to House kit on the user's word (2026-12-24); not started"
assignment: {"session": "1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "name": "House kit", "machine": "archalpha", "worktree": "mume3d-homes-1444", "branch": "main", "started": "2026-12-24T21:55:18Z"}
track: "House kit track"
---

# FIX.1463 — Passages and roads under a house roof: Angmar's keep (28) and the spiders' trunk (17) wear old house lids
## Goal and scope

Request: found by the houses-everywhere survey, 2026-12-22 (House kit).
Outcome: roads and passages that carry an old house lid (Angmar's keep 28, the spiders' trunk 17) get the roof their place asks for: fort kit or cave, not a house. Owners: the fort kit and Caves. List: storage topics/feat-633/review-43/claude-1221/everywhere.md section 7.3 and everywhere/places.md.
Depends on: none

## Acceptance

- No road, passage or web room draws a house lid, and none is left open to the sky by the change.

## Validation

Tests: not named, not decided. Look at Angmar's keep (28) and the spiders' trunk (17) after the bake; list in storage topics/feat-633/review-43/claude-1221/everywhere.md section 7.3.

Capture rooms: 28, 17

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

## Closing review 2026-12-25

Held. The trunk half is proven (106310, 107037 are off the old drawer). Missing: the Angmar roads and passages 102796, 102797, 102824, 102825, 102830, 102835 still sit on drawer roof_older (flat slabs, no gable). Decide with the owner whether the flat stone lid is the roof asked for (user note on 102825, MAPEDIT.47: 'It is a citadel, so need roofs'). Cheapest proof: census on the nb1224c store, then an orbit of 102825 and 102797 once the roof is named.
