"""The ground colour a terrain gives is one table on both sides: the layout port's ground_edges.py holds the rows of
tests/fixtures/parity/ground_colours.json, as GroundKinds and RoomFloor do (tests/ground_colours_parity_smoke.gd)."""
import json
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.layout_py import ground_edges  # noqa: E402

FIXTURE = os.path.join(ROOT, "tests", "fixtures", "parity", "ground_colours.json")


class GroundColoursParity(unittest.TestCase):
    def test_the_rows(self):
        with open(FIXTURE, encoding="utf-8") as handle:
            rows = json.load(handle)
        self.assertEqual(ground_edges.COLOURS, rows["colours"])
        self.assertEqual(ground_edges.COLOUR_NONE, rows["none"])


if __name__ == "__main__":
    unittest.main()
