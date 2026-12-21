# 0424 — A front stair at a face: the room's flat ground reaches its foot
Status: superseded by 0497
Date: 2026-12-17   Decided by: the user
Tags: bake, ways   Tickets: FIX.977

## Evidence
The question, 2026-12-17 (FIX.977): "in 16 field or forest rooms beside a cliff, the flat ground of the room stops about 5 m short of
the stair that climbs the cliff ... Which look do you want?"

Chosen: "Flat runs to stair (Recommended)": "The room's flat ground reaches out to the foot of the stair on the cliff side; that cliff
gets a little narrower and steeper there. One rule, smallest change."

## Context
A front stair whose support has a point of its own (a face of the land, a frame front: its `at`) keeps its spot (ADR 0287), and that
spot can lie past the room's block. The planes stage's core stays within its block, so in 16 rooms the flat core stopped short of such a
stair and the stair stood off its plate (`front_stairs_unheld`).

## Decision
For a front stair at a face (way_records.at_a_face()), the room's flat core reaches the stair: the core's sides the stair stands past
move out to the stair plus the footing margin, then a point at a time on those sides until the plate holds it
(bake/planes/planes_region.py core_reaching(), called by core_holding_stairs() with the planes stage's pc.front_stairs_at_face). The
block bound is widened to the reached core; the face bound and the land bound count from it. The core never reaches onto another room's
core: a stair within the margin of another core stays unheld, a layout matter of its own.

The stair itself never moves. The footing margin stays on every side of the stair.

## Why
The user's choice: one rule, smallest change; the cliff beside the stair gets a little narrower and steeper.

## Consequences
Revises ADR 0287 in part: the block is no longer a bound the core cannot pass for a stair at a face. On the 2026-12-17 world the census
(bake/tools/stair_bounds_census.py) finds 15 of the 16 rooms held and names them "held where it reaches its stair"; 14417 (a city frame
front) stays unheld because its stair stands within the margin of 14416's core (its own ticket). The proof is `front_stairs_unheld` in
the package bake. Rule tests: tests/test_front_stair_plates.py. Fact: plate.front_stair (docs/contracts/facts.json).

## Alternatives considered
C, no footing margin on the face side so the plate ends at the face point: not taken. The game's footing check
(PlateRim.opening_on(), WayRules.fit_on_plate()) asks the margin on every side, so a plate short by the margin would be judged not to
hold the stair and the game would move it; C would need the game's check changed with it.

## Sources
FIX.977, ADR 0287, bake/planes/planes_region.py, bake/ways/way_records.py.
