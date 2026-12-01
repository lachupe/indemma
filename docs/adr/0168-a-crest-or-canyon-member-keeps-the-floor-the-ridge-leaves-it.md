# 0168 — A crest's or canyon's member keeps the floor the ridge leaves it
Status: accepted
Date: 2026-11-29   Decided by: the user via the coordinator
Tags: land, canyons, bake, heights   Tickets: B7 step 4, FEAT.227

## The user's words
> Not recorded verbatim; the coordinator relayed the choice of option (b) over (a) from the B7 step 3 note, 2026-11-29.

## Context
A crest (a rock ridge) or a canyon narrows its member rooms' stand to the strip or bed on their walled sides
(bake/canyon_planes.py `_take()`, called by bake/crest_planes.py too): a knife ridge is a path, a crevice a slot. The narrowing
cut into the room's core box, but heights.json kept the whole box as `core`, so the ground census read a hollow or a wall where
the room says people stand (B7 step 3: 17 of 23 dry hollows, 11 crest and 6 canyon members, and the stand rows 98041 and 6964;
16437's SW corner was the room's at the stand step and free at the held points).

## Decision
The ridge's or canyon's shape stays as it is. Where the narrowing takes points of a member's core box, the member's core shrinks
to the box of points it still holds (bake/core_claims.py `narrowed()`, the border row or column with fewest kept points peeled
until every point is the room's: `kept_box()`, the same peel the plates already used). heights.json `core` and `inset` are
written from that box, and the room's plate (surface.json `c`, `rim`, `f` at the new middle, `tilt`) moves inside it, as for a
natural room's shrunk core (bake/planes_faces.py, round 4). A core never shrinks under 2 x 2 points: such a member keeps its
core as it was and is listed (planes_faces.json tile rows `cores_narrowed.whole`; the counts `canyons.cores_shrunk`,
`canyons.cores_kept_whole`).

## Why
The room's core is where its people and props stand; it must hold only land at the room's floor. A ridge that narrows the room
is the point of a crest or a canyon, so the record follows the land, not the land the record.

## Consequences
Crest and canyon members' cores in heights.json are smaller where they have walled sides; figures and props stand on the
strip or bed. The doorways between joined cores (bake/doorways.py) read the shrunk boxes. Refines 0054 (crevices and drops
stay sharp): the sharpness is kept and the floor record follows it.

## Alternatives considered
- (a) The narrowing never cuts into the core box (the core kept whole, CORE_KEEP points): rejected; a knife ridge would stand
  about 6 units wide at every member room, no longer a knife.

## Sources
docs/tasks/blocks/BLOCKS.md B7 steps 3 and 4; bake/canyon_planes.py `_shrink_cores()`; bake/core_claims.py; tests/test_core_narrowed.py.
