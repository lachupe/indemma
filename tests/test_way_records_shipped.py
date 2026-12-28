"""FIX.1233: over the shipped way records, every way down that is only an arrow and runs over no ground still carries its
opening, unless the ways step left that end closed (no_opening).

    python3 -m unittest tests.test_way_records_shipped
"""
# reads: world
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.shared import way_shape as ws  # noqa: E402
from bake.ways import way_encode, way_records  # noqa: E402

SHIPPED = way_records.path_in(os.path.join(ROOT, "data", "world"))


class Shipped(unittest.TestCase):
    @unittest.skipUnless(os.path.exists(SHIPPED), "no shipped way records")
    def test_an_arrow_way_down_carries_its_opening(self):
        arrows = {room: ends["down"] for room, ends in way_records.read(SHIPPED)["ends"].items()
                  if ends.get("down", {}).get("arrow") and not ends["down"].get("ground")}
        self.assertTrue(arrows)
        closed = [room for room, end in arrows.items()
                  if "opening_off" not in end and ws.has_down_opening(way_encode.decode(end, "down"))]
        self.assertEqual(sorted(closed, key=int)[:10], [])


if __name__ == "__main__":
    unittest.main()
