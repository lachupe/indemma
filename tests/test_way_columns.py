"""The rule of the verify's check `way_records` (step 8y) on a way down linked to the way up under it, on made-up records."""
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake.verification import way_rules  # noqa: E402

RECTS = {"1": [0.0, 0.0, 1.0, 1.0, 1.0], "2": [0.0, 0.0, 1.0, 1.0, 1.0], "3": [0.0, 0.0, 2.0, 1.0, 0.5]}


class AWayDownLinkedToTheWayUpUnderItStandsInItsColumn(unittest.TestCase):
    def faults(self, down, up, under="2"):
        ends = {"1": {"down": dict({"at": [2.0, 3.0], "column": under}, **down)}, under: {"up": dict({"at": [2.0, 3.0]}, **up)}}
        return way_rules.column_faults(ends, RECTS)

    def test_both_ends_of_a_linked_way_stand_at_one_point_of_the_plan(self):
        self.assertEqual(self.faults({}, {}), [])
        self.assertEqual(self.faults({}, {"at": [2.05, 3.0]}), [])
        self.assertEqual(self.faults({}, {"at": [2.3, 3.0]}), ["1 down stands off the way up of 2"])
        self.assertEqual(self.faults({}, {"at": [2.3, 3.0], "seated_by": "shell"}), [])
        self.assertEqual(self.faults({"spiral": True}, {"at": [2.3, 3.0]}), [])

    def test_the_plan_is_each_rooms_own_frame(self):
        self.assertEqual(self.faults({}, {"at": [-6.0, 0.0]}, "3"), ["1 down stands off the way up of 3"])
        self.assertEqual(self.faults({"at": [2.0, 0.0]}, {"at": [-6.0, 0.0]}, "3"), [])

    def test_a_column_has_its_way_up_and_the_way_down_its_floor(self):
        lone = {"1": {"down": {"at": [2.0, 3.0], "column": "9"}}}
        self.assertEqual(way_rules.column_faults(lone, RECTS), ["1 down: in the column of 9, which has no way up"])
        self.assertEqual(self.faults({"at": [8.5, 3.0]}, {"at": [8.5, 3.0]}), ["1 down: stands off its room's floor"])

    def test_a_linked_end_names_its_column(self):
        self.assertEqual(self.faults({"column": "", "placed_by": "linked"}, {}), ["1 down: linked to no column"])
        self.assertEqual(self.faults({"column": "", "placed_by": "default"}, {}), [])


if __name__ == "__main__":
    unittest.main()
