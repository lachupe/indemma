"""FIX.618 (a): a hand set_in's side in the planes (tools/room_planes.py solve()) and on the land made (bake/ground_spikes.py set_in_unmet()).

    python3 -m pytest tests/test_set_in_sides.py -q
"""
from __future__ import annotations

import os
import sys
import unittest

os.environ.setdefault("PYTHONHASHSEED", "0")          # room_planes imports planes_faces, which asserts the bake's pin
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT, os.path.join(ROOT, "tools")]

import numpy as np  # noqa: E402


def solve(rooms, slope, side_facts=None):
    """The planes of a made-up map over a base that rises `slope` units a cell to the east."""
    from bake import surface_bake as sb
    import room_planes as rp
    box = {"west": 0, "east": 10, "south": 0, "north": 10}
    inputs = sb.synthetic(box, rooms, land=10.0)
    coarse = inputs["coarse"]
    cols = coarse.shape[1]
    ramp = 10.0 + slope * (np.arange(cols, dtype=np.float32) / cols) * (box["east"] - box["west"] + 1)
    inputs["coarse"] = np.broadcast_to(ramp, coarse.shape).astype(np.float32).copy()
    inputs["fine_old"] = np.repeat(np.repeat(inputs["coarse"], 4, 0), 4, 1).astype(np.float16)
    return rp.solve(inputs, {}, set(), side_facts or {}, say=lambda m: None)


def room(i, x, y, f, exits=(), terrain="HILLS", flags=()):
    return {"id": i, "x": x, "y": y, "terrain": terrain, "f": f, "name": "Hills", "exits": [(d, [t], list(flags)) for d, t in exits]}


class SetInSides(unittest.TestCase):
    """FIX.618 (a): a hand set_in's side is a face: the room across stands over the set-in room by its height in the planes too, across a
    climbed side as across a closed one (MAPEDIT.951's dale rims climb down into it); a walked side is no face and gets no order."""

    def fact(self):
        return {"way": "up", "height": 7.0, "angle": 84.0, "kind": "cliff", "source": "hand", "basis": "set_in HS.1", "quote": "x",
                "sentence": "x", "height_why": "hand set_in by_at_least"}

    def test_a_climbed_side_reaches_the_height_and_a_walked_one_is_left(self):
        rooms = [room("1", 5, 5, 10.0), room("2", 4, 5, 11.0, (("east", "1"),), flags=("CLIMB",)),
                 room("3", 6, 5, 11.0, (("west", "1"),)), room("4", 5, 6, 11.0)]
        facts = {"1": {"w": self.fact(), "e": self.fact(), "n": self.fact()}}
        planes = solve(rooms, 0.0, facts)
        for across in ("2", "4"):
            self.assertGreaterEqual(planes[across][0] - planes["1"][0], 7.0 - 0.06, "room %s across a set_in side: %s" % (across, planes))
        self.assertLess(planes["3"][0] - planes["1"][0], 7.0 - 0.06, "a walked side is no face: %s" % planes)


class SetInLand(unittest.TestCase):
    """The land a set_in asks for is read half a cell beyond the side: a face's foot, which climbs from the floor, is no shortfall."""

    def unmet(self, profile, walked=frozenset()):
        from bake import ground_census as gs
        fine = np.zeros((32, 32), dtype=np.float32)
        for k, height in enumerate(profile):
            fine[16:24, 16 + k] = height
        fine[16:24, 16 + len(profile):] = profile[-1]
        rooms = {"1": {"floor": 0.0, "core": [10, 14, 18, 22], "inset": [2, 2, 2, 2]}}
        return gs.set_in_unmet(fine, rooms, [{"id": "HS.1", "kind": "set_in", "rooms": ["1"], "sides": ["east"], "by_at_least": 6.0}],
                                walked=walked)

    def test_a_walked_side_is_no_set_in_side(self):
        # exits decide passage: a set_in side with an exit on the level is the walk's, whatever the land does (HS.118 W, 2026-11-29)
        self.assertEqual(self.unmet([1.0, 2.0, 3.0, 4.0], walked={("1", "e")}), [])

    def test_a_face_that_climbs_to_the_height_is_met(self):
        self.assertEqual(self.unmet([1.0, 3.0, 5.0, 6.0]), [])

    def test_land_that_stays_under_the_height_is_unmet(self):
        self.assertEqual([row["side"] for row in self.unmet([1.0, 2.0, 3.0, 4.0])], ["e"])


if __name__ == "__main__":
    unittest.main()
