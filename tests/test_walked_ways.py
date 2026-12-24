# tier: unit
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.edges import kit_face, portal_look  # noqa: E402
from bake.layout_py import space_doors  # noqa: E402


def way(piece, by="rule", named=""):
    return {"portal": {"piece": piece, "by": by}, "door": {"named": named}}


class WalkedWays(unittest.TestCase):
    def test_a_back_way_over_open_land_into_a_village_is_a_path(self):
        for ground in ("FIELD", "HILLS", "FOREST"):
            self.assertEqual(space_doors.mark_of("village", ground), "path")

    def test_other_places_and_grounds_keep_the_waymark(self):
        self.assertEqual(space_doors.mark_of("house", "HILLS"), "waymark")
        for ground in ("WATER", "SHALLOW", "CITY"):
            self.assertEqual(space_doors.mark_of("village", ground), "waymark")

    def test_the_marked_path_is_drawn_as_a_path(self):
        self.assertEqual(portal_look.piece_of({"way_icon": "path"}), "path")

    def test_an_unnamed_door_on_that_path_stands_no_gate(self):
        self.assertTrue(kit_face.walked(way("path")))
        self.assertFalse(kit_face.walked(way("path", named="palisade")))
        self.assertFalse(kit_face.walked(way("path", by="front")))
        self.assertFalse(kit_face.walked(way("waymark")))


if __name__ == "__main__":
    unittest.main()
