"""A walked way into a miniature's land room is a walk (FIX.798 step 4, tools/room_planes.py way-in meets and caps).

A compass way between a room of the world and a land room of a miniature (data/overlays/found.json bake.land_rooms) whose two rooms
share no side in the planes solve was tied by nothing: space:dense-forest (17534-17538) kept the floor it was seated at (41.3) while
its front rooms 757 and 96 solved near 31, its ways in a 10- and 12-unit wall. A rule, not map state: every such way (not NO_EXIT, not a
CLIMB) steps at most room_planes.WALK_CAP between the two rooms' floors. The verify's check `side_letters` (step 10) holds the bake to it.

    python3 -m unittest tests.test_way_in_walk
"""
import os
import sys
import unittest
from types import SimpleNamespace

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.planes.room_planes import WALK_CAP  # noqa: E402
from bake.shared.mapxml import MapExit  # noqa: E402
from bake.verification import world_rules  # noqa: E402


class WallFreed(unittest.TestCase):
    """Rules over synthetic rows (room_planes.wall_freed()): an agreed wall's upper room loses its sides' walk caps, never its way in's."""

    def test_a_way_in_keeps_its_cap_under_an_agreed_wall(self):
        from bake.planes import room_planes
        ineq = [("1", "2", -4.6, "walk cap", 1e6), ("1", "9", -4.6, room_planes.WAY_IN_CAP, 1e6), ("9", "1", -4.6, room_planes.WAY_IN_CAP, 1e6),
                ("3", "4", -4.6, "walk cap", 1e6)]
        kept = room_planes.wall_freed(ineq, {"1"})
        self.assertEqual([q[:2] for q in kept], [("1", "9"), ("9", "1"), ("3", "4")])


class WayInWalk(unittest.TestCase):
    def faults(self, floors, land=("2",), way="east", flags=()):
        room = SimpleNamespace(id="1", exits=[MapExit(way, ("2",), tuple(flags), (), None)])
        return world_rules.way_in_faults(floors, land, [room])

    def test_a_walked_way_into_a_land_room_is_a_step(self):
        steep = {"1": 0.0, "2": WALK_CAP + 0.2}
        self.assertEqual(self.faults({"1": 0.0, "2": WALK_CAP}), [])
        self.assertEqual(self.faults(steep), ["1 east -> 2: %.2f" % steep["2"]])
        self.assertEqual(self.faults({"1": steep["2"], "2": 0.0}, land=("1",)), ["1 east -> 2: %.2f" % steep["2"]])

    def test_only_a_walked_way_between_the_world_and_a_land_room(self):
        steep = {"1": 0.0, "2": WALK_CAP + 0.2}
        self.assertEqual(self.faults(steep, land=()), [])
        self.assertEqual(self.faults(steep, land=("1", "2")), [])
        self.assertEqual(self.faults(steep, flags=("CLIMB",)), [])
        self.assertEqual(self.faults(steep, flags=("NO_EXIT",)), [])
        self.assertEqual(self.faults(steep, way="up"), [])
        self.assertEqual(self.faults({"1": 0.0}), [], "a room with no floor of its own")


if __name__ == "__main__":
    unittest.main()
