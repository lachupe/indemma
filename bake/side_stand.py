"""Whose a side's wall is (B5 step 4, one rule for every side, scaled or full-scale, course or kit): ownership only, no height. What a wall
stands ON is the support surface (bake/support.py, FIX.792): Stood, stand(), lifted() and high_over(), which laid a course at a room's floor
NUMBER over fallen land, are gone. The rule of ownership:

  one floor      the rooms of the side agree within FLOOR_AGREE (or only one has a floor): the wall stands at it;
  a drop         the rooms' floors differ by FACE_STEP or more: the HIGHER room owns the wall, laid at its floor (the lower room's side is
                 closed by the face between the floors, RoomFaces);
  a step         they differ by less than FACE_STEP but more than FLOOR_AGREE: each room has its own wall at its own floor, two courses.

side_small.lay() reads it for a room drawn smaller than its cell, side_pieces.run() for a full room's course, side_kits.tiers() for a kit wall's
tiers. Where a room has no floor (None) the side keeps the land at its line, as before."""
from __future__ import annotations

FACE_STEP = 3.0             # a floor this much higher across a line stands as a face (bake/shape_checks.py, tools/side_closers_census.py read this one)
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


def courses_of(world, e):
    """courses() of edge `e`'s rooms in `world`."""
    return courses(floors_of(world, e))
