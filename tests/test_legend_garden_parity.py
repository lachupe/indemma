"""FEAT.633: whether a legend home is a garden of a town with the town look is one rule on both sides. bake/layout_py/layout_placement.py
legend_garden() answers the rows of tests/fixtures/parity/legend_garden.json as LayoutPlacement.legend_garden() does
(tests/legend_garden_parity_smoke.gd), over the real towns of data/house_kit/plot_houses.json."""
import json
import os
import sys
import unittest
from types import SimpleNamespace

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.layout_py import layout_placement  # noqa: E402

FIXTURE = os.path.join(ROOT, "tests", "fixtures", "parity", "legend_garden.json")


class LegendGardenParity(unittest.TestCase):
    def test_the_rows(self):
        with open(FIXTURE, encoding="utf-8") as handle:
            rows = json.load(handle)["rows"]
        for row in rows:
            layout = SimpleNamespace(frames=SimpleNamespace(frame_of={"2": row["frame"]}), rects=SimpleNamespace(realised={}))
            record = json.loads(json.dumps(row["record"]))
            layout_placement.legend_garden(layout, record)
            self.assertEqual(bool(record.get("legend_garden", False)), row["garden"], row["name"])

    def test_the_towns_with_a_look_are_the_fixtures(self):
        self.assertTrue({"space:fornost-erain", "space:tharbad"} <= layout_placement.towns())
        self.assertNotIn("space:somewhere", layout_placement.towns())


if __name__ == "__main__":
    unittest.main()
