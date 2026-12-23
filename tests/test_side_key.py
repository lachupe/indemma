"""bake/shared/side_key.py: every key a side's pieces are laid under says its rooms and sides, and each reader hears both rooms of a wall two
rooms leave past their ways.

    python3 -m unittest tests.test_side_key
"""
import unittest

from bake.shared import side_key
from bake.side_pieces import side_bodies, side_fallen, side_keys, side_miniature, side_small, side_stretches, side_variants
from bake.side_plan import side_hand
from bake.tools import place_walls_census
from tools import room_changes

BOTH = side_key.shared_rest_key("1", "west", "2", "east")
OWN = side_key.rest_key("1", "west", 0)
FENCES = side_variants.families()["fence"]["models"]


def places(desolation=None, people=None, hand=None):
    return {"desolation": desolation or {}, "people": people or {}, "hand": hand or {}}


class Keys(unittest.TestCase):
    def test_the_sides_a_key_names(self):
        for key, sides in {"1:north|2:south": [("1", "north"), ("2", "south")], "1:north|": [("1", "north")], "1:north": [("1", "north")],
                           BOTH: [("1", "west"), ("2", "east")], OWN: [("1", "west")], "ring:town/1#0": [], "lip:ridge:2.-7/1#2": [],
                           "steps:1:north|2:south": [], "dress:1:north|2:south:top": [], "": [], "plate 3": []}.items():
            self.assertEqual(side_key.sides_of(key), sides, key)

    def test_the_rooms_a_key_is_drawn_with(self):
        for key, rooms in {"1:north|2:south": ["1", "2"], BOTH: ["1", "2"], OWN: ["1"], "ring:town/1#2.0": ["1"], "lip:ridge:2.-7/1#2": ["1"],
                           "steps:1:north|2:south": ["1", "2"], "dress:1:north|2:south:top": ["1", "2"], "dress:1:north|:foot": ["1"], "": []}.items():
            self.assertEqual(side_key.rooms_of(key), rooms, key)


class Readers(unittest.TestCase):
    def test_a_fence_follows_either_room(self):
        for key in (BOTH, OWN):
            self.assertEqual(side_variants.choose("fence", "fence", key, 0.0, 0.0, False, places(people={"1": "elven"}))[1], "people elven")
            self.assertEqual(side_variants.choose("fence", "fence", key, 0.0, 0.0, False, places({"1": ("razed", ())}))[1], "desolation razed")
        self.assertEqual(side_variants.choose("fence", "fence", BOTH, 0.0, 0.0, False, places(people={"2": "elven"}))[1], "people elven")

    def test_a_hand_line_names_the_model_from_either_room(self):
        for face in (("1", "west"), ("2", "east")):
            variant, why = side_variants.choose("fence", "fence", BOTH, 0.0, 0.0, False, places(hand={face: "m1121_fence_wattle"}))
            self.assertEqual((FENCES[variant], why), ("m1121_fence_wattle", "hand"))

    def test_the_worst_ruin_of_the_rooms_wins(self):
        self.assertEqual(side_fallen.desolation_of({"1": ("ruined", ())}, BOTH), "ruined")
        self.assertEqual(side_fallen.desolation_of({"2": ("ruined", ())}, BOTH), "ruined")
        self.assertEqual(side_fallen.desolation_of({"1": ("ruined", ())}, OWN), "ruined")

    def test_a_hand_line_standing_there_is_answered(self):
        for hand in (("1", "west"), ("2", "east")):
            book = {}
            side_hand.note_fates(book, {hand: ("fence", "a")}, {BOTH: {"blocker": "fence", "by": "hand"}}, {BOTH: [1]}, {})
            self.assertEqual([verdict for _, verdict, _ in side_hand.side_receipts(book)], [side_hand.TAKEN])
            side_hand.note_fates(book, {hand: ("fence", "a")}, {BOTH: {"reason": "hand_unlaid"}}, {}, {})
            self.assertTrue(side_hand.refused(book, BOTH))

    def test_a_room_print_holds_the_wall_of_both_rooms(self):
        head = {"edges": [BOTH], "meshes": [], "held": {BOTH: "stretch"}}
        lines = room_changes.side_lines(head, (), {"1", "2"})
        self.assertEqual(sorted(lines), ["1", "2"])
        self.assertEqual(lines["1"], lines["2"])

    def test_the_rooms_of_an_edge_without_faces(self):
        self.assertEqual(side_small.rooms_of({"key": BOTH}), {"1", "2"})
        self.assertEqual(side_miniature.faces({"key": BOTH}), ["1", "2"])
        self.assertEqual(side_keys.place({"1": (9, -5)}, BOTH), side_keys.place({"1": (9, -5)}, "1"))

    def test_the_census_reads_both_rooms(self):
        self.assertEqual(place_walls_census.faces_of(BOTH), ["1", "2"])
        self.assertEqual([place_walls_census.side_of(BOTH, room) for room in ("1", "2")], ["west", "east"])

    def test_a_wall_past_the_way_is_no_second_key_and_wears_no_way_in_model(self):
        for key in (BOTH, OWN):
            self.assertIsNone(side_stretches.faces_of(key))
            self.assertFalse(side_bodies.model_of(key, {"1:west", "2:east"}))
        self.assertTrue(side_bodies.model_of("1:west|2:east", {"2:east"}))


if __name__ == "__main__":
    unittest.main()
