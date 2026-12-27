---
id: "FIX.1699"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "Bugfixing"
verification: {"visual": "17823 and the west wall of 93651: no grass blade stands on the floor or in the wall"}
topic_plan: "self"
fast_check: "cover_house_floor_smoke"
deep_check: "landing gate and the picture or count named in the verification"
landed: "998bd72b6a80 2026-12-25"
landed_work: "3147217ec4eb"
requests: []
dropped_requests: ["FIX.1685"]
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-27", "sha": "049c22b380", "verdict": "land", "check": ["cover_house_floor_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-66.md", "landed": "998bd72b6a80 2026-12-25", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-27"
---

# FIX.1699 — Grass tufts draw through house floors (17823, 93651 west wall)
## Goal and scope

Request: found by the review of FIX.1685's pictures, not a user report.
Outcome: grass tufts appear through the floor of room 17823 and at the west wall of 93651. FIX.1685's cause (a held room's land left under its floor) may not explain them: they are not seen in the top-down depth probe pictures of 93651. Find the cause and fix it.
Depends on: FIX.1685.
Related: FIX.717 (tufts draw black in the Compatibility renderer) is about their colour, not their place.
Constraints: hidden ways stay hidden.

Fact and owner: no new fact; owner to be found (the tuft scatter on the land, and which cells it skips under a room).

## Acceptance

- No grass tuft is seen above a house floor in 17823 or at the west wall of 93651.

## Validation

One rented picture run of both rooms, opened and described, before and after.

## Decisions and evidence

Cause unproved. Pictures are in the review of FIX.1685.

## Handoff / resume

Updated: 2026-12-25
Commit: none
Implemented: nothing yet
Validation: none
Next action: Take pictures of 17823 and 93651 and find which layer owns the tufts.
Blockers / unverified: cause unproved

## Bugfixing 12-25: reproduced on main

On main 9ca867ced6 blades stand on the floor of 17823 in the back left corner and along the left wall; with the cover layer hidden they are gone (storage/topics/bugfixing-1224b/1699-corner.png). So FIX.1685 did not cure it, and the owner is the cover layer (CoverPlan.plan_tufts, CoverClutter.clear_of). The report of a first worker that it is not reproduced was wrong.

## Independent review 2026-12-25 · 998bd72b6a80 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: 998bd72b6a80
- verdict: land
- check: cover_house_floor_smoke
- source: storage/topics/bugfixing-1224b/review-independent-1699.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Capture

Capture rooms: 17823, 93651

## Independent review 2026-12-27 · 998bd72b6a · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: 998bd72b6a
- verdict: land
- check: cover_house_floor_smoke
- remaining: pictures of 17823 and 93651
- source: storage/topics/bugfixing-1224b/review-independent-66.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Pictures on main 27 Dec

17823 and 93651 west: no grass comes through the floors. (main 049c22b380, storage/topics/bugfixing-1224b/seen-close-1.png; seen by the session Bugfixing.)

## Independent review 2026-12-27 · 049c22b380 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: 049c22b380
- verdict: land
- check: cover_house_floor_smoke
- source: storage/topics/bugfixing-1224b/review-independent-66.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Request link 2026-12-27

Found by the review of FIX.1685's pictures, not the user's request; the cause was the cover layer, another owner. (requests none. dropped FIX.1685, which held camera in room 93651 at 3552.48:14.99:2198.64:331:57.9)

## Independent review 2026-12-27 · 049c22b380 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: 049c22b380
- verdict: land
- check: cover_house_floor_smoke
- source: storage/topics/bugfixing-1224b/review-independent-66.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
