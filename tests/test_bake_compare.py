"""bake/tools/compare.py on tiny made-up bake dirs: equal bakes whatever their timings, days and paths; a changed byte
of a .bin or a changed value of a .json(.gz) is named.

    python3 -m unittest tests.test_bake_compare        (or tests/run_all.sh python_unittests)
"""
import contextlib
import gzip
import io
import json
import os
import shutil
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))
from bake.tools import compare  # noqa: E402


def make_bake(root, made="2026-10-21", seconds=1.5, height=b"\x00\x01\x02", floor=3.25, path_cells=None):
    os.makedirs(os.path.join(root, "sub"), exist_ok=True)
    with open(os.path.join(root, "height_fine.bin"), "wb") as handle:
        handle.write(height)
    with open(os.path.join(root, "world.json"), "w") as handle:
        json.dump({"schema": 1, "made": made, "timings": {"surface": seconds}, "dump": os.path.join(root, "inputs.pkl"),
                   "note": "written into %s" % root,
                   "surface": {"tile_seconds_sum": seconds * 9, "cg_iterations": int(seconds * 100), "rooms": {"7": {"floor": floor}},
                               "mountain": {"unpit_seconds": seconds * 2}},
                   "river": {"path": path_cells or [[1, 2], [3, 4]]}}, handle)
    with gzip.open(os.path.join(root, "sub", "features.json.gz"), "wt") as handle:
        json.dump({"timing": {"all": seconds}, "features": [{"id": 1, "seconds": seconds}]}, handle)
    with open(os.path.join(root, "bake.log"), "w") as handle:
        handle.write("took %s s\n" % seconds)


class BakeCompare(unittest.TestCase):
    def setUp(self):
        self.root = tempfile.mkdtemp(prefix="bake-compare-test-")
        self.a, self.b = os.path.join(self.root, "a"), os.path.join(self.root, "b")

    def tearDown(self):
        shutil.rmtree(self.root, ignore_errors=True)

    def run_compare(self):
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            code = compare.main([self.a, self.b])
        return code, out.getvalue()

    def test_equal_whatever_the_run(self):
        make_bake(self.a, made="2026-10-21", seconds=1.5)
        make_bake(self.b, made="2027-01-01", seconds=99.0)
        code, out = self.run_compare()
        self.assertEqual(code, 0, out)
        self.assertIn("EQUAL: 3 files (1 bin, 2 json)", out)

    def test_a_bin_byte(self):
        make_bake(self.a)
        make_bake(self.b, height=b"\x00\x01\x03")
        code, out = self.run_compare()
        self.assertEqual(code, 1)
        self.assertIn("height_fine.bin", out.splitlines()[-1])

    def test_a_json_value_names_its_key_path(self):
        make_bake(self.a)
        make_bake(self.b, floor=3.5)
        code, out = self.run_compare()
        self.assertEqual(code, 1)
        self.assertIn("$.surface.rooms.7.floor: 3.25 != 3.5", out)

    def test_a_path_that_is_cells_counts(self):
        make_bake(self.a)
        make_bake(self.b, path_cells=[[1, 2], [3, 5]])
        code, out = self.run_compare()
        self.assertEqual(code, 1)
        self.assertIn("$.river.path[1][1]", out)

    def test_a_file_in_one_dir_only(self):
        make_bake(self.a)
        make_bake(self.b)
        Path(self.b, "extra.bin").write_bytes(b"x")
        code, out = self.run_compare()
        self.assertEqual(code, 1)
        self.assertIn("only B", out)

    def test_a_gz_json_value(self):
        make_bake(self.a)
        make_bake(self.b)
        with gzip.open(os.path.join(self.b, "sub", "features.json.gz"), "wt") as handle:
            json.dump({"timing": {"all": 2}, "features": [{"id": 2, "seconds": 1}]}, handle)
        code, out = self.run_compare()
        self.assertEqual(code, 1)
        self.assertIn("$.features[0].id: 1 != 2", out)

    def test_missing_dir_is_usage(self):
        make_bake(self.a)
        with contextlib.redirect_stderr(io.StringIO()):
            self.assertEqual(compare.main([self.a, os.path.join(self.root, "none")]), 2)


if __name__ == "__main__":
    unittest.main()
