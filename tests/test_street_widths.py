import json
import os
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PATH = os.path.join(ROOT, "data", "house_kit", "street_widths.json")
FLANKS = {"ew": {"north", "south"}, "ns": {"west", "east"}}


def walled_faults(profiles):
    faults = []
    for room, row in profiles.items():
        walled = set(row.get("walled", ()))
        fronts = set(row.get("fronts", {}))
        if not walled <= FLANKS[row["axis"]]:
            faults.append((room, "not a flank of the lane"))
        if walled & fronts:
            faults.append((room, "walled side also has a house at the lane"))
    return faults


class WalledFlanks(unittest.TestCase):
    def test_a_walled_side_must_be_a_flank_and_carry_no_house(self):
        made_up = {
            "a": {"axis": "ew", "centre": 5.0, "walled": ["north", "south"]},
            "b": {"axis": "ns", "centre": 3.0, "walled": ["east"], "fronts": {"west": "h"}},
            "c": {"axis": "ew", "centre": 5.0, "walled": ["west"]},
            "d": {"axis": "ns", "centre": 3.0, "walled": ["west"], "fronts": {"west": "h"}},
        }
        self.assertEqual(walled_faults(made_up), [("c", "not a flank of the lane"), ("d", "walled side also has a house at the lane")])

    def test_the_shipped_rows_follow_the_rule(self):
        with open(PATH, encoding="utf-8") as handle:
            profiles = json.load(handle)
        self.assertEqual(walled_faults(profiles), [])


if __name__ == "__main__":
    unittest.main()
