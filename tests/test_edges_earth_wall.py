import os
import sys
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT]
from bake.edges import step as edges  # noqa: E402
from bake.shared.grid import LEVEL_HEIGHT  # noqa: E402
from bake.room_rules.room_facts import overlay as overlay_mod, presentation as p  # noqa: E402
from bake.room_rules.room_facts.catalogue import Catalogue  # noqa: E402
from bake.room_rules.room_facts.layout import WORLD, Layout  # noqa: E402
from bake.room_rules.room_facts.people import People  # noqa: E402
from bake.room_rules.side_records import boundary  # noqa: E402


def wall_room(floor, region="lorien", words="Upon the wall above the gates"):
    made = {"1": {"room_id": "1", "server_id": "", "name": "Wall above the Gates", "fields": {"terrain": ["CITY"], "description": [words]},
                  "exits": {}, "coord": (0, 0, 0), "key": "mm:1"}}
    pieces = {"1": {"frame": WORLD, "space": WORLD, "cell": [0, 0, 0], "floor": floor, "beside": [[], [], [], []]}}
    data = overlay_mod.empty()
    data["rooms"]["1"] = {"region": region}
    step = edges.Step(Catalogue(made), overlay_mod.Overlay(data, {}), People({}), Layout(pieces))
    step.prepare()
    return step


class TheCrestOfAnEarthWall(unittest.TestCase):
    def test_a_walled_town_room_of_lorien_one_storey_up_is_an_earth_walls_top(self):
        self.assertTrue(p.earth_wall_top(wall_room(LEVEL_HEIGHT), "1"))

    def test_a_room_higher_than_a_storey_is_none(self):
        self.assertFalse(p.earth_wall_top(wall_room(2.0 * LEVEL_HEIGHT), "1"))

    def test_a_room_on_the_ground_is_none(self):
        self.assertFalse(p.earth_wall_top(wall_room(0.0), "1"))

    def test_outside_the_earth_wall_regions_it_is_none(self):
        self.assertFalse(p.earth_wall_top(wall_room(LEVEL_HEIGHT, region="shire"), "1"))


    def lawn_side(self, floor):
        step = wall_room(floor)
        with mock.patch.object(step.floors, "city_lawn", return_value=True):
            terrain = step.floors.water_terrain("1", "FIELD")
            self.assertEqual(terrain, "FIELD")
            return boundary.own_side(step, "1", terrain, "none")

    def test_the_towns_lawn_leaves_no_side_of_an_earth_walls_top_open(self):
        self.assertEqual(self.lawn_side(LEVEL_HEIGHT), {"kind": "stone", "town_side": True})
        self.assertEqual(self.lawn_side(0.0), {"kind": "none", "open_by": "lawn"})


class ARailedPlace(unittest.TestCase):
    def railed(self, words):
        return p.railed(wall_room(0.0, region="r", words=words), "1")

    def test_an_open_room_whose_words_name_a_balcony_or_a_railing_is_railed(self):
        for words in ("A wide balcony over the falls.", "The terrace ends. A short, white railing keeps the guests from the sea."):
            self.assertTrue(self.railed(words), words)

    def test_a_room_that_names_neither_is_not(self):
        self.assertFalse(self.railed("A terrace over the falls."))

    def test_a_rail_of_another_material_keeps_its_words(self):
        for words in ("A balcony with a railing of carved oak.", "An iron railing runs round the balcony."):
            self.assertFalse(self.railed(words), words)

    def test_another_material_in_another_sentence_says_nothing_of_the_rail(self):
        self.assertTrue(self.railed("A balcony over the falls. An oak door leads inside."))


if __name__ == "__main__":
    unittest.main()
