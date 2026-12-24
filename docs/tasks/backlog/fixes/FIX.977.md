---
id: "FIX.977"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "5810bab2ce 2026-12-17"
visual_proof: {"landed": "5810bab2ce 2026-12-17", "scope": "85d11fb6f5e10ee9bbb70d0c173b0e7a428f88f0328d7f4e9a389b256351aeb0", "cameras": [], "pictures": ["<keep>/finds/after-pictures/FIX.977/2026-12-24-111584-play-north.png", "<keep>/finds/after-pictures/FIX.977/2026-12-24-111584-play-south.png", "<keep>/finds/after-pictures/FIX.977/2026-12-24-111584-overview.png", "<keep>/finds/after-pictures/FIX.977/2026-12-24-111584-close.png", "<keep>/finds/after-pictures/FIX.977/2026-12-24-120813-play-north.png", "<keep>/finds/after-pictures/FIX.977/2026-12-24-120813-play-south.png", "<keep>/finds/after-pictures/FIX.977/2026-12-24-120813-overview.png", "<keep>/finds/after-pictures/FIX.977/2026-12-24-120813-close.png", "<keep>/finds/after-pictures/FIX.977/2026-12-24-9610-play-north.png", "<keep>/finds/after-pictures/FIX.977/2026-12-24-9610-play-south.png", "<keep>/finds/after-pictures/FIX.977/2026-12-24-9610-overview.png", "<keep>/finds/after-pictures/FIX.977/2026-12-24-9610-close.png"], "condition": null, "head": "8cbc59f499b7aeb78846c4bc0c247c001f502750", "reason": "yes: all three rooms show the front stair held on its room's flat plate at the face, the plate reaching the face and the stair staying on it"}
user_word: {"quote": "Close the tickets that passed verification.", "day": "2026-12-24", "source": "the user to the verification session, after its report of the tickets that passed the screenshot check", "recorded_by": "98eadd96-ad25-5797-8023-ee0843e66119"}
closed: "2026-12-24"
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

- A front stair against a face stands on its plate, the plate reaching the stair (ADR 0424). The proof is `front_stairs_unheld` in
  the package's bake, not the census's labels (its "at a face" reason is gone).
- Boundary: 14417 (city, a frame front) stays unheld, its stair within the footing margin of 14416's core; it is FIX.1232.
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
Commit: fix/977-face-rooms-1217 (the rule below)
Implemented: option A with the face side's block exception (core_reaching()); C not taken (see "## Fix")
Validation: tests/test_front_stair_plates.py AtAFace; the census on the current world: 15 of the 16 held where the core reaches the stair
Next action: a bake of the planes stage and the census on it; pictures of the stair's side of 111584, 120813, 9610
Blockers / unverified: no bake run (the stage's own land and face sides, the rooms it now flattens); 14417 stays unheld (its stair
stands within the margin of 14416's core)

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

## The user's answer 2026-12-17

Asked: in 16 field or forest rooms beside a cliff, the flat ground of the room stops about 5 m short of the stair that climbs the cliff.
Which look do you want? Chosen: "Flat runs to stair (Recommended)": "The room's flat ground reaches out to the foot of the stair on the
cliff side; that cliff gets a little narrower and steeper there. One rule, smallest change."

## Fix (2026-12-17, fix/977-face-rooms-1217)

Recorded as ADR 0424 (revises ADR 0287 in part). 14417 split off as FIX.1232.

core_holding_stairs() takes the room's stairs at a face (way_records.front_stair_boxes(at_face=True), at_a_face() moved there from
front_stairs.py; the planes stage's pc.front_stairs_at_face) and starts from core_reaching(): the core's sides that such a stair stands
past move out to the stair plus the footing margin, then a point at a time on those sides (all, or the one that suffices) until the plate
holds it, the eased rim falling short at a corner. The face bound and the land bound count from that core, its block widened to it; it
never reaches onto another room's core. The old path, those bounds counted from the CORE_KEEP-trimmed core for a stair at a face, is gone.
The census asks such rooms from the reached core as the stage does, and names "held where it reaches its stair" and "reaches another core".

On the current world: 15 of the 16 held (103414, 105676, 111584, 111823, 111913, 118020, 118313, 120809, 120813, 120996, 15957, 7211,
9610, 98060, 98500); 14417 (city, a frame front) reaches 14416's core within the margin: left unheld, a layout matter.

C (no footing margin on the face side) not taken: the game's footing check (PlateRim.opening_on(), WayRules.fit_on_plate()) asks the
margin on every side, so a plate short by the margin would be judged not to hold the stair and the game would move it; C needs the game's
check changed with it, a ticket of its own. The plate reaches the margin past the stair instead.

Why the stage refused 118313, 120809 and 98060 that the landed world holds: not read (needs a planes stage run, a bake).

## Reconciled 2026-12-18 (Stabilize)

Verification, not closed. The fix (a front stair at a face: the core reaches it, ADR 0424) is on origin/main 0d0c5365d3 and inside the release bake of bake1218b (b8e0ca24d7, 2026-12-18 11:53)
(5810bab2ce, 01093c9ec5; branch tip b13e86fee7 only merges main). `Refs:` only, so no `landed:`: capture by id. Review:
<storage>/ticket-analysis-1216/review-977.md (FIX answered by ADR 0424 and the split of 14417 to FIX.1232).
Look at: the front stairs of 111584, 120813 and 9610 stand on their room's plate with its footing margin, no stair off the plate.
14417 is FIX.1232.
Capture rooms: 111584, 120813, 9610

## Audit 2026-12-20

Recorded verified ancestor `5810bab2ce` (ADR 0424, on `origin/main` in `bake1218b`) and staged `shots` for picture verification.

## Verification 2026-12-24: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/FIX.977/2026-12-24-111584-play-north.png
- <keep>/finds/after-pictures/FIX.977/2026-12-24-111584-play-south.png
- <keep>/finds/after-pictures/FIX.977/2026-12-24-111584-overview.png
- <keep>/finds/after-pictures/FIX.977/2026-12-24-111584-close.png
- <keep>/finds/after-pictures/FIX.977/2026-12-24-120813-play-north.png
- <keep>/finds/after-pictures/FIX.977/2026-12-24-120813-play-south.png
- <keep>/finds/after-pictures/FIX.977/2026-12-24-120813-overview.png
- <keep>/finds/after-pictures/FIX.977/2026-12-24-120813-close.png
- <keep>/finds/after-pictures/FIX.977/2026-12-24-9610-play-north.png
- <keep>/finds/after-pictures/FIX.977/2026-12-24-9610-play-south.png
- <keep>/finds/after-pictures/FIX.977/2026-12-24-9610-overview.png
- <keep>/finds/after-pictures/FIX.977/2026-12-24-9610-close.png

## Closed by the user, 2026-12-24

> Close the tickets that passed verification.

Source: the user to the verification session, after its report of the tickets that passed the screenshot check. Recorded by 98eadd96-ad25-5797-8023-ee0843e66119.
