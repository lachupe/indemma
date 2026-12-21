# 0497 — A front stair stands inside its room's block, or the room's flat ground reaches it at a face
Status: accepted
Date: 2026-12-21; decisions of 2026-12-07 and 2026-12-17   Decided by: the Bake reshaping coordinator (0287), the user (0424)
Tags: bake, ways   Tickets: FIX.969, FIX.977

Note: Accepted (merges accepted decisions; no new decision).

## Evidence
FIX.977, the option the user chose: "Flat runs to stair (Recommended)": "The room's flat ground reaches out to the foot of the stair on
the cliff side; that cliff gets a little narrower and steeper there. One rule, smallest change."

## Context
The planes stage makes a room's flat core where its front stair stands and never moves the stair. Default spots stood past the room's
block, so no core could hold them.

## Decision
- `FrontStairs.inside_block()` is the one place: when the edge step writes a front stair, a spot the rules chose moves inward, the least,
  until the stair's box (a way down's opening, a way up's footprint) plus `HOLE_MARGIN` lies inside the room's block. (from 0287)
- A hand's spot does not move. (from 0287)
- A default spot moves only together with what the stair leans on. A support placed from the spot (a tree, a rope's opening, the way's own
  model) follows it. A stair whose support has a point of its own (`at`: a face of the land, a frame front) keeps its spot. (from 0287)
- At such a face the room's flat core reaches the stair instead: the sides the stair stands past move out to the stair plus the footing
  margin, then a point at a time until the plate holds it. The block bound widens to the reached core, and the face and land bounds count
  from it. (from 0424)
- The core never reaches onto another room's core. A stair within the margin of another core stays unheld, a layout matter. (from 0424)
- The footing margin stays on every side of the stair. (from 0424)
- Every other bound of a core stays: its own block, its faces, the other cores, a step of land. (from 0287)

## Why
The stair never moves once placed, so its spot must be one a core can hold. (from 0287) At a face the user chose the smallest change.

## Consequences
The planes report's `front_stairs_unheld` counts what is left. 14417 stays unheld beside 14416's core (its own ticket). (from 0424)
Checked by tests/test_front_stairs.py and tests/test_front_stair_plates.py.

## Alternatives considered
No footing margin on the face side: the game's footing check asks the margin on every side and would move the stair. (from 0424)

## Replaces
- 0287: carried. Dropped: the block as a bound for a stair at a face (replaced by 0424); move counts of 2026-12-07.
- 0424: carried whole.

## Sources
FIX.969, FIX.977; bake/planes/planes_region.py `core_reaching()`, bake/ways/way_records.py `at_a_face()`; fact row `plate.front_stair`.
