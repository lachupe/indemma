"""The drawn relief of a room (ReliefHeight.drawn_height), one rule in two languages: bake/shared/relief_height.py answers every row of
tests/fixtures/parity/relief_height.json as the game's src/shared/map/height/relief_height.gd does; tests/relief_height_smoke.gd holds the
game's side to the same rows.

    python3 -m unittest tests.test_relief_height
"""
import json
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.shared import relief_height  # noqa: E402

FIXTURE = os.path.join(ROOT, "tests", "fixtures", "parity", "relief_height.json")


class ReliefHeightParity(unittest.TestCase):
    def test_every_row_is_drawn_at_the_games_height(self):
        with open(FIXTURE, encoding="utf-8") as handle:
            doc = json.load(handle)
        self.assertTrue(doc["rows"])
        for number, row in enumerate(doc["rows"]):
            got = relief_height.drawn_height(row["relief"], row["edge"], tuple(row["at"]))
            self.assertAlmostEqual(got, row["height"], delta=doc["within"], msg="row %d at %s" % (number, row["at"]))


class GodotNumbers(unittest.TestCase):
    def test_a_half_rounds_away_from_zero(self):
        self.assertEqual([relief_height.roundf(x) for x in (2.5, -2.5, 0.5, 1.4)], [3.0, -3.0, 1.0, 1.0])

    def test_a_vector_constants_numbers_are_float32(self):
        for number in relief_height.KNOLL_HEIGHT + relief_height.KNOLL_RADIUS:
            self.assertEqual(relief_height.r(number), number)


if __name__ == "__main__":
    unittest.main()
