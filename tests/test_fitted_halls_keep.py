import unittest
from types import SimpleNamespace

from bake.room_rules import wall_kits
from bake.room_rules.room_facts import wear


def drawn(said):
    return wall_kits.renewed("worked", "dwarven", "", {}, "dwarven", said)[0]


class AFittedHallKeepsItsFitting(unittest.TestCase):
    def test_a_fitted_room_is_dwarven_hall_whatever_its_words_say(self):
        said = {"area": "Moria", "name": "Branching Tunnel", "description": "Picks have hewn it.", "fitted": True}
        self.assertEqual("dwarven_hall", drawn(said))
        self.assertEqual("dwarven_hewn", drawn(dict(said, fitted=False)))

    def test_the_room_that_lends_its_walls_does_not_lend_its_name(self):
        said = {"name": "Branching Tunnel White Tomb", "description": "A tomb.", "own": {"name": "White Tomb", "description": "A tomb."}}
        self.assertEqual("dwarven_hall", drawn(said))
        self.assertEqual("dwarven_hewn", drawn(dict(said, own={"name": "A Tunnel"})))

    def test_the_baker_fits_the_rooms_the_client_fits(self):
        spaces = {1: wall_kits.row("dwarven")["fitted_halls"][0], 2: "space:entrance-hall", 3: "space:entrance-hall"}
        world = SimpleNamespace(layout=SimpleNamespace(space_of=spaces.get),
                                catalogue=SimpleNamespace(room_of_key={"mume:8237203": 2}.get))
        self.assertEqual([True, True, False], [wear.fitted_hall(world, rid) for rid in spaces])


if __name__ == "__main__":
    unittest.main()
