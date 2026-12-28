import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT]
from bake.room_rules.side_records import boundary  # noqa: E402
from tests.test_edges_doors import PAIR, piece, world  # noqa: E402

EAST, WEST = 2, 0
CLOSED = {"1": {}, "2": {}}


def sides(step):
    return boundary.boundary(step, "1", EAST, step.land), boundary.boundary(step, "2", WEST, step.land)


class TheRoomWhoseWordsPutAKindOnASide(unittest.TestCase):
    def test_a_kind_names_the_room_that_said_it_on_both_faces(self):
        step = world(CLOSED, PAIR, terrain={"1": "INDOORS", "2": "FIELD"})
        house, field = sides(step)
        self.assertEqual((house["kind"], house["by"]), ("stone", "1"))
        self.assertEqual((field["kind"], field["by"]), ("stone", "1"))

    def test_an_open_side_names_no_room(self):
        step = world(CLOSED, PAIR, terrain="FIELD")
        self.assertNotIn("by", sides(step)[0])

    def test_a_wall_over_a_face_whose_own_room_says_open_says_so(self):
        step = world(CLOSED, PAIR, terrain={"1": "CITY", "2": "INDOORS"})
        piece(step, "1")["is_deck"] = True
        deck, _ = sides(step)
        self.assertEqual((deck["kind"], deck["by"], deck["over"]), ("stone", "2", "bridge"))

    def test_a_face_walled_by_its_own_words_is_over_nothing(self):
        step = world(CLOSED, PAIR, terrain={"1": "INDOORS", "2": "FIELD"})
        self.assertNotIn("over", sides(step)[0])
        self.assertNotIn("over", sides(step)[1])


class AWatersBank(unittest.TestCase):
    def test_water_has_a_bank_against_land(self):
        step = world(CLOSED, PAIR, terrain={"1": "WATER", "2": "FIELD"})
        self.assertEqual(boundary.local_boundary(step, "1", EAST, False, step.land)["kind"], "hedge")

    def test_a_wall_round_water_under_the_ground_is_rock(self):
        step = world(CLOSED, PAIR, terrain={"1": "WATER", "2": "FIELD"}, hand={"1": {"sky": "underground"}})
        self.assertEqual(boundary.local_boundary(step, "1", WEST, False, step.land)["kind"], "rock")

    def test_water_has_no_bank_against_a_deck_over_it(self):
        step = world(CLOSED, PAIR, terrain={"1": "WATER", "2": "CITY"})
        piece(step, "2")["is_deck"] = True
        self.assertEqual(boundary.local_boundary(step, "1", EAST, False, step.land)["kind"], "none")
        self.assertEqual(sides(step)[1]["kind"], "none")


if __name__ == "__main__":
    unittest.main()
