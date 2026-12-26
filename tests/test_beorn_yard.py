from __future__ import annotations

import math
import unittest
from itertools import combinations

from tests.test_beorn_farm import farm_ways, far_from_line, far_from_point, read, rect_of, room_words
from tools.house_lab import beorn_farm as farm
from tools.house_lab import beorn_yard as yard
from tools.house_lab.beorn_paint import painted_levels
from tools.plant_levels import Model


class Apiary(unittest.TestCase):
    def test_skeps_have_bell_profiles_and_three_painted_levels(self):
        shapes = [yard.hive(level) for level in range(3)]
        self.assertGreater(yard.hive_radius(0.25), yard.hive_radius(0.9))
        self.assertGreater(yard.hive_radius(0.9), yard.hive_radius(1.49))
        images, counts = [], []
        for level, data in enumerate(painted_levels(shapes)):
            path = farm.FOLDER / f"beorn-skep{farm.SUFFIX[level]}.glb"
            self.assertEqual(path.read_bytes(), data)
            model = Model(data)
            primitive, = model.primitives()
            counts.append(model.doc["accessors"][primitive["indices"]]["count"] // 3)
            images.append(model.picture(0).tobytes())
        self.assertGreater(counts[0], counts[1])
        self.assertGreater(counts[1], counts[2])
        self.assertLess(counts[0], 1500)
        self.assertLess(counts[1], 280)
        self.assertEqual(images[0], images[1])
        self.assertEqual(images[0], images[2])

    def test_identical_skeps_form_rows_off_all_ways(self):
        entry = read("data/overlays/readings.json")["rooms"][yard.HIVE_ROOM]
        self.assertIn("beehive", entry["suppress"])
        rows = [r for r in entry["hand"] if r["pieces"] == [yard.HIVE_PIECE]]
        self.assertGreaterEqual(len(rows), 30)
        self.assertIn('golden bell-shaped tops made of straw', room_words("9699"))
        at, ways = farm_ways()
        origin = at[yard.HIVE_ROOM]
        spots = []
        for row in rows:
            x, north = row["at"]
            self.assertLessEqual(max(abs(x), abs(north)), 8.0)
            self.assertAlmostEqual(row["height"], yard.HEIGHT)
            self.assertEqual(row["facing"], 180.0)
            spot = (origin[0] + x, origin[1] - north)
            rect = rect_of(row, spot, row["facing"])
            for middle in at.values():
                self.assertGreaterEqual(far_from_point(rect, middle), 3.0)
            for a, b in ways:
                self.assertGreaterEqual(far_from_line(rect, a, b), 3.0)
            spots.append((x, -north))
        self.assertEqual(spots, yard.hive_spots())
        for a, b in combinations(spots, 2):
            self.assertGreaterEqual(math.dist(a, b), 1.4)
        self.assertGreaterEqual(len({p[1] for p in spots}), 5)


if __name__ == "__main__":
    unittest.main()
