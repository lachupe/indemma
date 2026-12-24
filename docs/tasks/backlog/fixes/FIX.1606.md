---
id: "FIX.1606"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bug fix tickets"
verification: {"scenario": "A chunk renewed after a late model equals one built with the model in"}
topic_plan: "self"
fast_check: "forest_filler_smoke"
deep_check: "landing gate"
review: {"reviewer": "fresh reviewer late trees", "day": "2026-12-24", "sha": "7648dba082d7", "verdict": "land", "check": ["filler_dial_smoke", "side_dial_smoke", "kit_load_smoke"], "source": "<storage>/topics/bugfixing-1223/review-1606.md", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5"}
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bug fix tickets", "worker FIX.1606"]
stage: "handed-over"
branch: "fix/1606-late-tree-facts-b-1224@7648dba082d7dd86df3eaa85d8149f37663ae7be"
worktree: "mume3d-bf-1606"
stage_note: "Facts learnt from a stand-in mesh are dropped when the model comes, and a chunk posed meanwhile from the old fact is asked again. Red without either half (0 and 2457 of 4378 extra trees). Gate 7 of 7, 11 modules; review LAND after one rework. Side tiles are FIX.1650."
assignment: {"session": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "name": "Bug fix tickets", "machine": "archalpha", "worktree": "mume3d-bf-1606", "branch": "fix/1606-late-tree-facts-b-1224@7648dba082d7dd86df3eaa85d8149f37663ae7be", "started": "2026-12-24T12:24:25Z"}
---

# FIX.1606 — Forest trees asked for before their model has loaded may keep missing extra trees and dial levels
## Goal and scope

Request: found 2026-12-23 by the independent review of FIX.1582 (f56afa2fe2), by reading; not reproduced, no picture.
Outcome: a forest chunk drawn while its models load ends as the same forest as one drawn with the models already in.
Depends on: PERF.212 changes map_filler.gd and is handed over; build on it.
Constraints: PERF.14 14a: a chunk posed on a worker equals the chunk built at once.

Fact and owner: to be looked up at pickup

## Acceptance

- A chunk first drawn with stand-ins and renewed has the same layers, extra trees and dial levels as one built with the models in.
- A smoke holds it with a model that arrives late, and is red without the fix.

## Validation

The fast check of the route above.

## Decisions and evidence

By reading: map_filler.gd learn() stores `palette` for a mesh once, from whatever mesh is there. A stand-in is not drawn with
the palette shader, so it is stored as false. _renew_chunk() poses the chunk again when the real model arrives, but learn() skips
a fact it already has, and only forget_meshes() (map, kit or shadow change) clears it. filler_pose.gd pose_chunk() then leaves out
that mesh's extra trees and dial. forest_filler_smoke cannot see it: both sides of its comparison share the same facts.
Not known: how often a model is still loading at that moment in play. side_draw.gd learn() stores its fact the same way; its
renewal is not checked.

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Independent review 2026-12-24 · 7648dba082d7 · fresh reviewer late trees

- reviewer: fresh reviewer late trees
- day: 2026-12-24
- sha: 7648dba082d7
- verdict: land
- check: filler_dial_smoke, side_dial_smoke, kit_load_smoke
- source: <storage>/topics/bugfixing-1223/review-1606.md
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5
