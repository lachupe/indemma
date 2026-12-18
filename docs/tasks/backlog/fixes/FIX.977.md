---
id: "FIX.977"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.977 — A front stair at a face: the plate should reach the face, the stair does not leave it
## Goal and scope

A front stair whose support has a point of its own (a face of the land, a frame front: front_stairs.json `support` `at`) keeps its spot
(ADR 0287): it must not leave the face it climbs. Where that stair reaches past its room's block, no core inside the block holds it and the
planes stage leaves it off its plate. The plate should reach the face; the stair does not leave it. On the 2026-12-07 map the census
(bake/tools/stair_bounds_census.py, reason "at a face") lists 16 unheld rooms; 8 of the 405 stairs FIX.969 would move stand at a face.

Owned paths: bake/planes_region.py (core_holding_stairs(), core_may_become()).

Fact and owner: way.front_stair (FrontStairs); the core: bake/planes_region.py.

## Acceptance

- The census lists no room "at a face": a front stair against a face stands on its plate, the plate reaching the face.
- No stair at a face moves.

## Validation

tests/test_front_stair_plates.py rule tests; the census on the package's bake.

## Decisions and evidence

- 2026-12-07, the Bake reshaping coordinator (FIX.969 review): a support the land owns (a face) does not move, so those stairs keep their
  spot at the face; they are listed by the census with the reason "at a face", not counted as defects of FIX.969's rule; this ticket holds
  the plate's hold at a face.

## Handoff / resume

Updated: 2026-12-17
Commit: none
Implemented: none
Validation: none
Next action: design how a core reaches its face past the block bound (bake/planes/planes_region.py core_may_become), then a bake and the census
Blockers / unverified: a planes design; needs a bake to judge

## Old bugs check 2026-12-17

Still real on origin/main. The stair_bounds census of the current bake lists 16 rooms "at a face" (field 8, forest 2,
hills 2, rock 3, city 1; 320 unheld in all). The cause: core_may_become in bake/planes/planes_region.py returns None
for a cell outside `within` (the block bound), so a front stair's plate stops at the block's edge and never reaches the
face. Changing that changes how cores grow across the whole planes stage; it is a design step of its own, not a
one-problem fix, so no code was started. Pictures after a fix: any of the 16 census rooms, the stair's side.
