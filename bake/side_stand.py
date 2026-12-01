"""The floor a side's wall stands at (B5 step 4, one rule for every side, scaled or full-scale, course or kit):

  one floor      the rooms of the side agree within FLOOR_AGREE (or only one has a floor): the wall stands at it;
  a drop         the rooms' floors differ by FACE_STEP or more: the HIGHER room owns the wall, laid at its floor (the lower room's side is
                 closed by the face between the floors, RoomFaces);
  a step         they differ by less than FACE_STEP but more than FLOOR_AGREE: each room has its own wall at its own floor, two courses.

side_small.lay() reads it for a room drawn smaller than its cell, side_pieces.run() for a full room's course, side_kits.tiers() for a kit wall's
tiers. Where a room has no floor (None) the side keeps the land at its line, as before."""
from __future__ import annotations

import numpy as np

FACE_STEP = 3.0             # a floor this much higher across a line stands as a face (bake/shape_checks.py, tools/side_closers_census.py read this one)
HIGH_OVER = FACE_STEP       # B5 step 5: a room's own floor this much over the land at its line is not the land's (a tower's upper storey over the cell's one levelled floor)
FLOOR_AGREE = 0.3           # the rooms of a shared side stand at one floor when their drawn floors are this close (units)


def courses(floors):
    """The floors a side's courses stand at, from the drawn floors of its rooms (the side's own room first; None for a room with no floor): [] where
    a room has none (the land), [floor] where the rooms agree or the higher owns the wall, [lower, higher] where each has its own."""
    if not floors or any(f is None for f in floors):
        return []
    lo, hi = min(floors), max(floors)
    if hi - lo <= FLOOR_AGREE:
        return [float(floors[0])]
    if hi - lo >= FACE_STEP:
        return [float(hi)]
    return [float(lo), float(hi)]


def floors_of(world, e):
    """The drawn floor of each room of edge `e` in `world` (world["rooms"], drawn_floors()), the side's own room (a) first; None for a room with none.
    [] for no edge."""
    from bake import side_small
    if not e:
        return []
    rooms = world.get("rooms") or {}
    return [(rooms.get(r) or {}).get("floor") for r in sorted(side_small.rooms_of(e), key=lambda r: r != e.get("a"))]


def differ(world, e):
    """Whether edge `e`'s rooms stand on different floors (more than FLOOR_AGREE apart): a wall shared by two floors, where the rule moves the wall off
    the land."""
    floors = floors_of(world, e)
    return bool(floors) and all(f is not None for f in floors) and max(floors) - min(floors) > FLOOR_AGREE


def courses_of(world, e):
    """courses() of edge `e`'s rooms in `world`."""
    return courses(floors_of(world, e))


def high_over(ground, g, floors):
    """Whether a side of ONE floor (`floors`, floors_of(): one room, or rooms that agree) stands HIGH_OVER or more over the land at its line's middle:
    a room stacked over another on one cell (17767..17770, the Unstable Watchtower 14411: a tower's storeys over the floor the cell's land is levelled
    to) has no land at its own floor, the wall stands at it. Rooms that agree on a lower floor keep the land they are levelled to."""
    if not floors or any(f is None for f in floors) or max(floors) - min(floors) > FLOOR_AGREE:
        return False
    x, y = g.xy(g.L / 2.0, 0.0)
    return float(floors[0]) - float(ground.at(x, y)) >= HIGH_OVER


class Stood:
    """`ground` with the side's course standing level at `floor`: a wall laid for a room stands on that room's floor, not on the land or a lower
    neighbour's floor at the line. Reads the rest of the ground (water, cuts, a frame's water and pits) from `ground`."""

    def __init__(self, ground, floor):
        self.ground, self.floor = ground, float(floor)
        self.land_of = ground           # the land the wall stands over (side_census.gaps_of(): its unwalkable spans close the side whatever the wall stands on)

    def __getattr__(self, name):
        return getattr(self.ground, name)

    def at(self, X, Y):
        return np.full(np.shape(np.asarray(X, float)), self.floor)

    def water_at(self, X, Y):
        """The water's sheet as far over `at()` as it is over the land there (side_small.Scaled.water_at() the same): the depth of the water over the land
        under the wall (side_water.in_water(), T9)."""
        return self.at(X, Y) + (self.ground.water_at(X, Y) - self.ground.at(X, Y))


def lifted(ground, g, world, e):
    """`ground` for a kit wall (side_kits.lay(), which reads the floors itself from the ground at each room's side): Stood where the side is ONE
    room's wall standing HIGH_OVER or more over its land (high_over()), else `ground`. A wall of two rooms keeps side_kits.tiers()' rule."""
    floors = floors_of(world, e) if e and e.get("kind") in ("closed", "void") and len(floors_of(world, e)) == 1 else []
    return stand(ground, g, world, e) if high_over(ground, g, floors) else ground


def stand(ground, g, world, e, course=0, wall=True):
    """`ground` for edge `e`'s side `g` laid at its `course`-th floor (courses_of()): Stood where its rooms stand on different floors (a wall shared by
    two floors; rooms that agree keep the land they are levelled to), unless the land at the side's middle is already at that floor (within
    FLOOR_AGREE) or is water (a water side's floor is its bed's: the water sheet decides what stands there). `wall`: the side is a built wall (a
    drystone or ruined wall); a natural course (a hedge, a forest's edge, a bank) over a step under FACE_STEP stays on the land between the floors."""
    floors = floors_of(world, e) if e and e.get("kind") in ("closed", "void") else []      # a way through the line (a climb) stands on the land it climbs
    if not floors or any(f is None for f in floors):
        return ground
    differ = max(floors) - min(floors) > FLOOR_AGREE
    if not differ and not getattr(ground, "rooms_flat", False) and not high_over(ground, g, floors):
        return ground           # rooms that agree keep the land they are levelled to (unless their floor stands HIGH_OVER it: high_over()); in a frame the lower floor beside the line wins on it: not the room's own
    if differ and not wall and max(floors) - min(floors) < FACE_STEP:
        return ground
    stands = courses(floors)
    floor = stands[min(course, len(stands) - 1)]
    x, y = g.xy(g.L / 2.0, 0.0)
    if abs(float(ground.at(x, y)) - floor) <= FLOOR_AGREE or np.isfinite(float(ground.water_at(x, y))):
        return ground
    from bake import side_water
    if side_water.closed_at(ground, np.array([x]), np.array([y]))[0] != 0:
        return ground
    return Stood(ground, floor)
