"""A portal with no footprint of its own keeps its door's works to a mouth in the face (bake/edges/door_sites.py out_reach()): the caves in the
Stone Bridge's canyon walls (115325 and 115326 west, Southern Mirkwood) stand inside their rooms against the side, and their niche, opening
and threshold dug 6 units into 115360 and 115361 on the ridge past it, to 2 units of their middles (the user, 2026-10-25: "Canyon of
115360 is still way too wide and goes too deep into the neighbour rooms ... it goes up to MIDDLE of the room").

    python3 -m unittest tests/test_inside_doors.py
"""
import os
import sys
import unittest

import numpy as np

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from bake.edges import door_sites  # noqa: E402


class OutReach(unittest.TestCase):
    def test_into_a_footprint_as_before(self):
        self.assertEqual(door_sites.out_reach([[516, -151]], door_sites.DOOR_FADE), (door_sites.DOOR_OUT, door_sites.DOOR_OUT + door_sites.DOOR_FADE))

    def test_without_one_a_mouth_its_fade_included(self):
        start, end = door_sites.out_reach([], door_sites.DOOR_FADE)
        self.assertEqual(end, door_sites.DOOR_OUT_INSIDE)
        self.assertLessEqual(start, end)
        self.assertGreaterEqual(start, 0.0)


class Threshold(unittest.TestCase):
    """The threshold's weight past the side of a door on 115325's west side (x 515.5): nothing at 4 units out without a footprint, whole
    there with one."""

    def weight_out(self, cells, out_units):
        door = {"side": "west", "x": 515.5, "y": -151.0, "cells": cells}
        xs = np.array([515.5 - out_units / 16.0])
        ys = np.linspace(-151.05, -150.95, 5)
        weight, _out = door_sites.threshold(door, xs, ys)
        return float(weight.max())

    def test_inside_door_stops_short_of_the_room_past_the_side(self):
        reach = door_sites.DOOR_OUT_INSIDE + 1.5 * door_sites.DOOR_WANDER
        self.assertEqual(self.weight_out([], reach + 0.1), 0.0)

    def test_a_footprint_door_still_reaches_into_it(self):
        self.assertGreater(self.weight_out([[515, -151]], 4.0), 0.5)


class LevelledSpaceDoor(unittest.TestCase):
    """A door of a space the bake levelled (FIX.366) meets the land outside at the level the room is shipped at, not the plane the first
    solve gave it: the join holds the threshold on the rooms with write_levels() applied (3985 east, Fornost: plane 14.27, level 12.45)."""

    def test_the_threshold_is_held_at_the_level_not_the_plane(self):
        sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "tools"))
        import room_planes
        box = {"west": 0, "east": 9, "south": 0, "north": 9}
        land = np.full((10 * door_sites.FINE, 10 * door_sites.FINE), 14.27)
        rooms_doc = {"r": {"floor": 14.27, "core": [20, 22, 36, 38], "inset": [0, 0, 0, 0]}}
        door = door_sites.doors_of([{"space": "s", "room": "r", "side": "east", "display": "portal", "icon": "waymark", "cells": []}],
                              {"r": (2.0, 4.5, 1.0, 1.0)})
        wet = np.zeros(land.shape, bool)
        saved = dict(room_planes.LEVELS)
        room_planes.LEVELS.clear()
        room_planes.LEVELS["r"] = (12.45, 12.45, None)
        try:
            room_planes.write_levels(rooms_doc)
        finally:
            room_planes.LEVELS.clear()
            room_planes.LEVELS.update(saved)
        self.assertEqual(rooms_doc["r"]["floor"], 12.45)
        self.assertTrue(door_sites.faults(land, box, door, rooms_doc, wet))
        door_sites.hold(land, box, door, rooms_doc, wet)
        self.assertEqual(door_sites.faults(land, box, door, rooms_doc, wet), [])


class MouthLandKept(unittest.TestCase):
    """FEAT.224 (E7: one owner of the land behind a room): a door's threshold never levels a cave mouth's own land (bake/planes/mouth_land.py's
    footprint, `keep`), and the door check does not read it: the face the mouth stands in stays, past the seat, inside the threshold."""

    def test_the_hold_leaves_the_mouths_land_and_the_check_skips_it(self):
        box = {"west": 0, "east": 9, "south": 0, "north": 9}
        land = np.full((10 * door_sites.FINE, 10 * door_sites.FINE), 5.0)
        rooms_doc = {"r": {"floor": 5.0, "core": [20, 22, 36, 38], "inset": [0, 0, 0, 0]}}
        door = door_sites.doors_of([{"space": "s", "room": "r", "side": "east", "display": "portal", "icon": "cave", "cells": [[3, 5]]}],
                              {"r": (2.0, 4.5, 1.0, 1.0)})
        wet = np.zeros(land.shape, bool)
        keep = np.zeros(land.shape, bool)
        keep[:, int(3.5 * door_sites.FINE):] = True               # the mouth's face: the cell east of the side
        land[keep] = 9.0
        before = land.copy()
        self.assertEqual(door_sites.faults(land, box, door, rooms_doc, wet, keep=keep), [])
        door_sites.hold(land, box, door, rooms_doc, wet, keep=keep)
        self.assertTrue(np.array_equal(land[keep], before[keep]))
        self.assertTrue(door_sites.faults(land, box, door, rooms_doc, wet), "without the mask the face is in the threshold")


class NearerDoorMayNotHold(unittest.TestCase):
    """pkg-1112h5's release verify (107795 east, 1.47 under its floor): two rooms of a miniature half a cell apart, each with a door on its
    east side. Where two thresholds meet the nearer door wins a point (thresholds()), but a point in the other room's core margin is one
    the nearer door may not hold (Blocks): it falls to the other door, so every point of a threshold is held by some door, and the check
    that leaves a laid cave mouth's door out (bake/tools/verify.py) finds the other's threshold whole. The rooms as that bake had them."""

    BOX = {"west": 540, "east": 546, "south": -80, "north": -74}
    DOORS = [{"space": "s", "room": "107793", "side": "east", "icon": "", "x": 543.5, "y": -76.25, "cx": 543.0, "cy": -76.25, "cells": []},
             {"space": "s", "room": "107795", "side": "east", "icon": "", "x": 543.5, "y": -76.75, "cx": 543.0, "cy": -76.75, "cells": []}]
    ROOMS = {"107793": (8.5336, [27, 30, 21, 23]), "107795": (9.0642, [26, 29, 25, 27]), "107791": (8.4469, [32, 35, 17, 19]),
             "107792": (8.4477, [29, 32, 17, 19]), "107804": (7.0707, [26, 29, 29, 31]), "107494": (14.7176, [34, 37, 26, 30])}

    def test_a_point_the_nearer_door_may_not_hold_is_the_others(self):
        rooms_doc = {k: {"floor": f, "core": c, "inset": [0, 0, 0, 0]} for k, (f, c) in self.ROOMS.items()}
        land = np.full((7 * door_sites.FINE, 7 * door_sites.FINE), 9.0)
        land[24, 29] = 7.59                                  # in 107795's core margin, nearer 107793's door
        wet = np.zeros(land.shape, bool)
        door_sites.hold(land, self.BOX, self.DOORS, rooms_doc, wet)
        self.assertEqual(door_sites.faults(land, self.BOX, self.DOORS[1:], rooms_doc, wet), [], "107795's door, 107793's a laid mouth")
        self.assertEqual(door_sites.faults(land, self.BOX, self.DOORS, rooms_doc, wet), [])


if __name__ == "__main__":
    unittest.main()
