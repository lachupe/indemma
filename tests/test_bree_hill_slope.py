from __future__ import annotations

import unittest
from types import SimpleNamespace

from bake.layout_py import space_elevation


def laid_out(rooms: dict, spaces: dict):
    ways = {name: record["front"] for name, record in spaces.items() if "front" in record}
    return SimpleNamespace(frames=SimpleNamespace(frame_of=rooms, spaces=spaces, groups={}), rects=SimpleNamespace(realised={}),
                           doors=SimpleNamespace(front_ways=ways))


class BreeHillSlopeRulesTest(unittest.TestCase):
    def test_instance_grade_is_applied_once_before_the_local_offset(self) -> None:
        entries = {"street": {"instance_grade": 2.7, "elevation": 8.4},
                   "home": {"instance_grade": 2.7, "elevation": 8.7},
                   "park": {"instance_grade": 2.7},
                   "disabled": {"instance_grade": 2.7, "elevation": None},
                   "world": {"instance_grade": 2.7, "elevation": 8.4}}
        frames = {room: "space:hill" for room in entries if room != "world"}
        layout = laid_out(frames, {"space:hill": {"display": "portal", "parent": ""}})
        solver = SimpleNamespace(overlay=SimpleNamespace(data={"rooms": entries}), catalogue=SimpleNamespace(rooms=entries),
                                 layout=layout, counts={}, hand_stands={})
        heights, records = {}, {}
        for _ in range(2):
            space_elevation.Solver.apply_hand(solver, heights, records)
            self.assertAlmostEqual(heights["street"], 11.1)
            self.assertAlmostEqual(heights["home"] - heights["street"], 0.3)
            self.assertAlmostEqual(heights["park"], 2.7)
            self.assertNotIn("world", heights)
            self.assertNotIn("disabled", heights)

    def test_a_building_of_its_own_frame_keeps_its_storeys_on_a_graded_street(self) -> None:
        front = {"room": "street", "dir": "north"}
        spaces = {"space:hill": {"display": "portal", "parent": ""},
                  "space:house": {"display": "portal", "parent": "space:hill", "front": front},
                  "space:drawn": {"display": "miniature", "parent": "space:hill", "front": front}}
        entries = {"street": {"instance_grade": 2.0, "elevation": 4.0},
                   "hall": {"instance_grade": 2.0, "elevation": 0.3},
                   "shop": {"instance_grade": 2.0, "elevation": 4.3}}
        layout = laid_out({"street": "space:hill", "hall": "space:house", "attic": "space:house", "shop": "space:drawn"}, spaces)
        solver = SimpleNamespace(overlay=SimpleNamespace(data={"rooms": entries}), catalogue=SimpleNamespace(rooms=entries), layout=layout, counts={}, hand_stands={})
        heights = {}
        space_elevation.Solver.apply_hand(solver, heights, {})
        self.assertAlmostEqual(heights["street"], 6.0)
        self.assertAlmostEqual(heights["hall"] - heights.get("attic", 0.0), 0.3)
        self.assertAlmostEqual(heights["shop"] - heights["street"], 0.3)


if __name__ == "__main__":
    unittest.main()
