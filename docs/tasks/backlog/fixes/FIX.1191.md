---
id: "FIX.1191"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Trees of a platform room do not hang over the room below (1378)"}
topic_plan: "self"
fast_check: "Focused platform-tree clearance smoke test"
deep_check: "quick_gate --landing + visual check"
implementers: ["agy-ca702afd"]
stage: "gate"
branch: "fix/1191-platform-trees-over-below-1219"
stage_note: "quick_gate --landing PASS, fresh review PASS; queued for 22:00 bake"
assignment: {"session": "agy-ca702afd", "machine": "archalpha", "started": "2026-12-19T19:09:52Z"}
---

# FIX.1191 — A platform room's trees hang over the room below it (Among Long Grass 1378 under the tree room)
## Goal and scope

Request: the user, 2026-12-16, their install 86c4c606, request 8374f7f73ebadac0319322d008e30b8e, room Among Long Grass (1378), verbatim:

> May be duplicate, hide the trees or branches of the platform above!

Request picture: <keep>/finds/request-pictures/8374f7f73ebadac0319322d008e30b8e.webp (from 1378 by the river, a dense block of dark
tree crowns stands over the water beside the house, the platform's trees hanging over the rooms below).
Outcome: the trees of a platform room above do not stand in the way of the room below.
Depends on: FIX.1120 and FIX.1121 (an aloft tree room's one floor and rounder crown, landed 2026-12-12, waiting for their check):
not a duplicate of either, which hold the tree room itself; this is the view from the ground room under it.
Constraints: none named yet.

Fact and owner: to find.

## Acceptance

- From Among Long Grass (1378) and its ground neighbours, no tree or branch of the platform above blocks the view of the room.
- The tree room itself (1379) keeps its crown as FIX.1121 left it.

## Validation

Fast: read which tree crowns of 1379 stand inside 1378's view from 1378. Deep: one other aloft room's ground neighbours.

Named checks: a new test: test_aloft_trees_clear_below.py (to be written by the fix: no tree crown of a platform room stands inside the view of the ground room under it).

## Decisions and evidence

None yet.

## Handoff / resume

Updated: 2026-12-16 CET
Commit: none
Implemented: nothing; filed at intake.
Validation: none
Next action: find the cause (read the code path first, then one headless probe).
Blockers / unverified: none

## Capture

Capture rooms: 1378, 1379
Look from the east at the river side of 1378, towards the trees of the platform above.
