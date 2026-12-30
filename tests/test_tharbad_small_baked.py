# reads: world
import unittest
from itertools import combinations

import numpy as np

from bake.shared import channel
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

    def test_street_plot_owner_does_not_move_the_miniature(self):
        buildings = self.town["buildings"]
        owners = [b["rooms"] for b in buildings if "street_plot" in b]
        self.assertGreater(len(owners), 1)
        swapped = iter(reversed(owners))
        reassigned = [dict(b, rooms=next(swapped)) if "street_plot" in b else b for b in buildings]
        after = small.house_plans(dict(self.town, buildings=reassigned), self.gem)
        self.assertEqual([(b["rect"], b["box"]) for b in self.houses], [(b["rect"], b["box"]) for b in after])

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

    def test_distant_houses_keep_the_waterway_and_streets_clear(self):
        blocks = small.house_blocks(self.houses, self.town, self.gem)
        self.assertLessEqual(len(blocks), 10)
        self.assertTrue(any(block[0]["mansion"] for block in blocks))
        self.assertEqual({p["design"] for p in self.houses if "exterior" in p},
                         {b[0]["design"] for b in blocks if "exterior" in b[0]})
        reserved = small.roads(self.town, self.gem) + small.gate_boxes(self.gem) + list(small.bridge_boxes(self.town, self.gem).values())
        for block in blocks:
            box = small.joint([p["box"] for p in block])
            self.assertFalse(small.on_water(self.gem["waterway"], box))
            self.assertFalse(any(small.gap(box, other) for other in reserved))
            reserved.append(box)

    def test_river_frontages_hold_dry_bank_and_leave_the_way_between(self):
        plans = small.river_plans(self.town, self.gem)
        self.assertEqual({p["key"] for p in plans}, {p["key"] for p in self.town["river_buildings"]})
        reserved = [h["box"] for h in self.houses] + small.roads(self.town, self.gem) + small.gate_boxes(self.gem)
        reserved.extend(small.bridge_boxes(self.town, self.gem).values())
        water = self.gem["waterway"]
        for p in plans:
            with self.subTest(frontage=p["key"]):
                x0, _, x1, _ = p["box"]
                samples = np.linspace(0, 1, 21)
                x = x0 + (x1 - x0) * samples
                front, back = (np.interp(samples, (0, 1), p[k]) for k in ("front", "back"))
                y = front + samples[:, None] * (back - front)
                self.assertGreater(float(channel.nearest(water, x, y)[0].min()), water["width"] / 2)
                self.assertFalse(any(small.gap(p["box"], other) for other in reserved))
        self.assertFalse(any(small.gap(a["box"], b["box"]) for a, b in combinations(plans, 2)))
        for left, right in combinations(plans, 2):
            if left["room"] == right["room"] and left["north"] == right["north"] and not left["broad"] and not right["broad"]:
                ordered = sorted((left, right), key=lambda p: p["box"][0])
                self.assertGreater(ordered[1]["box"][0] - ordered[0]["box"][2],
                                   max(p["box"][2] - p["box"][0] for p in ordered))

    def test_bridges_cross_live_channel_and_join_dry_land(self):
        for rect in small.bridge_boxes(self.town, self.gem).values():
            x0, y0, x1, y1 = rect
            self.assertTrue(small.on_water(self.gem["waterway"], rect))
            for y in (y0, y1):
                self.assertFalse(small.on_water(self.gem["waterway"], (x0, y, x1, y)))


if __name__ == "__main__":
    unittest.main()
