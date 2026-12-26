# reads: world
import unittest
from itertools import combinations

from tools.house_lab import tharbad_small as small


@unittest.skipUnless((small.WORLD / "edges.json.gz").is_file(), "no baked world")
class TharbadSmallBaked(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.town = small.read_town(small.WORLD)
        cls.gem = small.gem_row()
        cls.houses = small.house_plans(cls.town, cls.gem)

    def test_generated_lods_match_current_town_inputs(self):
        self.assertTrue(small.check_existing())

    def test_buildings_fit_dry_city_without_blocking_road_or_bridges(self):
        occupied = small.roads(self.town, self.gem) + small.gate_boxes(self.gem) + list(small.bridge_boxes(self.town, self.gem).values())
        self.assertEqual(sorted(b["rooms"] for b in self.town["buildings"]), sorted(b["rooms"] for b in self.houses))
        self.assertTrue(all(not small.on_water(self.gem["waterway"], r) for r in small.roads(self.town, self.gem)))
        for building in self.houses:
            with self.subTest(rooms=building["rooms"]):
                box = building["box"]
                self.assertFalse(small.on_water(self.gem["waterway"], box))
                self.assertFalse(any(small.gap(box, other) for other in occupied))
        self.assertFalse(any(small.gap(a["box"], b["box"]) for a, b in combinations(self.houses, 2)))

    def test_bridges_cross_live_channel_and_join_dry_land(self):
        for rect in small.bridge_boxes(self.town, self.gem).values():
            x0, y0, x1, y1 = rect
            self.assertTrue(small.on_water(self.gem["waterway"], rect))
            for y in (y0, y1):
                self.assertFalse(small.on_water(self.gem["waterway"], (x0, y, x1, y)))


if __name__ == "__main__":
    unittest.main()
