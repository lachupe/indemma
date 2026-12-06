import copy
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT]
from bake.room_facts.catalogue import Catalogue  # noqa: E402
from bake.ways import stairs, step  # noqa: E402


def catalogue(names):
    return Catalogue({rid: {"room_id": rid, "server_id": "", "name": name, "fields": {}, "exits": {}, "coord": (int(rid), 0, 0), "key": "k" + rid} for rid, name in names.items()})


RECORD = {"at": [1, 2.5], "facing": 90, "way": "stairs", "placed_by": "default", "room_name": "A Hall", "far": "7", "keep_spot": True}


class FrontStairs(unittest.TestCase):
    def test_a_room_of_the_front_stairs_has_their_records(self):
        made = step.ends(catalogue({"5": "A Hall"}), {"5": {"up": copy.deepcopy(RECORD)}})
        self.assertEqual(list(made), ["5"])
        self.assertEqual(made["5"]["up"]["way"], "stairs")
        self.assertIs(made["5"]["up"]["keep_spot"], True)

    def test_the_records_leave_as_godot_would_write_them(self):
        made = step.ends(catalogue({"5": "A Hall"}), {"5": {"up": copy.deepcopy(RECORD)}})
        self.assertEqual([type(v) for v in made["5"]["up"]["at"]], [float, float])
        self.assertIsInstance(made["5"]["up"]["facing"], float)

    def test_the_stairs_file_is_left_as_it_was(self):
        held = {"5": {"up": copy.deepcopy(RECORD)}}
        step.ends(catalogue({"5": "A Hall"}), held)
        self.assertEqual(held, {"5": {"up": RECORD}})

    def test_records_made_of_a_room_of_another_name_are_not_this_rooms(self):
        self.assertEqual(step.ends(catalogue({"5": "A Cellar"}), {"5": {"up": copy.deepcopy(RECORD)}}), {})

    def test_the_first_record_says_whose_they_are(self):
        other = dict(RECORD, room_name="A Cellar")
        self.assertEqual(list(step.ends(catalogue({"5": "A Hall"}), {"5": {"down": copy.deepcopy(RECORD), "up": other}})), ["5"])
        self.assertEqual(step.ends(catalogue({"5": "A Hall"}), {"5": {"down": other, "up": copy.deepcopy(RECORD)}}), {})

    def test_a_room_the_map_has_not_is_left_out(self):
        self.assertEqual(step.ends(catalogue({"6": "A Hall"}), {"5": {"up": copy.deepcopy(RECORD)}}), {})

    def test_the_rooms_come_in_their_numbers_order(self):
        held = {rid: {"up": copy.deepcopy(RECORD)} for rid in ("10", "9", "100")}
        self.assertEqual(list(step.ends(catalogue({"100": "A Hall", "9": "A Hall", "10": "A Hall"}), held)), ["9", "10", "100"])

    def test_ends_are_counted_by_the_rule_that_placed_them(self):
        made = {"1": {"up": {"placed_by": "default"}, "down": {"placed_by": "linked"}}, "2": {"up": {"placed_by": "default"}}, "3": {"up": {}}}
        self.assertEqual(step.counts(made), {"default": 2, "linked": 1, "": 1})


class StairsFile(unittest.TestCase):
    def test_a_file_of_another_schema_holds_no_room(self):
        self.assertEqual(stairs.held({"schema": 2, "rooms": {"5": {}}}), {})
        self.assertEqual(stairs.held({"rooms": {"5": {}}}), {})
        self.assertEqual(stairs.held([]), {})
        self.assertEqual(stairs.held({"schema": 1, "rooms": []}), {})

    def test_a_schema_godot_wrote_as_a_real_is_the_schema(self):
        self.assertEqual(stairs.held({"schema": 1.0, "rooms": {"5": {}}}), {"5": {}})

    def test_no_file_is_an_error_not_an_empty_answer(self):
        with self.assertRaises(stairs.NoStairs):
            stairs.read(os.path.join(ROOT, "tests", "fixtures", "ground_map", "no_such_front_stairs.json"))


if __name__ == "__main__":
    unittest.main()
