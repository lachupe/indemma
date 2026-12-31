import json
import math
import os
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
WIDE, DEEP = 16.0, 8.0
SCALE = math.sqrt(WIDE * DEEP / 256.0)
WAY = 1.3
OPEN = 0.9


def read(*path):
    with open(os.path.join(ROOT, *path), encoding="utf-8") as handle:
        return json.load(handle)


def boulders():
    pieces = read("data", "props", "imported_pieces.json")["pieces"]
    row = next(r for r in read("tools", "place_by_hand", "blue_mountains_mine_slope.json")["rooms"] if r["room"] == "map:744")
    out = []
    for item in row["fields"]["hand"]:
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
            for before, after in zip(half, half[1:], strict=False):
                self.assertLess(after[0] - before[1], OPEN)
        self.assertLess(spans[0][0] + 8.0, OPEN)
        self.assertLess(8.0 - spans[-1][1], OPEN)

    def test_they_are_low_and_stand_on_the_northern_rim(self):
        for _, _, south, north, high in boulders():
            self.assertTrue(1.2 < high < 1.6)
            self.assertGreater(south, 0.0)
            self.assertLess(north, DEEP / 2.0)


if __name__ == "__main__":
    unittest.main()
