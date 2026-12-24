# tier: unit
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.edges import kit_face, portal_look  # noqa: E402
from bake.layout_py import space_doors  # noqa: E402

YARD = "Open Space The trail ends in an open space with a small house to the south."
BREACH = "Breach in a Wall A breach in the ancient stone wall has been hastily patched."


def way(piece, by="hand", **door):
    return {"portal": {"piece": piece, "by": by}, "door": dict({"named": ""}, **door)}


class WalkedWays(unittest.TestCase):
    def test_a_back_way_over_open_land_into_a_village_is_a_path(self):
        for ground in ("FIELD", "HILLS", "FOREST"):
            self.assertEqual(space_doors.mark_of("village", ground, False, YARD), "path")

    def test_other_places_and_grounds_keep_the_waymark(self):
        self.assertEqual(space_doors.mark_of("house", "HILLS", False, YARD), "waymark")
        for ground in ("WATER", "SHALLOW", "CITY"):
            self.assertEqual(space_doors.mark_of("village", ground, False, YARD), "waymark")

    def test_a_way_with_a_door_is_never_an_open_path(self):
        self.assertEqual(space_doors.mark_of("village", "FIELD", True, YARD), "waymark")

    def test_a_way_through_a_wall_or_its_breach_keeps_its_side(self):
        self.assertEqual(space_doors.mark_of("village", "FIELD", False, BREACH), "waymark")

    def test_the_marked_path_is_drawn_as_a_path(self):
        self.assertEqual(portal_look.piece_of({"way_icon": "path"}), "path")

    def test_only_a_hand_stated_path_takes_the_gate_off_an_unnamed_door(self):
        self.assertTrue(kit_face.walked(way("path")))
        self.assertFalse(kit_face.walked(way("path", named="palisade")))
        self.assertFalse(kit_face.walked(way("path", hidden=True)))
        self.assertFalse(kit_face.walked(way("path", secret=True)))
        self.assertFalse(kit_face.walked(way("path", by="rule")))
        self.assertFalse(kit_face.walked(way("waymark")))


if __name__ == "__main__":
    unittest.main()
