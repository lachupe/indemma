import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT]
from bake.side_pieces import frame_land  # noqa: E402
from tests.test_edges_doors import table, world  # noqa: E402


def closure(**said):
    hand = {"1": {"boundaries": {"north": "none"}, "side_kinds": {"north": dict(said, kind="sea_edge")}}}
    _, made = table(world({"1": {}}, terrain="FIELD", hand=hand))
    return made["1:north|"]


class CliffTopsAreNoWaterfronts(unittest.TestCase):
    def test_a_cliff_top_is_open_by_the_sea_and_no_sea_front(self):
        edge = closure(cliff=True)
        self.assertEqual((edge["closure_a"]["kind"], edge["closure_a"]["open_by"]), ("none", "sea"))
        self.assertEqual(frame_land.sea_ends({"edges": [edge]}), [], "the sea's level never comes from a cliff top's floor")

    def test_an_open_sea_side_is_a_sea_front(self):
        edge = closure()
        self.assertEqual((edge["closure_a"]["kind"], edge["closure_a"]["open_by"]), ("none", "sea"))
        self.assertEqual([(room, side) for room, side, _ in frame_land.sea_ends({"edges": [edge]})], [("1", "north")])


if __name__ == "__main__":
    unittest.main()
