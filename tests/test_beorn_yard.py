from __future__ import annotations

import math
import unittest

import numpy as np
from itertools import combinations
from pathlib import Path

from bake.inputs import ring_course, town_hedge
from bake.layout_py.overlay_check import patch_error, space_error
from tests.test_beorn_farm import fitted_rects, HALL_GROUND, farm_ways, far_from_line, far_from_point, placements, read, rect_of, room_words
from tools.house_lab.beorn_farm import CELL, FARM_SPACE, reach_of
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


class HedgeRing(unittest.TestCase):
    def test_ring_encloses_the_real_farm_and_leaves_every_way_clear(self):
        space = read("data/overlays/layout_hand.json")["spaces"][FARM_SPACE]
        hedge = space["earthworks"]["hedge"]
        self.assertEqual(space_error(space), "")
        self.assertEqual(town_hedge.fault(hedge), "")
        band, = town_hedge.curves(hedge)
        world = (band - 0.5) * np.array((CELL, -CELL))
        at, ways = farm_ways()
        for middle in at.values():
            self.assertTrue(ring_course.inside([tuple(p) for p in world], *middle))
        for a, b in ways:
            self.assertGreater(min(reach_of(p, a, b) for p in world), 3 + hedge["width"] / 2)
        hall = (HALL_GROUND[0] * CELL, HALL_GROUND[1] * CELL, -HALL_GROUND[3] * CELL, -HALL_GROUND[2] * CELL)
        buildings = [hall] + [rect for _name, rect, _height in fitted_rects(at)]
        for key, name, row in placements():
            spot = (at[key][0] + row["at"][0], at[key][1] - row["at"][1])
            buildings.append(rect_of(row, spot, row["facing"]))
        for rect in buildings:
            x0, x1, z0, z1 = rect
            for p in ((x0, z0), (x0, z1), (x1, z0), (x1, z1)):
                self.assertTrue(ring_course.inside([tuple(v) for v in world], *p))
            self.assertGreater(min(far_from_point(rect, p) for p in world), hedge["width"] / 2 + 0.6)
        for x, z in yard.hive_spots():
            origin = at[yard.HIVE_ROOM]
            self.assertGreater(min(math.dist((origin[0] + x, origin[1] + z), p) for p in world), hedge["width"] / 2 + 0.65)

    def test_the_one_gap_belongs_to_the_gate_side(self):
        layout = read("data/overlays/layout_hand.json")
        hedge = layout["spaces"][FARM_SPACE]["earthworks"]["hedge"]
        start, end = hedge["lines"][0][0], hedge["lines"][0][-1]
        middle = layout["rooms"]["mume:2706771"]["local"]["at"]
        self.assertEqual(start, [middle[0] - 0.5, middle[1] + 0.5])
        self.assertEqual(end, [middle[0] - 0.5, middle[1] - 0.5])
        row = read("data/overlays/readings.json")["rooms"]["mume:2706771"]
        self.assertEqual(patch_error(row), "")
        self.assertEqual(row["boundaries"]["west"], "hedge")
        self.assertTrue(row["side_kinds"]["west"]["seen"])
        self.assertTrue(row["side_kinds"]["west"]["gate"])


class OldOaks(unittest.TestCase):
    def test_oaks_leave_the_farm_ways_roofs_and_hedge_clear(self):
        readings = read("data/overlays/readings.json")["rooms"]
        pieces = read("data/props/imported_pieces.json")["pieces"]
        layout = read("data/overlays/layout_hand.json")
        hedge = layout["spaces"][FARM_SPACE]["earthworks"]["hedge"]
        band, = town_hedge.curves(hedge)
        world = (band - 0.5) * np.array((CELL, -CELL))
        places, ways = farm_ways()
        origin = np.array(places["mume:2004822"])
        farm_ways_relative = [(np.array(a) - origin, np.array(b) - origin) for a, b in ways]
        outside_ways = [((0, 0), (16, 0)), ((0, 0), (-16, 0)), ((0, 0), (0, 16)), ((0, 0), (0, -16))]
        houses = [(tuple(v - origin[0 if i < 2 else 1] for i, v in enumerate(rect)), height)
                  for _name, rect, height in fitted_rects(places)]
        for key, _name, row in placements():
            at = (places[key][0] + row["at"][0], places[key][1] - row["at"][1])
            box = rect_of(row, at, row["facing"])
            houses.append((tuple(v - origin[0 if i < 2 else 1] for i, v in enumerate(box)), row["height"]))
        houses.extend([((-12, -8, 8, 28), 5.6), ((8, 12, 8, 28), 5.6), ((-8, 8, 18, 28), 9.5), ((-12, 12, 28, 32), 5.5)])
        inside, outside = 0, 0
        for key in (*layout["spaces"][FARM_SPACE]["rooms"], "mume:12408278"):
            for row in readings.get(key, {}).get("hand", []):
                if row["prop"] != "tree":
                    continue
                spec = pieces[row["pieces"][0]]
                self.assertTrue(spec["tree"])
                self.assertGreaterEqual(row["height"], 13)
                self.assertLessEqual(max(map(abs, row["at"])), 8)
                path = Path(farm.ROOT) / spec["path"][len("res://"):]
                model = Model(path.read_bytes(), path.parent)
                primitive, = model.primitives()
                vertices = model.read(primitive["attributes"]["POSITION"]) * (row["height"] / spec["height"])
                angle = math.radians(180 - row["facing"])
                c, s = math.cos(angle), math.sin(angle)
                cells = layout["rooms"].get(key, {}).get("size", {}).get("cells", [1.0, 1.0])
                spot = np.array((row["at"][0] * cells[0], -row["at"][1] * cells[1]))
                if key in places:
                    spot += np.array(places[key]) - origin
                x = vertices[:, 0] * c + vertices[:, 2] * s + spot[0]
                y = vertices[:, 1]
                z = -vertices[:, 0] * s + vertices[:, 2] * c + spot[1]
                trunk = y < 2.5
                box = (x[trunk].min(), x[trunk].max(), z[trunk].min(), z[trunk].max())
                if key in places:
                    inside += 1
                    for a, b in farm_ways_relative:
                        self.assertGreaterEqual(far_from_line(box, a, b), 3.0)
                    self.assertGreater(min(far_from_point(box, p - origin) for p in world), hedge["width"] / 2 + 0.5)
                    for (x0, x1, z0, z1), height in houses:
                        self.assertFalse(np.any((x >= x0) & (x <= x1) & (z >= z0) & (z <= z1) & (y <= height)), key)
                else:
                    outside += 1
                    for a, b in outside_ways:
                        self.assertGreaterEqual(far_from_line(box, a, b), 3.0)
        self.assertGreaterEqual(inside, 3)
        self.assertGreaterEqual(outside, 2)


if __name__ == "__main__":
    unittest.main()
