"""bake/coarse_plan/coarse_bodies.py rooms_near(): clear_of()'s candidates from the storey/cell index are the rooms a scan of every room finds within
the reach, in the rooms' own order (the avoid list's order is part of the bake's bytes)."""
import os
import random
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from bake.coarse_plan import coarse_bodies as cb  # noqa: E402


class RoomsNear(unittest.TestCase):
    def test_same_rooms_same_order_as_a_scan(self):
        rng = random.Random(7)
        rooms = {}
        for k in rng.sample(range(5000), 600):
            rooms[str(k)] = {"x": rng.randint(-20, 20) + rng.choice((0.0, 0.5)), "y": rng.randint(-20, 20), "z": rng.choice((0, 0, 1))}
        world = {"rooms": rooms}
        for rid in list(rooms)[:80]:
            me = rooms[rid]
            for reach in (0.5, 3.0, 7.25):
                scan = [oid for oid, o in rooms.items() if o["z"] == me["z"] and max(abs(o["x"] - me["x"]), abs(o["y"] - me["y"])) <= reach]
                near = [oid for oid in cb.rooms_near(world, me, reach)
                        if max(abs(rooms[oid]["x"] - me["x"]), abs(rooms[oid]["y"] - me["y"])) <= reach]
                self.assertEqual(near, scan)

    def test_a_grown_rooms_dict_is_indexed_again(self):
        rooms = {"1": {"x": 0, "y": 0, "z": 0}}
        world = {"rooms": rooms}
        self.assertEqual(cb.rooms_near(world, rooms["1"], 2.0), ["1"])
        rooms["2"] = {"x": 1, "y": 0, "z": 0}
        self.assertEqual(cb.rooms_near(world, rooms["1"], 2.0), ["1", "2"])


if __name__ == "__main__":
    unittest.main()
