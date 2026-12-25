# tier: fast
import os
import sys
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))

from bake.room_rules.room_facts import look  # noqa: E402


class NamedWalls(unittest.TestCase):
    def test_a_barn_or_stable_indoors_with_no_read_walls_is_timber(self):
        for name in ("Old Barn", "Inside the Barn", "The Stables", "A Cowshed"):
            said = look.named_walls(None, name, "INDOORS")
            self.assertEqual(look.wall_look(said), "timber", name)
            self.assertEqual(said["how"]["walls"], "name", name)

    def test_the_inside_of_a_tree_is_living_wood_in_any_terrain(self):
        for terrain in ("INDOORS", "TUNNEL", "BRUSH"):
            said = look.named_walls({}, "Inside a Tree", terrain)
            self.assertEqual(said["walls"], "living_wood", terrain)
            self.assertEqual(look.wall_look(said), "timber", terrain)

    def test_timber_walls_the_words_call_logs_are_built_of_logs(self):
        said = {"walls": "timber", "evidence": 'walls timber (stated) timber: "Recently felled logs line"; roof timber'}
        self.assertEqual(look.wall_look(said), "logs")
        boards = {"walls": "timber", "evidence": 'walls timber (stated) planks: "boards"; floor planks: "a log floor"'}
        self.assertEqual(look.wall_look(boards), "timber")

    def test_walls_the_readings_name_are_never_overridden(self):
        read = {"walls": "dressed_stone", "how": {"walls": "stated"}}
        self.assertIs(look.named_walls(read, "Old Barn", "INDOORS"), read)
        self.assertIs(look.named_walls(read, "Inside a Tree", "INDOORS"), read)

    def test_the_other_fields_of_the_materials_are_kept(self):
        said = look.named_walls({"floor": "boards", "how": {"floor": "stated"}}, "Old Barn", "INDOORS")
        self.assertEqual((said["floor"], said["how"]), ("boards", {"floor": "stated", "walls": "name"}))

    def test_a_barn_or_stable_in_the_open_or_a_room_with_no_such_name_is_not_touched(self):
        for name, terrain in (("Beside an Old Barn", "FIELD"), ("At the Ruins of an Old Barn", "HILLS"), ("The Stables", "FIELD"), ("A Muddy Lane", "INDOORS")):
            self.assertIsNone(look.named_walls(None, name, terrain), name)
            self.assertEqual(look.wall_look(look.named_walls(None, name, terrain)), "", name)

    def test_a_named_timber_wall_stands_no_town_kit(self):
        said = look.named_walls(None, "Old Barn", "INDOORS")
        self.assertEqual(look.kit_for("mannish", "", "worked", True, look.wall_look(said), said["walls"]), "")


if __name__ == "__main__":
    unittest.main()
