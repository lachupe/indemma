import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT, os.path.join(ROOT, "tools")]
import house_types  # noqa: E402

from bake.room_rules.side_records import house_type, kit_house  # noqa: E402


def said(*names, description=""):
    return house_type.type_of([(name, description) for name in names])


class Words(unittest.TestCase):
    def test_every_building_word_builds_a_design_kind_there_is(self):
        for kind in house_type.buildings():
            built = house_type.kind_of(house_type.Said(kind, "name", kind))
            self.assertIn(built, set(kit_house.kinds()["types"]), kind)

    def test_the_last_noun_of_the_name_is_what_stands_there(self):
        for name, kind in (("The Inn's Stables", "barn"), ("A Hunter's Cabin", "cabin"), ("Storage Shed Beside the Barn", "shed"), ("Inside a Large Barn", "barn"),
                           ("A Lean-to Behind a Farmhouse", "shed"), ("The Tavern's Kitchen", "room"), ("A Wooden Cottage Under the Three Trees", "cottage"), ("Under the Wagon", "below"), ("Arch under the Mound", "open")):
            self.assertEqual(said(name).type, kind, name)

    def test_a_room_of_a_named_building_says_the_building(self):
        answer = said("Living Room of a Large Home")
        self.assertEqual((answer.type, answer.room_of), ("house", True))
        self.assertFalse(said("A Large Home").room_of)

    def test_a_smithy_or_a_stable_in_a_tent_is_no_house(self):
        self.assertEqual(said("Tent Stable").type, "open")
        self.assertEqual(said("Simple Smithy", description="A furnace looms in the back of the tent. It smokes.").type, "open")
        self.assertEqual(said("Simple Smithy", description="A furnace smokes. The smith sleeps in a tent outside.").type, "smithy")
        self.assertEqual(said("Guard Post", description="Holes are cut into the leather wall. The air inside the tent smells of beer.").type, "open")

    def test_a_store_of_arms_or_goods_is_no_shop(self):
        for name, kind in (("Makeshift Armoury", "store"), ("A Large Warehouse", "store"), ("Weapon Shop", "shop"), ("A Small Corral", "shed")):
            self.assertEqual(said(name).type, kind, name)

    def test_a_type_a_person_decided_stands_before_the_words_and_says_why(self):
        for key, row in house_type.table()["decided"].items():
            answer = house_type.type_of([("A Bedroom", "")], keys=["", key])
            self.assertEqual((answer.type, answer.by), (row["type"], "decided"))
            self.assertIn(row["type"], house_type.buildings())
            self.assertTrue(row["why"])
        self.assertEqual(house_type.type_of([("A Bedroom", "")], keys=["mume:nobody"]).type, house_type.ROOM)

    def test_a_building_that_houses_something_is_not_called_a_house(self):
        self.assertEqual(said("Hythe", description="This structure is designed to house slender boats.").type, house_type.UNDECIDED)

    def test_a_room_behind_a_building_is_not_that_building(self):
        self.assertEqual(said("Windowless Room Behind a Workshop").type, house_type.ROOM)

    def test_a_cellar_under_a_house_does_not_make_the_house_a_cellar(self):
        self.assertEqual(said("Farmhouse", "Musty Cellar").type, "farmhouse")
        self.assertEqual(said("Messy Kitchen", "Food Cellar").type, house_type.ROOM)
        self.assertEqual(said("Wine Cellar").type, "below")

    def test_the_description_answers_only_where_no_name_names_a_building_or_a_place(self):
        self.assertEqual(said("Whitewashed Kitchen", description="This whitewashed farmhouse kitchen is warm.").type, "farmhouse")
        self.assertEqual(said("Dark Road", description="You stand in this old house.").type, "open")
        self.assertEqual(said("The Crooked Crocus", description="Smoke hangs under the beams. This inn is old.").type, house_type.UNDECIDED)

    def test_nothing_said_is_undecided_and_builds_nothing(self):
        answer = said("The Forgotten Tales")
        self.assertEqual((answer.type, house_type.kind_of(answer)), (house_type.UNDECIDED, ""))

    def test_a_decided_meeting_room_is_a_house_and_without_its_row_a_room(self):
        rooms = [("City Council's Meeting Room", "")]
        self.assertEqual(house_type.type_of(rooms).type, house_type.ROOM)
        for key, name in (("mume:3509168", "City Council's Meeting Room"), ("mume:2111468", "The Guild of Warriors"),
                          ("mume:8932689", "Marble Palace")):
            with self.subTest(key=key):
                self.assertEqual(house_type.type_of([(name, "")], keys=[key]).type, "house")

    def test_a_hand_row_says_a_place_is_open_and_quotes_its_words(self):
        rows = house_type.table()["open"]
        self.assertTrue(rows)
        for key, row in rows.items():
            with self.subTest(key=key):
                self.assertTrue(row["room"])
                self.assertTrue(row["why"])
                answer = house_type.type_of([("A Bedroom", "")], keys=[key])
                self.assertEqual((answer.type, answer.by), (house_type.OPEN, "decided"))


class Places(unittest.TestCase):
    def gets(self, name, seen=house_types.DOOR, people="mannish", town=False, terrain="INDOORS"):
        return house_types.gets(said(name), [terrain], seen, people, town)

    def test_a_house_stands_only_where_it_is_seen_from_open_ground(self):
        self.assertEqual(self.gets("A Barn"), house_types.PLAIN)
        for seen in (house_types.ROOFED, house_types.ALONE):
            self.assertEqual(self.gets("A Barn", seen), house_types.INSIDE)

    def test_a_town_draws_its_houses_by_its_plan(self):
        self.assertEqual(self.gets("A Tavern", town=True), house_types.CROWN)

    def test_a_road_a_cellar_and_a_flooded_cabin_are_no_house(self):
        for name, terrain in (("Dark Road", "CITY"), ("Old Cellar", "INDOORS"), ("The Captain's Cabin", "UNDERWATER")):
            self.assertEqual(self.gets(name, terrain=terrain), house_types.NO_HOUSE, name)

    def test_an_inner_room_never_becomes_a_house_of_its_own(self):
        self.assertEqual(self.gets("A Bedroom", house_types.IN_VIEW), house_types.JOINS)
        self.assertEqual(self.gets("A Bedroom"), house_types.UNDECIDED)

    def test_other_peoples_wait_for_their_own_parts(self):
        self.assertEqual(self.gets("A Barn", people="elven"), house_types.FAMILY)


if __name__ == "__main__":
    unittest.main()
