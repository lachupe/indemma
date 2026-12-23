"""The rule of the verify's check `way_records` (step 8y) on where a traveller of a way arrives, on made-up records."""
import copy
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake.verification import way_rules  # noqa: E402

WAY = {"at": [-4.0, 4.0], "size": [2.0, 2.0], "facing": 0.0, "footprint_off": [-1.0, -1.0, 1.0, 1.0], "opening_off": [-1.3, -1.3, 1.3, 1.3],
       "arrow_off": [0.0, -1.5], "arrive_off": [0.0, -3.5]}


class AWayUpOrDownSaysWhereItsTravellerArrives(unittest.TestCase):
    def faults(self, down=None, up=None):
        ends = {"1": {"down": dict(copy.deepcopy(WAY), **(down or {}))}}
        if up:
            ends["1"]["up"] = dict(copy.deepcopy(WAY), at=[4.0, 4.0], **up)
        return way_rules.arrive_faults(ends)

    def test_beside_the_mouth_on_the_floor_and_off_every_way(self):
        self.assertEqual(self.faults(up={"arrive_off": [0.0, -3.5]}), [])

    def test_a_way_with_a_shape_says_its_spot(self):
        self.assertEqual(self.faults({"arrive_off": None}), ["1 down: no arriving spot"])
        self.assertEqual(self.faults({"arrive_off": None, "arrow_off": None}), [], "an arrow alone has no shape")

    def test_a_spot_far_from_the_mouth_or_off_the_floor(self):
        self.assertEqual(self.faults({"arrive_off": [0.0, -6.0]}), ["1 down: arrives 4.50 from its mouth"])
        self.assertEqual(self.faults({"at": [-7.0, 4.0], "arrive_off": [-1.5, -3.0]}), ["1 down: arrives off its room's floor"])

    def test_a_spot_in_a_way_of_the_room(self):
        way = {"at": [0.0, 0.0], "arrow_off": [3.0, 1.5], "arrive_off": [4.0, 3.5]}
        self.assertEqual(self.faults(way), [])
        self.assertEqual(self.faults(way, {"reach": 1.0}), ["1 down: arrives in its room's way up"])
        self.assertEqual(self.faults(way, {"seated_by": "shell"}), [])

    def test_an_opening_counts_only_for_the_way_down(self):
        rim = {"arrow_off": [0.0, -1.0], "arrive_off": [0.0, -1.2]}
        self.assertEqual(self.faults(rim), ["1 down: arrives in its room's way down"])
        self.assertEqual(way_rules.arrive_faults({"1": {"up": dict(copy.deepcopy(WAY), **rim)}}), [])


if __name__ == "__main__":
    unittest.main()
