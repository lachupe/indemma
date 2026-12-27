import unittest

from bake.room_rules.room_facts import look
from bake.tools import room_facts_fixture


def resolved(people, materials=None):
    given = {"rooms": {"1": {"name": "A Home", "fields": {"terrain": "INDOORS", "description": "A home."}}},
             "people": {"1": [people, "site"]}, "overlay": {"rooms": {"1": {"materials": materials}}} if materials else {}}
    return room_facts_fixture.world_of(given).resolve("1")


class BeorningWalls(unittest.TestCase):
    def test_a_beorning_room_wears_logs_and_no_stone_kit(self):
        made = resolved("beorning")
        self.assertNotIn("wall_kit", made)
        self.assertEqual(look.wall_look(made.get("materials")), look.LOGS)

    def test_the_rooms_other_people_keep_their_kit(self):
        self.assertEqual(resolved("mannish").get("wall_kit"), "mannish")

    def test_walls_the_room_states_are_kept(self):
        made = resolved("beorning", {"walls": "dressed_stone"})
        self.assertEqual(made["materials"]["walls"], "dressed_stone")
        self.assertEqual(made.get("wall_kit"), "mannish")


if __name__ == "__main__":
    unittest.main()
