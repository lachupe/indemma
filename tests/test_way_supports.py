"""FIX.795 step 4 (ADR 0228): a way that is climbed stands against something. Rules any correct bake satisfies, no map numbers:

  - every climbed end the room draws (climb, ladder, rope, rope ladder) names its support (model, face, tree, deck, or a hand's place); an
    end whose rooms hold nothing to lean on stands free as the climbed kind its words name, `branch` "free" (ADR 0408): no climbed way is
    drawn as stairs, a slope, a hole or a trapdoor for want of a support;
  - a support with a spot stands within 0.5 behind the way (of its footprint);
  - a bridge's ladder (a support "deck" with its line) hangs beside the deck, and its whole line is clear of the drawn land;
  - a climbed way up in a cave's hollow, seated by the shell (bake/cave_shell/ways.py lean_back()), has the rock within reach behind it and
    stands in the hollow, never in the rock (synthetic hollows).

The shipped records are held to the first three, and to a way drawn in its room standing on that room's floor (FIX.942), by the verify's check
`way_records` (step 8y, bake/verification/way_rules.py); here the rules on made-up records.

    python3 -m unittest tests.test_way_supports
"""
import copy
import os
import sys
import unittest
from typing import ClassVar

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.cave_shell import ways as shell_ways  # noqa: E402
from bake.verification import way_rules  # noqa: E402
from bake.ways import way_records  # noqa: E402

REACH = 0.5             # WayRules.SUPPORT_REACH
CELL = way_records.RoomFrame((0.0, 0.0))     # a one-cell room at the plan's origin: plan = its frame


class SeatLeansBack(unittest.TestCase):
    """bake/cave_shell/ways.py lean_back() on a hollow whose rock wall stands at north = `wall` (depth = wall - north)."""

    def seat(self, start, wall=3.0, normal=(0.0, -1.0), size=(1.4, 1.3)):
        anchor = {"at": start, "size": size, "support": {"kind": "face", "at": [0.0, wall], "normal": list(normal)}}
        at = list(start)
        shell_ways.lean_back(lambda x, y: wall - y, anchor, at, CELL)
        return anchor, at

    def check_leaning(self, anchor, at, wall=3.0, half=0.65):
        back = at[1] + half
        self.assertGreaterEqual(wall - at[1], shell_ways.LEAN_CLEAR - 1e-6, "the way's middle stands in the hollow")
        self.assertLessEqual(wall - back, REACH + 1e-6, "the rock stands within reach behind its back")
        self.assertTrue(anchor["support"]["seated"])
        self.assertLessEqual(abs(anchor["support"]["at"][1] - wall), shell_ways.LEAN_STEP + 1e-6, "the support's spot is the rock found")

    def test_a_way_seated_far_out_comes_back_to_the_rock(self):
        anchor, at = self.seat([0.0, -1.0])
        self.check_leaning(anchor, at)

    def test_a_way_in_the_rock_comes_out_to_the_hollow(self):
        anchor, at = self.seat([0.0, 3.2])
        self.check_leaning(anchor, at)

    def test_a_way_without_a_support_is_left_where_it_stands(self):
        anchor = {"at": (0.0, 0.0), "size": (1.4, 1.3)}
        at = [0.0, 0.0]
        shell_ways.lean_back(lambda x, y: 3.0 - y, anchor, at, CELL)
        self.assertEqual(at, [0.0, 0.0])


class ClimbedWaysLean(unittest.TestCase):
    END: ClassVar = {"at": [0.0, 5.0], "size": [1.4, 1.3], "facing": 0.0, "way": "ladder", "branch": "default", "footprint_off": [-0.7, -0.65, 0.7, 0.65],
           "support": {"kind": "face", "at": [0.0, 6.0], "normal": [0.0, -1.0]}}

    def faults(self, **change):
        return way_rules.lean_faults({"1": {"up": dict(copy.deepcopy(self.END), **change)}})

    def test_every_climbed_way_names_its_support_or_stands_free(self):
        self.assertEqual(self.faults(), [])
        self.assertEqual(self.faults(support={}), ["1 up: a ladder with support None"])
        self.assertEqual(self.faults(support={"kind": "none"}), ["1 up: a ladder with support none"])
        self.assertEqual(self.faults(support={"kind": "none"}, branch="free"), [])
        self.assertEqual(self.faults(support={"kind": "none", "column": True}), [], "the way down in a free climb's column")
        self.assertEqual(self.faults(support={"kind": "none"}, branch="free", way="stairs"), ["1 up: stands free as a stairs with support none"])
        self.assertEqual(self.faults(support={}, arrow=True), [], "an arrow draws no way")
        self.assertEqual(self.faults(support={}, way="stairs"), [], "a flight is no climb")

    def test_a_rope_hangs_and_never_stands_free(self):
        self.assertEqual(self.faults(way="stairs", climbed="rope"), ["1 up: a rope drawn as a stairs"])
        rope = {"args": ["s:way_material", "s:rope"]}
        self.assertIn("1 up: a rope drawn as a ladder", self.faults(branch="no support", place=rope))
        self.assertEqual(self.faults(place=rope), [])

    def test_a_support_stands_within_reach_behind_the_way(self):
        self.assertEqual(self.faults(support={"kind": "face", "at": [0.0, 6.3]}), ["1 up: its face stands 0.65 behind it"])
        self.assertEqual(self.faults(support={"kind": "tree", "at": [0.0, 9.0]}), [])

    def test_a_bridge_ladder_hangs_beside_the_deck_clear_of_the_land(self):
        def faults(land=0.0, **change):
            support = dict({"kind": "deck", "normal": [1.0, 0.0], "deck": [0.0, 0.0], "line": [[4.0, 1.0, 5.0], [4.0, 1.0, 1.0]]}, **change)
            return way_rules.ladder_faults({"1": {"up": {"support": support}}}, lambda points: np.where(points[:, 2] < -1.0, land, 0.0))
        self.assertEqual(faults(), [])
        self.assertEqual(faults(line=[[0.5, 1.0, 5.0], [0.5, 1.0, 1.0]]), ["1 up: its ladder stands on the deck"])
        self.assertEqual(faults(line=[[4.0, 1.0, 1.5], [4.0, 1.0, 1.0]]), ["1 up: its ladder climbs 0.50"])
        low = {"line": [[4.0, 1.0, 1.5], [4.0, 1.0, 1.0]], "pier": True}
        self.assertEqual(faults(land=0.95, **low), [], "a short ladder over water stands on its bed")
        self.assertEqual(faults(land=0.5, **low), ["1 up: its ladder climbs 0.50"])
        self.assertEqual(set(faults(land=1.5)), {"1 up: the land stands 0.50 over its ladder's foot"})


class WaysStandInTheirRoom(unittest.TestCase):
    """FIX.942: the cave shell's seat drew 98609's climb to 8.45 and 113650's ladder to 8.35 north, past their rooms' line: the storey under
    them then met no way above. A way over the ground and an arrow alone are not a way standing in a room."""
    END: ClassVar = {"at": [0.0, 7.0], "size": [1.4, 1.3], "facing": 0.0, "way": "ladder", "footprint_off": [-0.7, -0.65, 0.7, 0.65], "foot_by": "plane",
           "floor_rise": 0.0, "reach": 4.6, "reach_by": "storey"}

    def faults(self, **change):
        return way_rules.stand_faults({"1": {"up": dict(copy.deepcopy(self.END), **change)}})

    def test_every_way_stands_inside_its_room(self):
        self.assertEqual(self.faults(), [])
        self.assertEqual(self.faults(at=[0.0, 8.35]), ["1 up: stands at [0.0, 8.35], past its room's line"])
        self.assertEqual(self.faults(at=[0.0, 7.6]), ["1 up: its floor runs past its room's line"])
        self.assertEqual(self.faults(at=[0.0, 8.35], ground=True), [])
        self.assertEqual(self.faults(at=[0.0, 8.35], arrow=True), [])

    def test_a_drawn_way_carries_its_foot_and_reach(self):
        self.assertEqual(self.faults(foot_by=None), ["1 up: a foot by None, 0.0 over its floor"])
        self.assertEqual(self.faults(floor_rise=0.4), ["1 up: a foot by plane, 0.4 over its floor"])
        self.assertEqual(self.faults(floor_rise=0.4, foot_by="land"), [])
        for reach in (None, 0.0, 0.2, 9.5):
            self.assertEqual(self.faults(reach=reach), ["1 up: reaches %s" % reach])
        self.assertEqual(self.faults(reach=0.2, reach_by="hand"), [])
        self.assertEqual(self.faults(reach=0.0, reach_by="hand"), ["1 up: reaches 0.0"])


if __name__ == "__main__":
    unittest.main()
