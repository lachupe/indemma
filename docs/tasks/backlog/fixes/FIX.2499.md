---
id: "FIX.2499"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Mapedit and map fixes"
verification: {"visual": "Standing on the bridge in 5110 the fissure under it is dark and deep, with no floor"}
topic_plan: "self"
fast_check: "tests of the changed module"
deep_check: "landing gate and pictures of 5110"
stage: "in-progress"
branch: "fix/fissure-floor-0101"
worktree: "mume3d-me-greathedge"
assignment: {"session": "2e348d3e-1bd7-53f9-a43e-a98404ee970d", "name": "Mapedit and map fixes", "machine": "archalpha", "worktree": "mume3d-me-greathedge", "branch": "fix/fissure-floor-0101", "started": "2026-12-31T23:16:46Z"}
implementers: ["2e348d3e-1bd7-53f9-a43e-a98404ee970d", "Mapedit and map fixes"]
review: {"reviewer": "independent reviewer of the chasm floor", "model": "opus", "day": "2027-01-01", "sha": "b7085bd09d8f", "verdict": "land", "check": ["land_holes_smoke"], "remaining": "lands only with the bake; one picture of 5110 on the baked world", "source": "<storage>/topics/town-reports-1231/REVIEW-2499.md", "topic": {}, "recorded_by": "2e348d3e-1bd7-53f9-a43e-a98404ee970d"}
---

# FIX.2499 — A flat land floor lies under the Fissure bridge 5110 where the room has a chasm
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- At eye level on the bridge in 5110 no floor is seen below the deck.
- Every other room looks as before, the Moria bridges included.
- Needs the bake: steps 5 and 8t and the world input wake.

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

## Cause

The land round the frame (data/world/frame_land.bin) is drawn by the client across 5110: RoomFloor.hollow_below() lays no floor there, but InstanceSurround never asks it, and its bridge exception covers straight spans only. From above the land is hidden, so the hole looks black. Seen on main and on every picture for MAPEDIT.1602. Cure without a bake: add such a bridge's rect to state["wells"] in InstanceSurround.gather_some, by hollow_below's own rule. Review: storage/topics/mapedits-1231/REVIEW-1602-L.md.

## Views

Capture rooms: 5110

## Independent review 2027-01-01 · b7085bd09d8f · independent reviewer of the chasm floor

- reviewer: independent reviewer of the chasm floor
- model: opus
- day: 2027-01-01
- sha: b7085bd09d8f
- verdict: land
- check: land_holes_smoke
- remaining: lands only with the bake; one picture of 5110 on the baked world
- source: <storage>/topics/town-reports-1231/REVIEW-2499.md
- recorded_by: 2e348d3e-1bd7-53f9-a43e-a98404ee970d
