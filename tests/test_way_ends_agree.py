"""FIX.1208: the comparison of the way records' ends with the GDScript rules' lists every end that differs, and nothing else."""
import os
import sys
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "tools"))
import way_ends_agree as agree  # noqa: E402


class WayEndsAgreeTest(unittest.TestCase):
    def test_a_rounding_of_the_dump_is_no_difference(self):
        records = {"2:down": {"way": "ladder", "at": [1.0, 2.0], "reach": -1.0}}
        rules = {"2:down": {"way": "ladder", "at": [1.01, 2.0], "reach": -1.0}}
        self.assertEqual(agree.differences(records, rules), [])

    def test_each_field_and_each_missing_end_is_listed(self):
        records = {"10:up": {"way": "stairs", "at": [0.0, 0.0]}, "3:up": {"way": "x"}, "2:down": {"way": "ladder"}}
        rules = {"10:up": {"way": "ladder", "at": [0.0, 0.5]}, "2:down": {"way": "ladder"}}
        found = agree.differences(records, rules)
        self.assertEqual([(key, field) for key, field, _, _ in found], [("3:up", "end"), ("10:up", "at"), ("10:up", "way")])


if __name__ == "__main__":
    unittest.main()
