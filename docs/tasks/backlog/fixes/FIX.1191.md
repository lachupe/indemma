---
id: "FIX.1191"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Trees of a platform room do not hang over the room below (1378)"}
topic_plan: "self"
fast_check: "Focused platform-tree clearance smoke test"
deep_check: "quick_gate --landing + visual check"
landed: "a54906f7a06e 2026-12-20"
implementers: ["agy-ca702afd"]
review: {"reviewer": "fresh reviewer 8a8836e8 (Antigravity subagent)", "day": "2026-12-19", "sha": "a54906f7a0", "verdict": "land", "check": ["test_aloft_trees_clear_below.py"], "source": "reviewer's own transcript, Antigravity session 8a8836e8 (verdict PASS); it judged the diff of a54906f7a0, compared line by line on 2026-12-22", "landed": "a54906f7a06e 2026-12-20", "topic": {}, "recorded_by": "de1f7735-7aa1-43a8-b8e6-bbcdf0609d17"}
requests: ["8374f7f73ebadac0319322d008e30b8e"]
visual_proof: {"landed": "a54906f7a06e 2026-12-20", "scope": "f93171a39540521e918b0e96d4442156be856ba5683f0e4d0423e7de638490be", "cameras": ["1378|665.82:21.36:600.54:186.7:18.6"], "pictures": ["<keep>/finds/after-pictures/FIX.1191/563af80e377ddc487c24116516ae0a536aea5ddfceab44a779f06cb79f026e19-2026-12-22-1378-player.png", "<keep>/finds/after-pictures/FIX.1191/63851ac65eb97f77011ebf918095c281b3b16fd32e2c05d046c452cc22689ba9-2026-12-22-1378-overview.png"], "condition": "Trees of a platform room do not hang over the room below (1378)", "head": "f8f05de054525a51b6ecc9060fa08fe56ebda73f", "reason": "yes: from the player's camera at Among Long Grass 1378 the dark block of tree crowns over the water beside the house is gone; bank, hedge, river and house stand clear (fix1191.png, release v0.3.0, independent verifier); whole-room view fix1191-whole.png: the meadow round the figure is open, no crown or branch over it"}
closed: "2026-12-22"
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

## Independent review

Reviewer: fresh reviewer 8a8836e8, 2026-12-19. Handed over at a54906f7a0; the message names no separate SHA for the review. That is the landed commit. Verdict: PASS. Original: status board, message e5c88b797f3c, from agy-ca702afd.

## Independent review 2026-12-19 · a54906f7a0 · fresh reviewer 8a8836e8 (Antigravity subagent)

- reviewer: fresh reviewer 8a8836e8 (Antigravity subagent)
- day: 2026-12-19
- sha: a54906f7a0
- verdict: land
- check: test_aloft_trees_clear_below.py
- source: reviewer's own transcript, Antigravity session 8a8836e8 (verdict PASS); it judged the diff of a54906f7a0, compared line by line on 2026-12-22
- recorded_by: de1f7735-7aa1-43a8-b8e6-bbcdf0609d17

## Note 2026-12-22

Reopened 2026-12-22: request camera in request 8374f7f73ebadac0319322d008e30b8e (<keep>/finds/remote/records), room 1378, camera pose 665.82:21.36:600.54:186.7:18.6, field of view 40. Picture missing: no passed picture of the whole room from this camera on or after the landing a54906f7a06e 2026-12-20. The review of 2026-12-22 and its named check stand.

## Request link 2026-12-22

the request's words, room and day are this ticket's own; the intake held it for this ticket (requests 8374f7f73ebadac0319322d008e30b8e)

## Verification 2026-12-22: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/FIX.1191/563af80e377ddc487c24116516ae0a536aea5ddfceab44a779f06cb79f026e19-2026-12-22-1378-player.png
- <keep>/finds/after-pictures/FIX.1191/63851ac65eb97f77011ebf918095c281b3b16fd32e2c05d046c452cc22689ba9-2026-12-22-1378-overview.png
