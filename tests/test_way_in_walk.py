"""A walked way into a miniature's land room is a walk (FIX.798 step 4, tools/room_planes.py way-in meets and caps).

A compass way between a room of the world and a land room of a miniature (data/overlays/found.json bake.land_rooms) whose two rooms
share no side in the planes solve was tied by nothing: space:dense-forest (17534-17538) kept the floor it was seated at (41.3) while
its front rooms 757 and 96 solved near 31, its ways in a 10- and 12-unit wall. A rule, not map state: on the bake this checkout holds,
every such way (not NO_EXIT, not a CLIMB) steps at most room_planes.WALK_CAP between the two rooms' floors. Skipped where this checkout
holds no baked heights.json (a worktree before the package bake).

    python3 -m unittest tests.test_way_in_walk
"""
import json
import os
import sys
import unittest

os.environ.setdefault("PYTHONHASHSEED", "0")          # room_planes imports planes_faces, which asserts the bake's pin
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
sys.path.insert(0, os.path.join(ROOT, "tools"))
from bake import paths  # noqa: E402
from bake import room_reading as rr  # noqa: E402
from room_planes import WALK_CAP  # noqa: E402

HEIGHTS = os.path.join(ROOT, "data", "world", "heights.json")
FOUND = os.path.join(ROOT, "data", "overlays", "found.json")
TOLERANCE = 0.1         # a floor as heights.json rounds it, against the plane's middle the cap binds


class WallFreed(unittest.TestCase):
    """Rules over synthetic rows (room_planes.wall_freed()): an agreed wall's upper room loses its sides' walk caps, never its way in's."""

    def test_a_way_in_keeps_its_cap_under_an_agreed_wall(self):
        import room_planes
        ineq = [("1", "2", -4.6, "walk cap", 1e6), ("1", "9", -4.6, room_planes.WAY_IN_CAP, 1e6), ("9", "1", -4.6, room_planes.WAY_IN_CAP, 1e6),
                ("3", "4", -4.6, "walk cap", 1e6)]
        kept = room_planes.wall_freed(ineq, {"1"})
        self.assertEqual([q[:2] for q in kept], [("1", "9"), ("9", "1"), ("3", "4")])


class WayInWalk(unittest.TestCase):

    @classmethod
    def setUpClass(cls):
        if not os.path.exists(HEIGHTS) or not os.path.exists(paths.map_path()):
            raise unittest.SkipTest("no baked heights.json or no map in this checkout")
        with open(HEIGHTS, encoding="utf-8") as handle:
            cls.floors = {i: r["floor"] for i, r in json.load(handle)["rooms"].items() if "floor" in r}
        with open(FOUND, encoding="utf-8") as handle:
            cls.land = set((json.load(handle).get("bake") or {}).get("land_rooms") or {})
        cls.map = rr.load(paths.map_path())

    def test_a_walked_way_into_a_land_room_is_a_step(self):
        steep = []
        for room_id, room in self.map.items():
            a = str(room_id)
            for direction, targets in (room.get("exs") or {}).items():
                flags = (room.get("xf") or {}).get(direction) or set()
                if direction not in ("n", "e", "s", "w") or "NO_EXIT" in flags or "CLIMB" in flags:
                    continue
                for target in targets:
                    b = str(target)
                    if (a in self.land) == (b in self.land) or a not in self.floors or b not in self.floors:
                        continue
                    rise = abs(self.floors[a] - self.floors[b])
                    if rise > WALK_CAP + TOLERANCE:
                        steep.append("%s %s -> %s: %.2f" % (a, direction, b, rise))
        self.assertEqual(steep, [], "walked ways into a miniature's land rooms steeper than a walk")


if __name__ == "__main__":
    unittest.main()
