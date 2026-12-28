from types import SimpleNamespace
import unittest

from tools.house_lab import elven_roofs


class OutlyingElven(unittest.TestCase):
    def test_a_kept_arch_preserves_the_whole_building_but_not_its_neighbour(self):
        names = elven_roofs.Names({"1": "arch", "2": "passage", "3": "house"})
        rows = dict.fromkeys(names.stable)
        world = SimpleNamespace(
            clusters={rooms[0]: {"rooms": rooms, "roof": {"culture_around": "elven"}, "capped": [False] * len(rooms)}
                      for rooms in (["1", "2"], ["3"])},
            rooms={}, words=lambda room: ("", ""))
        held = elven_roofs.buildings_in(world, rows, {"keep": ["passage"]}, names)
        self.assertEqual(set(held), {"3"})
        self.assertEqual(set(elven_roofs.buildings_in(world, rows, {}, names)), set(rows))

    def test_shared_ornament_does_not_change_the_covering_or_other_places(self):
        looks = elven_roofs.read(elven_roofs.LOOKS_PATH)
        for place, choices in looks["places"].items():
            if "ornament_of" in choices:
                with self.subTest(place=place):
                    source = looks["places"][choices["ornament_of"]]
                    self.assertIn("ornament", source)
                    fitted = elven_roofs.looks_for(looks, choices)
                    self.assertEqual(fitted, elven_roofs.looks_for(looks, source))
                    for key, look in looks["looks"].items():
                        self.assertEqual(look["covering"], fitted["looks"][key]["covering"])
