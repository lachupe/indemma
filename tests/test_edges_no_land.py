"""The edge step's producer, run as bake/transform_edges.py runs it (transform_edges.producer(): the bake folder an empty one, the story
off) on a small map under an open() tracer (tools/lib/opentrace.c, LD_PRELOAD) that records the Godot process running the producer only (OPENTRACE_EXE, OPENTRACE_SCRIPT: an import the launcher starts first is not the step). Every file of the project it opens is in the step's key
(manifest.godot_sums(), the files a layout load reads with it) or is an input the step is given (the ingested layers, the people's
record): an edit of any other would leave the Godot steps' outputs stale. It opens no file of data/world but those: no world, heights,
ledges, land rasters, way records, cave shell or found answers of any bake (FEAT.517; the user, 2026-12-05: "Lets try to break it and
make the map reproducible"). Run by hand without the empty folder, the producer refuses (exit 2). Needs a C compiler and Godot.

    python3 -m unittest tests.test_edges_no_land
"""
# runs: godot
# guards: src/*.gd scenes/*.tscn run.sh tools/godot_slot.sh tools/lib/opentrace.c
import os
import shutil
import subprocess
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT]
from bake import manifest, transform_edges  # noqa: E402
from tools.python_test_timeout import run_godot  # noqa: E402

MAP = os.path.join(ROOT, "tests", "fixtures", "ground_map")
GIVEN = {"data/world/people.json", "data/world/people.var"}
ENGINE_CACHE = ".godot/"


def opened_files():
    """The project's files the producer opened for reading (paths under ROOT), or None when no Godot slot came."""
    with tempfile.TemporaryDirectory() as tmp:
        shim = os.path.join(tmp, "opentrace.so")
        subprocess.run([shutil.which("cc") or shutil.which("gcc"), "-shared", "-fPIC", "-O2", "-o", shim,
                        os.path.join(ROOT, "tools", "lib", "opentrace.c"), "-ldl"], check=True)
        trace, emit = os.path.join(tmp, "opens.txt"), os.path.join(tmp, "emit.json.gz")
        cmd = transform_edges.producer(MAP, emit, {"view": os.path.join(tmp, "view.json")})
        env = dict(os.environ, LD_PRELOAD=shim, OPENTRACE_OUT=trace, OPENTRACE_EXE="godot",
                   OPENTRACE_SCRIPT=transform_edges.PRODUCER, INDEMMA_MAP_CHECK="0")
        code = run_godot(cmd, cwd=ROOT, env=env, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL).returncode
        if code == 75:
            return None
        if code != 0:
            raise AssertionError("the producer failed on %s (exit %d)" % (MAP, code))
        with open(trace, encoding="utf-8", errors="replace") as handle:
            paths = {os.path.realpath(os.path.join(ROOT, line.strip())) for line in handle if line.strip()}
    inside = os.path.realpath(ROOT) + os.sep
    return {p[len(inside):] for p in paths if p.startswith(inside) and os.path.isfile(p)}


def map_files():
    return {os.path.relpath(os.path.join(base, name), ROOT) for base, _dirs, names in os.walk(MAP) for name in names}


@unittest.skipUnless(shutil.which("cc") or shutil.which("gcc"), "no C compiler for the tracer")
class NoLand(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.opened = opened_files()

    def setUp(self):
        if self.opened is None:
            self.skipTest("no Godot slot came")

    def test_every_file_it_opens_is_in_its_key(self):
        key = set(manifest.godot_sums(manifest.GODOT_CODE["edges"]))
        inputs = manifest.ingested_files() | GIVEN | map_files()
        missing = sorted(rel for rel in self.opened if not rel.startswith(ENGINE_CACHE) and rel not in key and rel not in inputs)
        self.assertEqual(missing, [], "the edge producer read files no key of the Godot steps holds")

    def test_the_producer_opens_no_bake_output(self):
        world = manifest.WORLD_DATA + "/"
        read = {rel for rel in self.opened if rel.startswith(world)}
        self.assertEqual(sorted(rel for rel in read if manifest.bake_output(rel) and rel not in GIVEN), [],
                         "the edge producer read bake outputs")

    def test_the_producer_refuses_the_land(self):
        with tempfile.TemporaryDirectory() as tmp:
            cmd = transform_edges.producer(MAP, os.path.join(tmp, "emit.json.gz"), {})
            code = run_godot(cmd[3:], cwd=ROOT, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL).returncode
            if code == 75:
                self.skipTest("no Godot slot came")
            self.assertEqual(code, 2)
            self.assertFalse(os.path.exists(os.path.join(tmp, "emit.json.gz")))


if __name__ == "__main__":
    unittest.main()
