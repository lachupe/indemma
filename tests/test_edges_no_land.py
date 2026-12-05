"""The edge step's producer reads no land (FEAT.517; the user, 2026-12-05: "Lets try to break it and make the map reproducible"): run
as bake/transform_edges.py runs it (transform_edges.producer(): the bake folder an empty one, the story off) on a small map under an
open() tracer (tools/lib/opentrace.c, LD_PRELOAD), it opens no file of data/world but the inputs the step names (people.json and
transform_edges.DATA_READS): no world, heights, ledges, land rasters, way records, cave shell or found answers of any bake. Run the
producer by hand without the empty folder and it refuses (exit 2). Needs a C compiler and Godot; skipped without them.

    python3 -m unittest tests.test_edges_no_land
"""
import os
import shutil
import subprocess
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT]
from bake import transform_edges  # noqa: E402

MAP = os.path.join(ROOT, "tests", "fixtures", "ground_map.xml")
ALLOWED = {"data/world/people.json"} | {rel for rel in transform_edges.DATA_READS if rel.startswith("data/world/")}


@unittest.skipUnless(shutil.which("cc") or shutil.which("gcc"), "no C compiler for the tracer")
class NoLand(unittest.TestCase):
    def test_the_producer_opens_no_bake_output(self):
        with tempfile.TemporaryDirectory() as tmp:
            shim = os.path.join(tmp, "opentrace.so")
            subprocess.run([shutil.which("cc") or shutil.which("gcc"), "-shared", "-fPIC", "-O2", "-o", shim,
                            os.path.join(ROOT, "tools", "lib", "opentrace.c"), "-ldl"], check=True)
            trace, emit = os.path.join(tmp, "opens.txt"), os.path.join(tmp, "emit.json.gz")
            cmd = transform_edges.producer(MAP, emit, {"view": os.path.join(tmp, "view.json")})
            # INDEMMA_MAP_CHECK=0: run.sh's map warning (tools/store_check.py map-warn) reads the bake's world.json; it is the wrapper's,
            # not the producer's, and shapes no byte of the table
            env = dict(os.environ, LD_PRELOAD=shim, OPENTRACE_OUT=trace, INDEMMA_MAP_CHECK="0")
            code = subprocess.call(cmd, cwd=ROOT, env=env, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            if code == 75:
                self.skipTest("no Godot slot came")
            self.assertEqual(code, 0, "the producer failed on %s" % MAP)
            world = os.path.join(ROOT, "data", "world") + os.sep
            with open(trace, encoding="utf-8", errors="replace") as handle:
                opened = {os.path.relpath(p, ROOT) for p in (line.strip() for line in handle) if p.startswith(world)}
        self.assertTrue(os.path.isfile(MAP))
        self.assertEqual(sorted(opened - ALLOWED), [], "the edge producer read bake outputs")

    def test_the_producer_refuses_the_land(self):
        with tempfile.TemporaryDirectory() as tmp:
            cmd = transform_edges.producer(MAP, os.path.join(tmp, "emit.json.gz"), {})
            code = subprocess.call(cmd[3:], cwd=ROOT, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)   # without the env: data/world
            if code == 75:
                self.skipTest("no Godot slot came")
            self.assertEqual(code, 2)
            self.assertFalse(os.path.exists(os.path.join(tmp, "emit.json.gz")))


if __name__ == "__main__":
    unittest.main()
