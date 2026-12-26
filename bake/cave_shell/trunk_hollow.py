"""The hollow inside a tree's trunk (fact room.trunk): its width by its room's words, its round section and its plan."""
from __future__ import annotations

from bake.cave_shell.space import PLAN_MOST
from bake.room_rules import trunks

SHARE = {1: 0.84, 0: 0.62, -1: 0.37}
TALL = {True: 0.65, False: 0.8}
BOWL = {True: 0.17, False: 0.04}
WIDTH_LEAST = 5.4
HEIGHT = (3.4, 9.0)
WALL = 1.5
STRAIGHT = 0.999


def dig(place):
    """Gives every trunk room its bore, its floor's bowl and its roof; a room with a way up or down is as wide as the way's seat needs, and
    as high as its words make it."""
    climbed = {row[0] for row in place.vertical}
    for room in place.rooms.values():
        if not room.shell or not room.trunk:
            continue
        lying, across = room.trunk[0], 2.0 * min(room.half)
        said = max(across * SHARE[trunks.size_of_text(room.name, room.desc)], WIDTH_LEAST)
        width = across * PLAN_MOST if room.id in climbed else min(said, across * PLAN_MOST)
        room.bore, room.bowl = width, width * BOWL[lying]
        if room.ceiling <= 0.0:
            room.ceiling = min(max(said * TALL[lying], HEIGHT[0]), HEIGHT[1])


def shape(r):
    """The plan of a trunk room's hollow (StoreyField.make_shape()): a tube along an axis of the grid, else a round chamber."""
    (cx, cy), radius = r.centre, r.bore / 2.0
    along = next((i for i, part in enumerate(r.trunk[1]) if abs(part) > STRAIGHT), None)
    if along is None:
        return True, cx, cy, radius, 0.0, 0.0
    sides = [radius, radius]
    sides[along] = max(radius, r.half[along] * PLAN_MOST)
    return False, cx, cy, *sides, radius


def whole(place, storey):
    """Whether a storey is a tree's trunk and nothing else: its rock is then the trunk's own wood, a wall WALL thick round the hollow."""
    members = place.on(storey)
    return bool(members) and not place.built_on(storey) and all(r.trunk and r.bore for r in members)
