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

Owned paths: bake/planes/planes_region.py (core_holding_stairs(), core_may_become(), stand_areas_step()'s face cut).

Fact and owner: way.front_stair (FrontStairs); the core: bake/planes/planes_region.py.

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
Commit: none (record only: the cause found, a design question open)
Implemented: none
Validation: the census's own per-bound search (census_room) run on the 16 "at a face" rooms of the current world
Next action: an answer to "## Question", then the core change in bake/planes/planes_region.py, a rule test in
tests/test_front_stair_plates.py, a bake and the census
Blockers / unverified: the answer below; the 3 rooms "held on the landed world" were not read against the stage's own land and face
sides (needs the planes stage run)

## Old bugs check 2026-12-17

Still real on origin/main. The stair_bounds census of the current bake lists 16 rooms "at a face" (field 8, forest 2,
hills 2, rock 3, city 1; 320 unheld in all). The cause: core_may_become in bake/planes/planes_region.py returns None
for a cell outside `within` (the block bound), so a front stair's plate stops at the block's edge and never reaches the
face. Changing that changes how cores grow across the whole planes stage; it is a design step of its own, not a
one-problem fix, so no code was started. Pictures after a fix: any of the 16 census rooms, the stair's side.

## Cause (2026-12-17, fix/977-face-rooms-1217)

The check above names the block bound; it is the cause for 2 of the 16 only. The census files every unheld room with an `at` support as
"at a face" without asking why; its own per-bound search (census_room) on those rooms gives, by the fewest bounds any placement trips:
face+land 5 (105676, 111584, 111823, 111913, 9610), face 3 (120813, 7211, 98500), land 2 (118020, 120996), block+face 1 (103414),
block+core 1 (14417, a frame front), block+core+land 1 (15957), held on the landed world 3 (118313, 120809, 98060). Only 14417 and 15957
have a stair past the block.

The cause: two answers to where the face stands in the room. The way rules stand the stair against the face at the support's `at`
(5.1 units out; the stair's box to 5.3, so with the footing margin the plate must reach 5.8). The planes stage cuts a natural or
cultivated room's core to CORE_KEEP points at the side away from each face side (stand_areas_step(), cut()), so on the face side the
plate's edge stands about a unit from the middle, and the face's slope begins there. core_may_become() then refuses any placement that
moves that side out (the face bound) and any point whose land lies more than a step off the floor (the land bound: the land there is the
face's slope). Lifting the block bound alone holds 2 rooms of 16.

## Question

To hold the stair the plate must pass the face bound and flatten land that today lies more than a step off its floor, and for 14417
and 15957 leave its block. That moves the land the player sees; the ticket says the plate reaches the face but not how.

- A. The stair's face decides that side of the core: a room with a front stair at a face keeps its core reaching the stair (the
  support's `at` plus the footing margin) on the stair's side, in place of the CORE_KEEP cut there; the face bound and the land bound
  are counted from that core, so the face band starts past the stair. Seen: the room's flat floor runs out to the stair along the whole
  side, the cliff steps out to it and its band between this plate and the neighbour's core gets narrower and steeper. One rule, in
  stand_areas_step()'s cut and core_may_become(); a plate stays one box.
- B. A landing: the core stays where the cut puts it, and the plate gets a second box under the stair at the floor reaching the face.
  Seen: a small shelf at the stair, the rest of the cliff as today. Needs a plate of two boxes for box plates (surface.json rim, the
  game's footing check), a wider change.
- C. The footing check of a stair at a face asks no margin on the face side (the opening abuts the face) and the plate reaches `at`;
  with A or B it shortens the reach by the margin plus the 0.2 the box passes `at`. Seen: as A or B, the plate's edge at the face point.
- For the block (14417, 15957): either the core may pass its block on the stair's face side only, into the neighbour's block (the face
  then lies in the neighbour's block), or the way rules' `at` of a support is taken inside the block (the stair moves: against this
  ticket's acceptance and ADR 0287).

Recommendation: A with C (one core box, one rule where the face side is decided, the plate ending at the face point), and the block
bound passed on the stair's face side only. A bake and pictures of 111584 and 120813 (the stair's side) judge it.
