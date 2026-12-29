import unittest

from bake.room_rules import wall_kits


class LivingWoodTest(unittest.TestCase):
    def kit(self, description, people="elven", base="", look="timber", town="", area="", state=""):
        said = {"name": "A Tree House", "description": description, "area": area, "town": town}
        return wall_kits.renewed("worked", base, look, {"state": state}, people, said)[0]

    def test_walls_grown_from_branches(self):
        for words in ("Walls, roof and door are all made of living branches.",
                      "The walls and the roof here seem to be one single, thick bush.",
                      "Vegetation that makes up most of the walls.",
                      "The walls are made of thick vines.",
                      "This home has been built between the trunks of living trees.",
                      "The base of this ancient oak has been hollowed.",
                      "The hollow of the tree has been used as a secure hive."):
            with self.subTest(words=words):
                self.assertEqual(self.kit(words, "silvan"), "elven_living_wood")
        self.assertEqual(self.kit("A hollowed branch has been turned into a shrine.", look="logs"), "elven_living_wood")

    def test_local_materials(self):
        oak = "Oaken branches twist and turn."
        living = "Surfaces are of living wood, not stone."
        self.assertEqual(self.kit(oak, "mannish", "mannish", "", "space:valacel-s-room-of-respite"), "elven_living_wood")
        self.assertNotEqual(self.kit(oak, "mannish", "mannish"), "elven_living_wood")
        self.assertEqual(self.kit(living, "", area="the Old Forest Road"), "elven_living_wood")
        self.assertNotEqual(self.kit(living, ""), "elven_living_wood")

    def test_crafted_walls_and_ruins_keep_their_own_finish(self):
        for words in ("Perfectly carved branches of wood make the walls.",
                      "A tree rises between the walls of timber.",
                      "The floor rests on branches."):
            self.assertNotEqual(self.kit(words, "silvan", "elven_house"), "elven_living_wood")
        self.assertNotEqual(self.kit("Walls are made of thick vines.", state="ruined"), "elven_living_wood")
