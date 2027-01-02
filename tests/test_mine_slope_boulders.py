# reads: world
import itertools
import json
import math
import os
import unittest

import numpy as np

from bake.side_pieces import side_pieces as sp

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
WIDE, DEEP = 16.0, 8.0
SCALE = math.sqrt(WIDE * DEEP / 256.0)
WAY = 1.3
OPEN = 0.9
MIDDLE = (624.0, -828.0)
MOST_AIR = 0.3
WORLD = os.path.join(ROOT, "data", "world")


def read(*path):
    with open(os.path.join(ROOT, *path), encoding="utf-8") as handle:
        return json.load(handle)


def kept_land():
    kept = read("tests", "fixtures", "mine_slope_land.json")
    rows, step, cell = np.array(kept["land"]), kept["step"], sp.CELL
    per = round(cell / step)
    west, north = (kept["west"] - step / 2.0) / cell + 0.5, (kept["north"] + step / 2.0) / cell - 0.5
    return sp.Ground(rows, west, north, rows.shape[1] // per, rows.shape[0] // per, per)


def hand():
    row = next(r for r in read("tools", "place_by_hand", "blue_mountains_mine_slope.json")["rooms"] if r["room"] == "map:744")
    return row["fields"]["hand"]


def air(item, ground, feet, height):
    """The most air under the foot of `item`, which stands on the ground under its middle."""
    grown, turn = item["height"] * SCALE / height, math.pi - math.radians(item["facing"])
    x, y = MIDDLE[0] + item["at"][0] * WIDE / 16.0, MIDDLE[1] + item["at"][1] * DEEP / 16.0
    foot = np.array(feet[item["pieces"][0]]) * grown
    foot = np.concatenate([foot * part for part in (0.25, 0.5, 0.75, 1.0)])
    east = foot[:, 0] * math.cos(turn) + foot[:, 1] * math.sin(turn)
    north = foot[:, 0] * math.sin(turn) - foot[:, 1] * math.cos(turn)
    return float((ground.at(x, y) - ground.at(x + east, y + north)).max())


def boulders():
    pieces = read("data", "props", "imported_pieces.json")["pieces"]
    out = []
    for item in hand():
        piece, turn = pieces[item["pieces"][0]], math.radians(item["facing"])
        grown = item["height"] * SCALE / piece["height"]
        wide, deep = piece["width"] * grown, piece["depth"] * grown
        half_x = (abs(wide * math.cos(turn)) + abs(deep * math.sin(turn))) / 2.0
        half_y = (abs(wide * math.sin(turn)) + abs(deep * math.cos(turn))) / 2.0
        x, y = item["at"][0] * WIDE / 16.0, item["at"][1] * DEEP / 16.0
        out.append((x - half_x, x + half_x, y - half_y, y + half_y, item["height"] * SCALE))
    return sorted(out)


class MineSlope(unittest.TestCase):
    def test_the_boulders_leave_the_way_down_free_and_close_the_rest_of_the_rim(self):
        spans = [(max(low, -8.0), min(high, 8.0)) for low, high, *_ in boulders()]
        self.assertFalse([s for s in spans if s[0] < WAY and s[1] > -WAY])
        for half in ([s for s in spans if s[1] < 0.0], [s for s in spans if s[0] > 0.0]):
            self.assertEqual(len(half), 3)
            for before, after in itertools.pairwise(half):
                self.assertLess(after[0] - before[1], OPEN)
        self.assertLess(spans[0][0] + 8.0, OPEN)
        self.assertLess(8.0 - spans[-1][1], OPEN)

    def test_they_are_low_and_stand_on_the_northern_rim(self):
        for _, _, south, north, high in boulders():
            self.assertTrue(1.2 < high < 1.6)
            self.assertGreater(south + north, 0.0)
            self.assertLess(north, DEEP / 2.0)

    def seated(self, ground):
        feet, pieces = read("tests", "fixtures", "mine_slope_land.json")["feet"], read("data", "props", "imported_pieces.json")["pieces"]
        for item in hand():
            with self.subTest(at=item["at"]):
                self.assertLess(air(item, ground, feet, pieces[item["pieces"][0]]["height"]), MOST_AIR)

    def test_no_boulder_hangs_over_a_notch_in_the_rim(self):
        self.seated(kept_land())

    def test_a_boulder_over_the_eastern_notch_is_seen(self):
        kept, height = read("tests", "fixtures", "mine_slope_land.json"), read("data", "props", "imported_pieces.json")["pieces"]["m1121_rock_angular"]["height"]
        hung = {"pieces": ["m1121_rock_angular"], "at": [6.9, 2.4], "height": 2.0, "facing": 280.0}
        self.assertGreater(air(hung, kept_land(), kept["feet"], height), 1.5)

    @unittest.skipUnless(os.path.exists(os.path.join(WORLD, "height_fine.bin")), "no baked world here")
    def test_no_boulder_hangs_on_the_baked_land(self):
        self.seated(sp.ground_of(WORLD))


if __name__ == "__main__":
    unittest.main()
