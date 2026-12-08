---
id: "FIX.890"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "efe9e36dbfdb 2026-12-04"
asked_user: "2026-12-08 efe9e36dbfdb 0dabd841fbd08592 the user decided 2026-12-08 to skip pictures for these tickets and take them to his acceptance page"
stage: "user"
---

# FIX.890 — Quarter-cell town rooms share a core point with their neighbour, so their plates still peel (Hobbiton holes, Combe: 2-point cores cut to 1)
## Goal and scope

Town rooms set side by side in a fraction of a cell (Hobbiton's holes at 1/6 x 1/4 cell, Combe's rooms at 1/5 x 1/6) get a flat
core of 2 x 2 fine points, but the core of each one shares a row or column of points with the room beside it. The planes stage gives
each shared point to one of the two (the raster's nearest middle: bake/core_claims.py, FIX.878 leaves this case to the raster), and
round 4b's plate peel (bake/planes_faces.py, plates_on_shared_cores) cuts the other's plate to 1 x 2 or 1 x 1 points. Found by
FIX.878's whole-map measure: 25 built rooms, all of this kind (bake1204's kept planes tiles). Examples:
2429 Tembur's Quality Pet Store (rect 162.0,-76.25 0.167x0.25, core 4180-4182 x 2060-2062) shares a column with 2430 In a Small Hobbit
Hole (4181-4183), which shares one with 2431; 117734 Dirt Road / 117735; 117738 Abandoned Orchard / 117739; 118074 Crossroads of
Combe / 118082, 118139; 118135 Fields of Combe / 118136, 118137; 118154 Cow Shed, 1 x 1 left.

Cause: the block a room's core starts from is sized in bake/fine.py fine_field(): grid.fine_points() of the rect, and a rect under
2 points on an axis (a sixth of a cell is 1.33 points, FINE 8) is widened to 2 points round its centre, with no regard for the
room beside it. Two neighbours 1.33 points wide then take 2 points each over 2.67 points of land: one point is in both blocks
(fine_field() even records the pair in its `overlaps`). heights.json `core` (fine_field(): the block less the band insets, 0 here)
carries that overlap into the planes stage. The 2-point floor is the stand step's least (core_claims.MIN_SIDE).

Fact and owner: room.stand_points (docs/contracts/facts.json), owner bake/core_claims.py; the block's size is decided in
bake/fine.py fine_field() (no fact row yet; add one with the fix).

## Acceptance

- No two rooms' core blocks overlap where their rects do not overlap: rooms too small for 2 points each on the fine grid are sized
  as one rule decides (a shared stand, a finer grid for the town's plot, or a plate that is not peeled by a neighbour's point), in
  one place, not per room.
- The quarter-cell rooms' plates hold their figures and ways (no plate under 2 points a side from this cause).

## Validation

A synthetic test: two rects of a sixth of a cell side by side keep disjoint cores or unpeeled plates. Whole map: the round 4b
peel replay over a bake's kept planes tiles (FIX.878's peels_after.py, in the storage scratch folder fix878) shows none of these left.

## Decisions and evidence

Found 2026-12-04 by FIX.878 (branch fix/town-core-878), its Slice 1 measure: of 48 built rooms still peeled after that fix, 25 are
these. Read from storage/release-keep/20261204-104439.h7QH/planes2.

## Handoff / resume

Updated: 2026-12-04 (Europe)
Commit: none
Implemented: nothing yet
Validation: none
Next action: choose the rule for rooms narrower than two fine points (in fine_field()) and write the synthetic test
Blockers / unverified: whether the client needs a 2 x 2 plate for these rooms at all (their ways and figures) is not checked

Slice 1 (2026-12-04, branch wide2/cities): cause confirmed. bake1204's planes tiles: 2429/2430/2431 (rects 1/6 cell, 1.33 points)
have cores 4180-4182, 4181-4183, 4182-4184; Combe's 0.2 x 1/6 rooms 4608-4610 / 4609-4611 and rows 2058-2060 / 2057-2059. Disjoint
2 x 2 cores cannot exist there (six Hobbit holes in a cell's 8 points), so the rule is the shared stand: the widening moved into
bake/core_claims.py stand_block() (fine_field() calls it, its own copy deleted), and widened_mates() names the rooms whose core shares
points with a room's while their rectangles share no land (only the widening makes that; rectangles touching within TOUCH 1e-3
cells count as touching, the layout's float32 edges overlap by 1e-5). own_points() (round 4b's peel) counts their points as the
room's own: neither plate is peeled by the other; the raster still gives the land point to one. Fact row room.stand_points widened
(fine.py a reader). Test: tests/test_core_claims.py WidenedNeighbours (three float32 sixths side by side, either raster order: every
plate 2 x 2; overlapping rects and whole cells are no mates).
Measure (FIX.878's replay with the new own_points, on bake1204's kept planes2 tiles): built rooms peeled 48 -> 24 (all 24 quarter-cell
town rooms healed: 2429, 2430, 117734-117872, Combe's 118073-118158; none newly peeled; no 2 x 2 built room left peeled); natural and
cultivated 54 -> 54. plate_nowhere: none of the healed rooms has a plate-fitted way, so the estimate stays FIX.878's 12 (ratchet 14
untouched).
NEEDS BAKE: the planes report's plates_on_shared_cores count; bake_ways' plate_nowhere (expect 12, from FIX.878).

## Retake 2026-12-07

The verifier could not answer from the pictures (tools/verify_tickets.py apply): All 12 pictures are night. In 2429 Tembur's Pet Store, 2430 Small Hobbit Hole and 117734 Dirt Road the tiny floors are too dark and small to tell whether each floor is whole or cut back by its neighbour.
Missing view: Daylight, close and steep from above at low height, over Hobbiton 2429, 2430 and 2431 side by side, and over Bree's 117734 and 117735: each room's floor should be seen whole up to its walls or edges, with no strip of the neighbour's land through it.

## Retake 2026-12-08

The verifier could not answer from the pictures (tools/verify_tickets.py apply): Hobbiton too dark to read, not daylight: 2429 and 2430 (all 8 pictures) are dusk-dim (mean brightness about 41 against about 105 for 117734), and 2431 has no pictures. Brightened, 2429-close shows the walled yard and 2430-close shows its floor only as a narrow grey strip between the cream walls (about a fifth of 2429's width), which may be the cut plate or just the hole's passage; it cannot be judged at this light. Bree 117734 is daylight and readable: in 117734-close the room plates beside the Dirt Road read as whole flat rectangles up to their edges with no strip of neighbouring land through them, but dark-blue strips flank the houses south and north-east of the road (long house south of the road, house at top right), unexplained; 117735 has no own pictures
Missing view: Hobbiton in real daylight (check the light; these came out dusk-dim at '#hour 12.5'): close view steep from above at low height over 2429, 2430 and 2431 side by side, plus 2430 and 2431 each on its own close; Bree 117735 close from above beside 117734, so each quarter-cell floor can be seen whole up to its walls or edges and the dark-blue strips beside the houses of 117734-close can be told apart from a neighbour's land
