"""FIX.800 step 5 (ADR 0212): the sky a terrain alone gives is one rule on both sides. bake/sky.py terrain_sky() answers the
rows of tests/fixtures/parity/terrain_sky.json as bake/steps/found_tool.gd terrain_sky() does (tests/sky_parity_smoke.gd);
the found layer records the rule's sky only where it differs from that, so a Python answer that differs is a wrong sky."""
import json
import os
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake import sky  # noqa: E402

FIXTURE = os.path.join(ROOT, "tests", "fixtures", "parity", "terrain_sky.json")


class SkyParity(unittest.TestCase):
    def test_terrain_rows(self):
        with open(FIXTURE, encoding="utf-8") as handle:
            rows = json.load(handle)["rows"]
        for terrain, expected in rows.items():
            self.assertEqual(sky.terrain_sky(terrain), expected, terrain)

    def test_recorded_sky_wins_over_the_terrain(self):
        with tempfile.TemporaryDirectory() as folder:
            path = os.path.join(folder, "found.json")
            with open(path, "w", encoding="utf-8") as handle:
                json.dump({"facts": {"sky": {"mume:7": "underground"}}}, handle)
            skies = sky.recorded(path)
        self.assertEqual(sky.sky_of("mume:7", "CITY", skies), "underground")
        self.assertEqual(sky.sky_of("mume:8", "INDOORS", skies), "roofed")
        self.assertTrue(sky.covered("roofed") and not sky.covered("open"))

    def test_skies_by_map_id(self):
        mm = {1: {"server": "7", "terrain": "CITY"}, 2: {"server": "9", "terrain": "TUNNEL"}}
        found = sky.Skies(dict((i, "mume:" + r["server"]) for i, r in mm.items()), {1: "CITY", 2: "TUNNEL"}, {"mume:7": "roofed"})
        self.assertEqual((found.of(1), found.of(2)), ("roofed", "underground"))


if __name__ == "__main__":
    unittest.main()
