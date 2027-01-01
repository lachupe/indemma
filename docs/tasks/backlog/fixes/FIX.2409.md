---
id: "FIX.2409"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "7c9c9544-631c-59f0-8b4a-404938212f80"
verification: {"scenario": "Walks beside the Carrock go round the rock and end where they ended before; other walks are unchanged"}
topic_plan: "self"
fast_check: "walk_round_smoke"
deep_check: "arrival_spots_smoke, path_walk_smoke"
implementers: ["7c9c9544-631c-59f0-8b4a-404938212f80"]
stage: "in-progress"
branch: "fix/2409-walk-round-models-1230"
worktree: "mume3d-last-mapedits-1229"
assignment: {"session": "7c9c9544-631c-59f0-8b4a-404938212f80", "name": "7c9c9544-631c-59f0-8b4a-404938212f80", "machine": "archalpha", "worktree": "mume3d-last-mapedits-1229", "branch": "fix/2409-walk-round-models-1230", "started": "2026-12-30T12:37:18Z"}
---

# FIX.2409 — A figure walks straight through a great rock or other large model between two rooms
## Goal and scope

Request: from the coordinator: a figure walking between two rooms goes straight through a large model standing between them,
as at the Carrock (8930 to 8931, 8914 to 8930).
Outcome: a leg that crosses the footprint of a large model bends round it by the shorter side, a body's width clear, and keeps its
duration. Client only: no baked data, no hand layer, no bake.
Constraints: models that are entered, walked under or walked onto keep their straight way; where no clear way round exists within the
two rooms the straight walk stays.

Fact and owner: new: how a walk goes round a large model (docs/contracts/facts.json)

## Acceptance

- Walking 8930 to 8931 and 8914 to 8930, either way, the figure goes round the rock and not through it.
- A walk that starts or ends beside or inside the footprint ends at its usual spot and never loops.
- A walk that crosses no such model is as it was, and so is one with no clear way round within its two rooms.

## Validation

- Fast: walk_round_smoke. Deeper: arrival_spots_smoke, path_walk_smoke.
- Visual follow-up: a film of the two walks at the Carrock.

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

## Note 2026-12-30

Example: the Carrock. Walking 8930 to 8931 crosses the rock for 11.9 of 16.9 units; 8914 to 8930 crosses it too. Walker.ground_path() goes straight from spot to spot. The rooms already hold the footprint boxes of large models (StandClear.models()), used only for where a body stands at the end. Wanted: the walk bends round the boxes by the shorter side, in water and on land; no bake needed. Part of MAPEDIT.1775.

## Note 2026-12-30

Handed over: fix/2409-walk-round-models-1230 @ d06181c0b8, gate passed. Recorded walks near the Carrock: 575, crossing the rock 12 before and 0 after; same start, end and time. 8914 to 8930 never crossed. Not covered: other players, creatures and followers walk straight; a next room not yet built (fast running) gives a straight walk; Weathertop's crown (57 walks) and other models without a stored footprint are unchanged. After landing: a look at 8930 to 8931 in the game.

## Note 2027-01-01

Closing review 1 Jan on main b23d4ebf76: 0 crossings by test (walk_round_smoke) against 12 before. Missing: the walk 8930 to 8931 seen in the game, and an independent code review.

## Note 2027-01-01

1 Jan 2027, second closing review on main b23d4ebf76 (independent, read only): the code is accepted, walk_round_smoke is green. Owed: the walks 8930 to 8931 and 8914 to 8930 seen in the game. Correction of the earlier note of today: the count of 12 crossings before and 0 after comes from the hand-over of 30 December, not from walk_round_smoke, which walks made-up rooms; its script was not kept.
