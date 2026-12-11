import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT]
from bake.edges import step as edges  # noqa: E402
from bake.shared.grid import LEVEL_HEIGHT  # noqa: E402
from bake.room_rules.room_facts import overlay as overlay_mod, presentation as p  # noqa: E402
from bake.room_rules.room_facts.catalogue import Catalogue  # noqa: E402
from bake.room_rules.room_facts.layout import WORLD, Layout  # noqa: E402
from bake.room_rules.room_facts.people import People  # noqa: E402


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


if __name__ == "__main__":
    unittest.main()
