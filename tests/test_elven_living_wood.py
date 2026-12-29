import unittest
from pathlib import Path

from bake.room_rules import wall_kits
from bake.room_rules.room_facts.catalogue import Catalogue


class LivingWoodTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.catalogue = Catalogue.read(str(Path(__file__).resolve().parents[1] / "data/map"))

    def kit(self, rid, people, base="", look="timber", town="", state=""):
        room = str(rid)
        said = {"name": self.catalogue.name(room), "description": self.catalogue.field(room, "description", ""),
                "area": self.catalogue.field(room, "area", ""), "town": town}
        self.assertTrue(said["description"])
        return wall_kits.renewed("worked", base, look, {"state": state}, people, said)[0]

    def test_walls_grown_from_branches(self):
        for room, people, base in ((108332, "elven", ""), (104098, "elven", ""), (110002, "silvan", ""),
                                   (111197, "silvan", ""), (119850, "elven", "elven_house"), (107263, "silvan", ""),
                                   (103424, "silvan", ""), (115199, "elven", "rivendell_house")):
            with self.subTest(room=room):
                self.assertEqual(self.kit(room, people, base), "elven_living_wood")
        self.assertEqual(self.kit(113486, "elven", look="logs"), "elven_living_wood")
        self.assertEqual(self.kit(107265, ""), "elven_living_wood")
        self.assertEqual(self.kit(113525, "mannish", "mannish", "", "space:valacel-s-room-of-respite"), "elven_living_wood")

    def test_tree_near_a_house_does_not_replace_its_walls(self):
        for room in (113411, 119842, 119846, 110005, 110154, 119444, 114377, 116487, 105144, 22021, 21932):
            with self.subTest(room=room):
                self.assertNotEqual(self.kit(room, "elven", "elven_house"), "elven_living_wood")
        self.assertNotEqual(self.kit(113525, "mannish", "mannish"), "elven_living_wood")
        self.assertNotEqual(self.kit(108332, "elven", "elven_house", state="ruined"), "elven_living_wood")
