# tier: fast
from __future__ import annotations

import copy
import json
import os
import subprocess
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.shared import code_ran, manifest, way_shape  # noqa: E402

GODOT_READER = "src/shared/map/way_shape.gd"
PYTHON_READER = "bake/shared/way_shape.py"
CUTS = {"back", "sides", "middle", "rect", "front", "whole", "none"}


def shown(table):
    return {name for name in table if not name.startswith("_")}


class Table(unittest.TestCase):
    def setUp(self):
        self.table = way_shape.table()

    def test_a_walked_way_under_a_door_opens_no_more_than_a_lid(self):
        for kind in ("stairs", "slope"):
            whole = way_shape.hole({"way": kind})
            lid = way_shape.hole({"way": kind, "way_door": True})
            self.assertLessEqual(float(max(lid[2], lid[3])), 2.0)
            self.assertAlmostEqual(float(lid[1]), float(whole[1]))
            self.assertLess(float(lid[3]), float(whole[3]))

    def test_every_row_is_of_a_known_kind(self):
        kinds = set(self.table["kinds"])
        for section in ("sizes", "titles", "holes", "stands"):
            self.assertFalse(shown(self.table[section]) - kinds, section)
        self.assertFalse(set(self.table["climbed"]) - kinds)
        self.assertFalse(set(self.table["hatches"]["up"]) - kinds)
        self.assertEqual(set(self.table["titles"]), kinds)

    def test_a_climbed_kind_has_a_size_and_a_stand_each_way(self):
        for kind in self.table["climbed"]:
            self.assertIn(kind, self.table["sizes"])
            self.assertEqual(set(self.table["stands"][kind]), {"up", "down"}, kind)

    def test_every_opening_is_cut_by_a_known_rule(self):
        for kind in shown(self.table["holes"]):
            self.assertIn(self.table["holes"][kind]["cut"], CUTS, kind)

    def test_every_number_is_positive(self):
        for name, value in self.table["numbers"].items():
            self.assertGreater(value, 0.0, name)

    def test_both_ways_out_have_a_place_and_a_stairwell(self):
        for direction in ("up", "down"):
            self.assertEqual(len(self.table["exits"][direction]["at"]), 2)
            self.assertEqual(len(self.table["stairwell"][direction]), 4)


class Reader(unittest.TestCase):
    def test_the_answers_follow_the_table_given(self):
        with tempfile.TemporaryDirectory() as project:
            held = os.path.join(project, way_shape.TABLE)
            os.makedirs(os.path.dirname(held))
            table = copy.deepcopy(way_shape.table())
            table["built_spaces"] = ["made-up"]
            table["numbers"]["deck_width"] += 1.0
            with open(held, "w", encoding="utf-8") as handle:
                json.dump(table, handle)
            code_ran.clear_memos()
            self.assertEqual(way_shape.built_spaces(project), ("made-up",))
            self.assertEqual(way_shape.number("deck_width", project), way_shape.number("deck_width") + 1.0)


class OneTable(unittest.TestCase):
    def test_both_languages_read_the_one_file(self):
        with open(os.path.join(ROOT, GODOT_READER), encoding="utf-8") as handle:
            self.assertIn('"res://%s"' % way_shape.TABLE, handle.read())

    def test_no_other_script_reads_the_table(self):
        named = subprocess.run(["git", "grep", "-l", os.path.basename(way_shape.TABLE), "--", "*.gd", "*.py"], cwd=ROOT,
                               capture_output=True, text=True, check=False).stdout.split()
        self.assertEqual(sorted(set(named) - {GODOT_READER, PYTHON_READER, "tests/test_way_shapes.py"}), [])

    def test_every_godot_step_that_draws_a_way_holds_the_table_in_its_data(self):
        readers = {step: scripts for step, scripts in manifest.godot_scripts().items() if GODOT_READER in manifest.gd_files(*scripts)}
        for step, scripts in readers.items():
            self.assertIn(way_shape.TABLE, manifest.gd_data(*scripts), step)

    def test_every_python_step_that_reads_the_table_holds_it_in_its_key(self):
        reader = os.path.join(ROOT, PYTHON_READER)
        readers = [name for name, row in manifest.STEP_CODE.items()
                   if row.python and reader in (os.path.abspath(path) for path in manifest.code_files(*row.python, stop=row.stop))]
        self.assertIn("rooms", readers)
        for name in readers:
            self.assertIn(way_shape.TABLE, manifest.STEP_CODE[name].data, name)


if __name__ == "__main__":
    unittest.main()
