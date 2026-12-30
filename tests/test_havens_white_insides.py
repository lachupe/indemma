"""The Grey Havens' pale boards are a street's face: a room under a roof shows none of them unless its own words say wood."""
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT]
from bake.edges import kit_face  # noqa: E402
from bake.room_rules import wall_kits  # noqa: E402

HAVENS_KITS = sorted(name for name in wall_kits.kits() if name.startswith("havens_"))


def wooden(kit):
    return "wood" in wall_kits.row(kit).get("files", {}).get("wall", "")


def face(kit, roofed, **stands):
    return {"kit": kit, "look": "", "roofed": roofed, kit_face.STANDS: {"walled": True, **stands}}


def hand(kit, roofed, words=""):
    own = {"own_kit": kit, "own_look": words, "own_stated": True, "own_walls": words}
    return face(kit, roofed, hand=True, **own)


def paired(one, two=None):
    record = {"a": "a", "b": "b" if two else ""}
    kit_face.one_wall(record, one, two or {})
    return record


class HavensWhiteInsides(unittest.TestCase):
    def assert_white(self, shown):
        self.assertFalse(wooden(shown["kit"]), shown["kit"])
        self.assertEqual(shown["look"], "")

    def test_the_timber_kit_is_the_wooden_one(self):
        self.assertEqual([kit for kit in HAVENS_KITS if wooden(kit)], ["havens_timber"])

    def test_every_havens_kit_under_a_roof_is_white_against_the_street(self):
        for kit in HAVENS_KITS:
            inside, street = hand(kit, True), face("havens_house", False)
            paired(inside, street)
            self.assert_white(inside)

    def test_every_havens_kit_under_a_roof_is_white_with_nothing_beyond(self):
        for kit in HAVENS_KITS:
            inside = hand(kit, True)
            paired(inside)
            self.assert_white(inside)

    def test_every_havens_kit_is_white_between_two_roofed_rooms(self):
        for kit in HAVENS_KITS:
            for other in HAVENS_KITS:
                one, two = hand(kit, True), hand(other, True)
                paired(one, two)
                self.assert_white(one)
                self.assert_white(two)

    def test_the_street_keeps_the_boards(self):
        inside, street = face("havens_house", True), hand("havens_timber", False)
        record = paired(inside, street)
        self.assertEqual(street["kit"], "havens_timber")
        self.assert_white(inside)
        inside = hand("havens_timber", True)
        record = paired(inside)
        self.assertEqual(record["outside_kit"], "havens_timber")

    def test_a_room_whose_words_say_wood_keeps_it(self):
        inside = hand("havens_timber", True, "timber")
        paired(inside, face("havens_house", False))
        self.assertTrue(wooden(inside["kit"]) or inside["look"] == "timber", inside)

    def test_the_white_house_kit_is_no_inside_of_the_timber_one(self):
        self.assertEqual(wall_kits.outer_kit("havens_house"), "")
        self.assertEqual(wall_kits.people_kit("havens_house"), "elven_house")
        self.assertEqual(wall_kits.pair_mismatch("havens_timber"), "")


if __name__ == "__main__":
    unittest.main()
