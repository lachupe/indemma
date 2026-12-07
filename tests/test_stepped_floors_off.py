"""tools/height_invariants.stepped_floors_off(): each room of a stepped terrace (ADR 0180) stands in heights.json at its plate's floor.

    python3 -m unittest tests.test_stepped_floors_off
"""
import os
import sys
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "tools"))
import height_invariants  # noqa: E402


class SteppedFloorsOff(unittest.TestCase):
    def world(self, floor_of_two):
        surface = {"terraces": {"list": [{"rooms": ["1", "2", "3"], "level": 6.0, "steps": {"1": 0.5, "2": -0.3}}, {"rooms": ["4"], "level": 7.0}]},
                   "plates": {"1": {"f": 6.5}, "2": {"f": 5.7}, "3": {"f": 6.0}, "4": {"f": 7.0}}}
        heights = {"rooms": {"1": {"floor": 6.5}, "2": {"floor": floor_of_two}, "3": {"floor": 9.0}, "4": {"floor": 9.0}}}
        return surface, heights

    def test_a_stepped_room_at_its_plate_passes(self):
        self.assertEqual(height_invariants.stepped_floors_off(*self.world(5.7)), (2, []))

    def test_a_stepped_room_off_its_plate_is_named(self):
        self.assertEqual(height_invariants.stepped_floors_off(*self.world(6.0)), (2, [[0.3, "2"]]))


if __name__ == "__main__":
    unittest.main()
