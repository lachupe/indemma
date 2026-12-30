"""The near rule of a building front's model (FIX.797 slice 2, ADR 0215 section 1, bake/planes/building_size.py): rules any model satisfies, on
made-up bounds and the shipped catalogue; no room lists, no recorded sizes."""
from __future__ import annotations

import json
import os
import struct
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake.planes import building_size as bs  # noqa: E402
from bake.inputs import folk  # noqa: E402

MADE = [(1.0, 1.0, 1.0), (10.4, 11.1, 8.7), (7.2, 5.52, 5.64), (0.5, 2.0, 0.4), (12.8, 4.4, 6.1), (30.0, 8.0, 2.0)]


class ModelFiles(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.file = Path(tmp.name, "assets", "house.glb")
        self.file.parent.mkdir()
        self.path = "res://assets/house.glb"
        self.enterContext(mock.patch.object(bs, "ROOT", tmp.name))
        self.enterContext(mock.patch.object(bs, "BOUNDS", {}))

    def test_missing_model_names_the_file_and_is_not_cached(self):
        with self.assertRaises(FileNotFoundError) as error:
            bs.model_size(self.path)
        self.assertEqual(error.exception.filename, str(self.file))
        self.assertNotIn(self.path, bs.BOUNDS)

    def write_model(self, **doc):
        data = json.dumps({"asset": {"version": "2.0"}, **doc}).encode()
        data += b" " * (-len(data) % 4)
        self.file.write_bytes(struct.pack("<4sIII4s", b"glTF", 2, 20 + len(data), len(data), b"JSON") + data)

    def test_empty_scene_has_no_size(self):
        self.write_model(scenes=[{}])
        self.assertIsNone(bs.model_size(self.path))

    def test_cached_bounds_do_not_hide_a_missing_model(self):
        from bake.side_pieces import side_kits
        self.write_model(scenes=[{"nodes": [0]}], nodes=[{"mesh": 0, "scale": [2, 1, 1]}],
                         meshes=[{"primitives": [{"attributes": {"POSITION": 0}}]}],
                         accessors=[{"min": [0, 0, 0], "max": [1, 2, 3]}])
        self.enterContext(mock.patch.object(side_kits, "HERE", str(self.file.parent.parent)))
        self.enterContext(mock.patch.object(side_kits, "_BOXES", {}))
        self.assertEqual(bs.model_size(self.path), (2, 2, 3))
        self.assertEqual(side_kits.box("house"), ([0, 0, 0], [1, 2, 3]))
        self.file.unlink()
        for read, key in ((bs.model_size, self.path), (side_kits.box, "house")):
            with self.subTest(reader=read), self.assertRaises(FileNotFoundError) as error:
                read(key)
            self.assertEqual(error.exception.filename, str(self.file))

    def test_the_sizes_kept_for_the_store_are_never_the_answer(self):
        from bake.side_pieces import side_kits
        self.write_model(scenes=[{"nodes": [0]}], nodes=[{"mesh": 0}], meshes=[{"primitives": [{"attributes": {"POSITION": 0}}]}],
                         accessors=[{"min": [0, 0, 0], "max": [1, 2, 3]}])
        self.enterContext(mock.patch.object(side_kits, "HERE", str(self.file.parent.parent)))
        self.enterContext(mock.patch.object(side_kits, "_BOXES", {"house": "kept"}))
        bs.BOUNDS[self.path] = "kept"
        self.assertEqual(bs.model_size(self.path), (1, 2, 3))
        self.assertEqual(side_kits.box("house"), ([0, 0, 0], [1, 2, 3]))
        self.assertEqual((bs.BOUNDS[self.path], side_kits._BOXES["house"]), ((1, 2, 3), ([0, 0, 0], [1, 2, 3])))

    def test_invalid_model_is_not_an_empty_scene(self):
        self.file.write_bytes(b"broken")
        with self.assertRaisesRegex(ValueError, "house.glb"):
            bs.model_size(self.path)


class Near(unittest.TestCase):
    def test_uniform_and_within_the_plot_the_storeys_and_the_door(self):
        for made in MADE:
            for door in (None, 1.0, 2.5):
                for storeys in (1, 2, 3):
                    for word in ("", "hobbit", "elven", "troll"):
                        for plot in (bs.PLOT, (8.0, 16.0), (16.0, 6.0)):
                            w, d, h = bs.near_size(made, door, storeys, word, plot)
                            s = w / made[0]
                            self.assertAlmostEqual(d / made[2], s, delta=0.01 / min(made[2], 1.0) + 0.01, msg="never stretched")
                            self.assertAlmostEqual(h / made[1], s, delta=0.01 / min(made[1], 1.0) + 0.01)
                            self.assertLessEqual(w, bs.NEAR_SHARE * plot[0] + 0.01, "0.8 of the plot along")
                            self.assertLessEqual(d, bs.NEAR_SHARE * plot[1] + 0.01, "0.8 of the plot beyond")
                            size = folk.size_of(word)
                            self.assertLessEqual(h, min(bs.TALLEST, storeys * size["storey"] + size["rise"]) + 0.01, "its storeys' height")
                            if door:
                                self.assertLessEqual(door * s, size["door_tall"][1] + 0.01, "no door taller than its folk's")

    def test_a_folk_sizes_the_same_model_differently(self):
        made, door = (7.2, 5.5, 5.6), 2.3
        self.assertLess(bs.near_size(made, door, 1, "hobbit")[0], bs.near_size(made, door, 1, "")[0])
        self.assertLess(bs.near_size(made, door, 1, "")[0], bs.near_size(made, door, 1, "troll")[0])

    def test_storeys_by_how_tall_the_model_stands_over_its_door(self):
        self.assertEqual(bs.storeys_over_door(5.5, 2.3), 1)
        self.assertEqual(bs.storeys_over_door(11.1, 3.0), 2)
        self.assertEqual(bs.storeys_over_door(12.0, 1.8), 3)
        self.assertEqual(bs.storeys_over_door(12.0, None), 1, "no door: one storey, never taller than today")

    def test_the_plot_is_the_door_rooms_side(self):
        plates = {"1": {"part": [8.0, 12.0]}}
        self.assertEqual(bs.plot_of({"room": "1", "side": "n"}, plates), (8.0, bs.PLOT[1]))
        self.assertEqual(bs.plot_of({"room": "1", "side": "e"}, plates), (12.0, bs.PLOT[1]))
        self.assertEqual(bs.plot_of({"room": "2", "side": "e"}, plates), bs.PLOT)

    def test_every_catalogued_house_reads(self):
        # every house piece of the catalogue has the facts the rule needs; a measured file at another size keeps its door's share
        for name, rec in bs._records().items():
            if "/meshy-houses/" not in str(rec.get("path", "")):
                continue
            facts = bs.facts_of(name)
            self.assertTrue(facts, name)
            big = tuple(v * 2.0 for v in facts["made"])
            self.assertEqual(bs.near_of(facts, "", bs.PLOT, big), bs.near_of(facts, "", bs.PLOT), "%s: a file made twice as large is drawn the same" % name)
            self.assertTrue(not facts["folk"] or folk.folk_of(facts["folk"]), "%s: its folk is a row of the table" % name)


if __name__ == "__main__":
    unittest.main()
