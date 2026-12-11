"""The land's files hold the land, not the run that wrote it (FIX.975, fact bake.run_timings): what the surface stage and the
mountains' field hand world.json, surface.json and heights.json is the same from a run that computes everything and from a run that
reads everything back. The clocks of the two runs tick at other rates, so any duration kept would differ."""
import itertools
import json
import os
import sys
import tempfile
import time
import unittest
from unittest import mock

TESTS = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(TESTS)
sys.path.insert(0, os.path.join(ROOT, "tools"))
sys.path.insert(0, ROOT)
from bake.surface import surface_io
from bake.surface import surface_bake
from bake.mountain import field as mountain  # noqa: E402
from bake.shared.store import Store  # noqa: E402
from tests import test_bake_manifest, test_mountain_blocks  # noqa: E402


def clock(step):
    ticks, began = itertools.count(1), time.time()
    return mock.patch.object(time, "time", lambda: began + step * next(ticks))


def files_of(folder):
    out = {}
    for name in sorted(os.listdir(folder)):
        with open(os.path.join(folder, name), "rb") as handle:
            out[name] = handle.read()
    return out


class TheSurfaceStage(unittest.TestCase):
    def written(self, cache, step):
        inputs = test_bake_manifest.TileCache.inputs()
        with clock(step), tempfile.TemporaryDirectory() as folder:
            result = surface_bake.build(inputs, "quick", 2, lambda line: None, cache=cache)
            entry = surface_io.write_surface(folder, result, inputs["box"], 4)
            return result["timing"], json.loads(json.dumps(entry)), files_of(folder)

    def test_a_run_that_solves_and_a_run_that_reads_back_write_the_same(self):
        with tempfile.TemporaryDirectory() as cache:
            cold_run, cold_entry, cold_files = self.written(cache, 1.0)
            warm_run, warm_entry, warm_files = self.written(cache, 50.0)
        self.assertEqual(cold_run["tiles_cached"], 0)
        self.assertEqual(warm_run["tiles_cached"], warm_run["tiles"])
        self.assertNotEqual(cold_run["total"], warm_run["total"])
        self.assertIn("surface.json", cold_files)
        self.assertEqual(warm_entry, cold_entry)
        self.assertEqual(sorted(warm_files), sorted(cold_files))
        for name in cold_files:
            self.assertEqual(warm_files[name], cold_files[name], name)


class TheMountainsField(unittest.TestCase):
    def test_a_run_that_makes_the_blocks_and_a_run_that_reads_them_back_report_the_same(self):
        inputs = test_mountain_blocks.fixture()
        with tempfile.TemporaryDirectory() as folder:
            store = Store(os.path.join(folder, "pieces.sqlite"))
            self.addCleanup(store.close)
            with clock(1.0):
                cold_field, cold = test_mountain_blocks.build(*inputs, pieces={"store": store}, block=96)
            with clock(50.0):
                warm_field, warm = test_mountain_blocks.build(*inputs, pieces={"store": store}, block=96)
        self.assertGreater(cold_field.run["blocks"]["made"], 0)
        self.assertEqual(warm_field.run["blocks"], {"made": 0, "read_back": cold_field.run["blocks"]["made"]})
        self.assertNotEqual(cold_field.run["seconds"], warm_field.run["seconds"])
        self.assertEqual(json.dumps(warm, sort_keys=True), json.dumps(cold, sort_keys=True))
        self.assertEqual(sorted(mountain.MountainField.from_state(warm_field.state()).run), [])


if __name__ == "__main__":
    unittest.main()
