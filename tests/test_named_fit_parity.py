"""FIX.935 (ADR 0425): a named house model's scale over its drawn box is one rule on both sides. bake/planes/building_size.py
named_fit() answers the rows of tests/fixtures/parity/named_fit.json as SmialModel.named_fit() does (tests/named_house_lid_smoke.gd):
alike every way, inside the box, no taller than a storey."""
import json
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.planes import building_size  # noqa: E402

FIXTURE = os.path.join(ROOT, "tests", "fixtures", "parity", "named_fit.json")


class NamedFitParity(unittest.TestCase):
    def test_rows(self):
        with open(FIXTURE, encoding="utf-8") as handle:
            rows = json.load(handle)["rows"]
        for row in rows:
            size = tuple(row["size"])
            scale = building_size.named_fit(row["across"], row["deep"], size)
            self.assertAlmostEqual(scale, row["scale"], places=5, msg=row)
            self.assertLessEqual(size[0] * scale, row["across"] + 1e-6, row)
            self.assertLessEqual(size[2] * scale, row["deep"] + 1e-6, row)


if __name__ == "__main__":
    unittest.main()
