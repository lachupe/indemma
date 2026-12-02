"""way.side (FIX.794, FIX.793 S3): every way through a side is decided once, by WaySides' rows() in the edge step (bake/steps/bake_edges.gd,
edges.json.gz "sides"), and bake/steps/bake_ways.gd carries those rows unchanged into ways.json.gz "sides" for the game. The carried copy
never drifts: the two files of one bake hold the same rows, row for row. Checked on the bake folder (data/world) where both files hold the
section; a world baked before FIX.793 S3 has none to compare.

    python3 -m unittest tests.test_way_sides_carried
"""
import gzip
import json
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake import way_records  # noqa: E402

WORLD = os.path.join(ROOT, "data", "world")


def section(name):
    path = os.path.join(WORLD, name)
    if not os.path.exists(path):
        return None
    with gzip.open(path, "rt", encoding="utf-8") as handle:
        doc = json.load(handle)
    return doc.get("sides") if isinstance(doc, dict) else None


class Carried(unittest.TestCase):
    def test_the_game_reads_the_rows_the_edge_step_decided(self):
        decided, carried = section("edges.json.gz"), section("ways.json.gz")
        if decided is None or carried is None:
            self.skipTest("the bake folder holds no sides in both files yet (a world baked before FIX.793 S3)")
        self.assertEqual(decided.get("schema"), carried.get("schema"))
        a, b = way_records.sides({"sides": decided}), way_records.sides({"sides": carried})
        self.assertEqual(sorted(a), sorted(b), "the same edges have a row in both files")
        drifted = [key for key in a if a[key] != b[key]]
        self.assertEqual(drifted, [], "rows changed between the edge step and the ways file: %s" % drifted[:5])

    def test_the_reader_takes_the_section(self):
        row = {"key": "1:north|3:south", "faces": {"a": {"room": "1", "window": {"at": [0.0, 8.0], "width": 1.2}}}}
        doc = {"sides": {"schema": 1, "rows": {row["key"]: row}}}
        self.assertEqual(way_records.sides(doc), {row["key"]: row})
        self.assertEqual(way_records.window_of(row, "1")["width"], 1.2)
        self.assertIsNone(way_records.window_of(row, "3"))
        self.assertEqual(way_records.sides({}), {})


if __name__ == "__main__":
    unittest.main()
