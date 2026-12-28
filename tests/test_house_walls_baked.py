"""A world baked with the house answers shows no kit-walled building on open land outside the exceptions (FEAT.271; the user,
2026-11-23: "the walls of the wall kits literally never appear in open terrain"). It reads the baked world (data/world/edges.json.gz),
so it runs after a bake; the answers themselves are checked before it, in tests/test_house_walls.py.

    python3 -m unittest tests.test_house_walls_baked
"""
# reads: world
import gzip
import importlib.util
import json
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT, os.path.join(ROOT, "tools"), os.path.join(ROOT, "tests")]
WORLD = os.path.join(ROOT, "data", "world")

from test_house_walls import exceptions, rows  # noqa: E402

from tests.old_bake_support import needs_bake  # noqa: E402


class Baked(unittest.TestCase):
    @needs_bake
    def test_the_baked_world_has_no_kit_walled_building_on_open_land(self):
        placed = [m for r in rows() if r["status"] == "in place" for m in r["rooms"]]
        path = os.path.join(WORLD, "edges.json.gz")
        if not placed or not os.path.exists(path):
            self.skipTest("no baked world")
        with gzip.open(path, "rt", encoding="utf-8") as handle:
            table = json.load(handle)
        models = table.get("models") or {}
        framed = {r for f in (table.get("frames") or {}).values() for r in f["rooms"]}
        if not set(placed) & set(models):
            self.skipTest("this world was baked before the buildings' models")
        spec = importlib.util.spec_from_file_location("houses_census", os.path.join(ROOT, "tools", "house_census.py"))
        census = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(census)
        from bake.shared import mapxml, paths
        found = census.run(WORLD, mapxml.default_map(), os.path.join(paths.ROOT, "data", "overlays", "found.json"))
        allowed = dict(exceptions(), **{r["rooms"][0]: r["why"] for r in rows() if r["status"] == "as it is"})
        unbaked = set(placed) - set(models)     # answered after this world was baked: its next bake draws them (a building with no answer still fails)
        unbaked |= {m for r in rows() if r["status"] in ("proposed", "joins", "apart") for m in r["rooms"] if m not in framed}     # its place comes with the next bake
        left = ["%s %s" % (r["rooms"][0], r["name"]) for r in found if r["drawn"] == "kit walls" and r["rooms"][0] not in allowed and not set(r["rooms"]) & unbaked]
        self.assertEqual(left, [], "kit walls on open land: give the building a model, or a named exception with its reason")


if __name__ == "__main__":
    unittest.main()
