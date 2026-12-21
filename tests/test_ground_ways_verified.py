# tier: fast
"""FIX.1305: verify's rule of the ways over the ground (bake/verification/checks.py verify_ground_ways) stops a bake in which a way that is no
ledge carries a ledge's course or legs, which a figure would walk though nothing is drawn there.

    python3 -m unittest tests.test_ground_ways_verified
"""
import os
import sys
import tempfile
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.shared import land_samples  # noqa: E402
from bake.verification import checks  # noqa: E402
from bake.ways import ground_between, way_records  # noqa: E402
from tests.test_ledge_points import DOORS, Grid, rows_of, sheer  # noqa: E402


class GroundWaysVerified(unittest.TestCase):
    def verdict(self, way):
        grid, said = Grid(rows_of(sheer)), []
        ends = [("1", "up", way)]
        with tempfile.NamedTemporaryFile() as held, mock.patch.object(way_records, "path_in", lambda _folder: held.name), \
                mock.patch.object(way_records, "read", lambda _path: ends), mock.patch.object(way_records, "ends", iter), \
                mock.patch.object(way_records, "ground_way", lambda end: end), mock.patch.object(land_samples, "load_cuts", lambda _folder: None), \
                mock.patch.object(land_samples, "sample_drawn", lambda _f, _c, _b, x, y: grid.at(x * 16.0, -y * 16.0)), \
                mock.patch.object(land_samples, "sample_drawn_many", lambda _f, _c, _b, xs, ys: [grid.at(x * 16.0, -y * 16.0) for x, y in zip(xs, ys)]):
            checks.verify_ground_ways("", None, {"box": {}}, lambda good, text, *_rest: said.append((bool(good), text)))
        self.assertEqual(len(said), 1)
        return said[0]

    def ledge(self):
        grid = Grid(rows_of(sheer))
        a, b = ((x, grid.at(x, z), z) for x, z in DOORS)
        return dict(ground_between.between(grid, a, b, True, "ledge"), lo="1", hi="2")

    def test_a_ledge_passes_and_an_arrow_with_its_legs_or_course_does_not(self):
        self.assertTrue(self.verdict(self.ledge())[0])
        for kept in ("course", "legs"):
            way = dict(self.ledge(), piece="arrow", chosen_by="water")
            way.pop("legs" if kept == "course" else "course")
            good, text = self.verdict(way)
            self.assertFalse(good, kept)
            self.assertIn("1|2", text)
        way = self.ledge()
        ground_between.as_piece(way, "arrow", "water")
        self.assertTrue(self.verdict(way)[0])


if __name__ == "__main__":
    unittest.main()
