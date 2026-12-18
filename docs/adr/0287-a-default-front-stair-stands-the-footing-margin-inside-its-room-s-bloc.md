# 0287 — A default front stair stands the footing margin inside its room's block
Status: accepted, revised in part by 0424
Date: 2026-12-07   Decided by: the Bake reshaping coordinator (FIX.969 review, relayed by the laptop coordinator)
Tags: bake, ways   Tickets: FIX.969

## The words
> FIX.969 rule as given: the DEFAULT front-stair spot stands the footing margin inside its room's block (293 stairs move inward, 0.2
> median, 1.18 at most); "held" and the bounds stay; owner the rules' default spot (way rules / FrontStairs), one place; rule test: a
> default spot plus its footing margin lies inside the block

## Context
A front stair (FrontStairs, front_stairs.json) never moves: the planes stage makes its room's flat core where it stands
(bake/planes_region.py core_holding_stairs()), within the bounds every core keeps (its own block, its faces, the other cores, a step of
land). The rules' default spot stood most front stairs a little past the room's block: on the 2026-12-07 map, 293 of 329 front stairs
reached over the block's edge once the game's footing margin (RoomGround.HOLE_MARGIN) was added, by 0.20 median and 1.18 at most. No core
inside its block can hold such a stair, so 326 rooms were left with their front stairs off their plate.

## Decision
FrontStairs.inside_block() is the one place: when the edge step writes a front stair (FrontStairs.room_records()), a spot the rules
chose (not a hand's) is moved inward, the least, until the stair's box (a way down's opening, a way up's footprint: the record's
`opening_off` / `footprint_off`, WayRecords.stand_box()) plus HOLE_MARGIN lies inside the room's block (its rectangle in the edge table's
frame, `dims` x Grid.SIZE). "Held" and the core's bounds stay as they are.

A default spot moves only together with what the stair leans on (the bake coordinator, 2026-12-07: "a default spot moves inward only
together with what the stair leans on"). A support the rules place from the spot (a tree, a rope's opening it hangs from, the way's own
model) carries no point of its own: it is decided from the spot, so it follows the moved spot. A support with a point of its own (a face
of the land, a frame front: its `at`) does not move, so that stair keeps its spot at the face (way_records.at_a_face()); its room's core reaches it (revised in part by
ADR 0424, FIX.977).

## Why
The block is a bound the core cannot pass, save for a stair at a face (revised in part by ADR 0424: the core reaches that stair); the
stair is the one thing that never moves. A stair the rules place past the block can never
stand on its plate, so the rules' spot moves, once, where the spot is decided.

## Consequences
293 front stairs move inward (0.2 median, 1.18 at most); the planes report's `front_stairs_unheld` should fall near zero for the block
reason (census: bake/tools/stair_bounds_census.py). A hand's spot is the hand's. Rule check: tests/test_front_stairs.py.
