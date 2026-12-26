import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT, os.path.join(ROOT, "tools")]

from bake.room_rules.room_facts import presentation
from bake.room_rules.room_facts.catalogue import Catalogue
from bake.room_rules.room_facts.layout import Layout
from bake.room_rules.room_facts.overlay import Overlay
from bake.room_rules.room_facts.people import People
from bake.room_rules.room_facts.world import World
from bake.shared import paths
from tools import readings_skies


class StandsAloftReadingTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.catalogue = Catalogue.read(paths.map_path())
        cls.overlay = Overlay.load(cls.catalogue)
        cls.bake = cls.overlay.found["bake"]
        realised = set(cls.bake["realised"])
        in_space = {}
        for space, record in cls.bake["spaces"].items():
            for rid in record["rooms"]:
                in_space[rid] = space
        views = {}
        for rid, room in cls.catalogue.rooms.items():
            space = in_space.get(rid, "")
            frame = "" if (not space or rid in realised) else space
            x, y, z = room["coord"]
            views[rid] = {
                "frame": frame,
                "space": space,
                "cell": [x, y, z],
                "beside": [[], [], [], []],
                "around": [[] for _ in range(8)],
            }
        cls.world = World(cls.catalogue, cls.overlay, People({}), Layout(views))
        cls.world.prepare()
        cls.aloft = {rid for rid in cls.catalogue.rooms if presentation.stands_aloft(cls.world, rid)}
        cls.world_aloft = {rid for rid in cls.aloft if cls.world.layout.frame_of(rid) == ""}

    def test_mirkwood_web_tunnels_join_bake_aloft_and_space_canopy(self):
        indoor_aloft = {rid for rid in self.aloft if presentation.is_indoor(self.world, rid)}
        self.assertTrue({"107061", "107062", "111431", "111432"} <= indoor_aloft)
        for rid in indoor_aloft:
            self.assertEqual(self.world.sky.look_sky(rid), "open", rid)
        self.assertTrue({"107061", "107062"} <= self.world_aloft)
        self.assertTrue(set(self.bake["aloft"]) <= self.world_aloft)
        self.assertTrue(self.world_aloft - set(self.bake["aloft"]) <= {"107061", "107062"})
        for rid in ("111431", "111432"):
            self.assertIn(rid, self.aloft)
            self.assertNotIn(rid, self.world_aloft)
            self.assertEqual(self.world.layout.frame_of(rid), "space:entangled-trees")

    def test_tower_top_platform_and_closed_tunnels_stay_as_before(self):
        self.assertIn("108066", self.aloft)
        self.assertNotIn("108066", self.world_aloft)
        self.assertEqual(self.world.layout.frame_of("108066"), "space:a-space-in-the-wild-1")
        self.assertNotIn("17770", self.aloft)
        self.assertEqual(self.world.layout.frame_of("17770"), "space:a-dirty-livingroom")
        closed_tunnels = {
            rid for rid in self.catalogue.rooms
            if self.overlay.data["rooms"].get(rid, {}).get("look_sky") == "roofed"
            and self.overlay.data["rooms"].get(rid, {}).get("sky") == "open"
            and self.overlay.data["rooms"].get(rid, {}).get("up_a_tree") is True
        }
        self.assertTrue({"107094", "106309"} <= closed_tunnels)
        self.assertEqual(closed_tunnels & self.aloft, set())

    def test_lid_waits_rooms_stay_aloft_while_open(self):
        by_key = {str(key): rid for rid, key in self.catalogue.keys.items()}
        for key in readings_skies.LID_WAITS:
            rid = by_key[key]
            self.assertEqual(self.world.sky.look_sky(rid), "open", rid)
            self.assertIn(rid, self.world_aloft, rid)


if __name__ == "__main__":
    unittest.main()
