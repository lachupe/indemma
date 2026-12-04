---
id: "FIX.890"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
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
