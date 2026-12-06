"""The way-shape table (data/props/way_shapes.json) and its Python reader bake/ways/shape.py: what any correct table holds,
that the reader answers from the table it is given, and that an edit of the table moves the key of every bake step whose code
reads it."""
from __future__ import annotations

import copy
import os
import shutil
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT, os.path.join(ROOT, "tools")]
from bake import manifest, transform_rooms  # noqa: E402
from bake.room_facts import ways as room_ways  # noqa: E402
from bake.ways import shape  # noqa: E402

READER = "src/shared/map/way_shape.gd"
PYTHON_READER = "bake/ways/shape.py"


def inside(inner, outer):
    slack = 1e-5
    return (inner[0] >= outer[0] - slack and inner[1] >= outer[1] - slack and inner[0] + inner[2] <= outer[0] + outer[2] + slack
            and inner[1] + inner[3] <= outer[1] + outer[3] + slack)


class Table(unittest.TestCase):
    def setUp(self):
        self.table = shape.read()

    def test_the_rooms_step_reads_the_same_table(self):
        self.assertEqual(room_ways.shapes(), self.table)

    def test_every_row_is_of_a_known_kind(self):
        kinds = set(self.table["kinds"])
        for section in ("sizes", "titles", "holes", "stands"):
            rows = {name for name in self.table[section] if not name.startswith("_")}
            self.assertFalse(rows - kinds, section)
        self.assertFalse(set(self.table["climbed"]) - kinds)
        self.assertFalse({name for name in self.table["hatches"]["up"]} - kinds)
        self.assertEqual(set(self.table["titles"]), kinds)

    def test_a_climbed_kind_has_a_size_and_a_stand_each_way(self):
        for kind in self.table["climbed"]:
            self.assertIn(kind, self.table["sizes"])
            self.assertEqual(set(self.table["stands"][kind]), {"up", "down"}, kind)

    def test_an_opening_lies_inside_its_way(self):
        for kind in self.table["kinds"]:
            anchor = {"way": kind}
            self.assertTrue(inside(shape.hole(anchor), shape.footprint(anchor)), kind)

    def test_every_number_is_positive(self):
        for name, value in self.table["numbers"].items():
            self.assertGreater(value, 0.0, name)

    def test_both_ways_out_have_a_place_and_a_stairwell(self):
        for direction in ("up", "down"):
            self.assertEqual(len(self.table["exits"][direction]["at"]), 2)
            self.assertEqual(len(self.table["stairwell"][direction]), 4)


class Reader(unittest.TestCase):
    def test_the_answers_follow_the_table_given(self):
        table = copy.deepcopy(shape.read())
        anchor = {"way": "ladder"}
        before = (shape.hole(anchor, table), shape.size_of(anchor, table), shape.mouth(anchor, table),
                  shape.exit_turn("up", {"facing": 90.0}, table), shape.stairwell_rect("down", {}, table))
        table["holes"]["ladder"]["from_back"] += 0.125
        table["sizes"]["ladder"][1] += 0.5
        table["numbers"]["mouth"] += 0.125
        table["exits"]["up"]["facing"] += 45.0
        table["stairwell"]["down"][2] += 1.0
        after = (shape.hole(anchor, table), shape.size_of(anchor, table), shape.mouth(anchor, table),
                 shape.exit_turn("up", {"facing": 90.0}, table), shape.stairwell_rect("down", {}, table))
        for old, new in zip(before, after):
            self.assertNotEqual(old, new)

    def test_a_stated_size_wins_over_the_kinds(self):
        self.assertEqual(shape.size_of({"way": "ladder", "size": [3.0, 4.0]}), (3.0, 4.0))
        self.assertEqual(shape.size_of({"way": "no such kind"}), shape.size_of({"way": "stairs"}))

    def test_a_turn_keeps_a_rectangles_size_at_a_quarter(self):
        offsets = shape.rect((-1.0, -2.0, 2.0, 4.0))
        quarter = shape.turned_rect(offsets, (0.0, 0.0, 0.0), shape.exit_turn("up", {"facing": 90.0}))
        self.assertAlmostEqual(quarter[2], 4.0, places=5)
        self.assertAlmostEqual(quarter[3], 2.0, places=5)
        self.assertEqual(shape.turned_rect(offsets, (0.0, 0.0, 0.0), 0.0), offsets)


class Keys(unittest.TestCase):
    def test_an_edit_of_the_table_moves_the_key_of_every_godot_step_that_reads_it(self):
        readers = {step: scripts for step, scripts in manifest.GODOT_CODE.items() if READER in manifest.gd_files(*scripts)}
        self.assertIn("ways", readers)
        self.assertIn("edges", readers)
        with tempfile.TemporaryDirectory() as project:
            held = os.path.join(project, shape.TABLE)
            os.makedirs(os.path.dirname(held))
            shutil.copy(os.path.join(ROOT, shape.TABLE), held)
            before = {step: manifest.key(manifest.godot_sums(scripts, project=project)) for step, scripts in readers.items()}
            with open(held, encoding="utf-8") as handle:
                text = handle.read()
            with open(held, "w", encoding="utf-8") as handle:
                handle.write(text.replace('"deck_width": ', '"deck_width": 1', 1))
            after = {step: manifest.key(manifest.godot_sums(scripts, project=project)) for step, scripts in readers.items()}
        for step in readers:
            self.assertNotEqual(before[step], after[step], step)

    def test_an_edit_of_the_table_moves_the_key_of_the_rooms_step(self):
        with tempfile.TemporaryDirectory() as project:
            for rel in transform_rooms.DATA:
                os.makedirs(os.path.dirname(os.path.join(project, rel)), exist_ok=True)
                shutil.copy(os.path.join(ROOT, rel), os.path.join(project, rel))
            before = transform_rooms.code(project)
            with open(os.path.join(project, shape.TABLE), "a", encoding="utf-8") as handle:
                handle.write("\n")
            self.assertNotEqual(before, transform_rooms.code(project))

    def test_a_python_step_that_reads_the_table_names_it_as_an_input(self):
        for step, entries in manifest.CODE.items():
            files = {os.path.relpath(path, ROOT).replace(os.sep, "/")
                     for path in manifest.code_files(*entries, stop=manifest.CODE_STOP.get(step, ()))}
            if PYTHON_READER in files:
                self.assertIn(shape.TABLE, manifest.INPUTS, step)


if __name__ == "__main__":
    unittest.main()
