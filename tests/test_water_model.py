"""bake/water/water_model.py (BAKE.3 step 2b): a step's kind by its drop, WaterSheet.is_fall(), the one writer of water.bin / water.json, and the
shipped water.json held to the rule."""
# reads: world
import json
import os
import re
import sys
import unittest
import zlib

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.water import water_model  # noqa: E402
from bake.shared.world_io import WorldFolder, read_runs  # noqa: E402

WORLD = os.path.join(ROOT, "data", "world")


class StepKind(unittest.TestCase):
    def test_the_kind_by_the_drop(self):
        self.assertEqual(water_model.step_kind(0.0), "foam")
        self.assertEqual(water_model.step_kind(water_model.CASCADE_LEAST - 1e-9), "foam")
        self.assertEqual(water_model.step_kind(water_model.CASCADE_LEAST), "cascade")
        self.assertEqual(water_model.step_kind(water_model.FALL_LEAST - 1e-9), "cascade")
        self.assertEqual(water_model.step_kind(water_model.FALL_LEAST), "fall")
        self.assertEqual(water_model.step_kind(40.0), "fall")

    def test_a_fall_is_named_or_a_curtain(self):
        self.assertTrue(water_model.is_fall({"drop": 1.2, "named": True}))
        self.assertFalse(water_model.is_fall({"drop": 1.19, "named": True}))
        self.assertFalse(water_model.is_fall({"drop": 2.9, "named": False, "across": True}))
        self.assertTrue(water_model.is_fall({"drop": 3.0, "named": False, "across": True}))
        self.assertFalse(water_model.is_fall({"drop": 5.0, "named": False, "across": False}))

    def test_no_other_module_keeps_the_numbers(self):
        for path in ("bake/water/water_bake.py", "bake/tools/water_spikes.py", "bake/water/water_spikes.py", "bake/tools/landmarks.py", "bake/planes/planes_faces_stage.py"):
            with open(os.path.join(ROOT, path)) as handle:
                text = handle.read()
            for line in text.splitlines():
                code = line.split("#")[0].replace(" ", "")
                self.assertFalse(code.startswith(("CASCADE_LEAST=", "FALL_LEAST=", "FALL_CURTAIN=")), "%s keeps a number: %s" % (path, line))
            self.assertNotIn('"foam" if drop <', text, "%s decides a step's kind itself" % path)


class Writer(unittest.TestCase):
    def test_the_runs_and_the_document_as_the_bake_writes_them(self):
        import tempfile
        runs = np.array([[0, 3, 4, 1], [2, 0, 7, 2]], np.int32)
        doc = {"reaches": [], "steps": []}
        with tempfile.TemporaryDirectory() as folder:
            world = WorldFolder(folder)
            water_model.write_runs(world, runs, 9)
            water_model.write_document(world, doc, end="\n", separators=(",", ":"))
            self.assertEqual(read_runs(folder).tolist(), runs.tolist())
            self.assertEqual(world.read_text("water.json"), '{"reaches":[],"steps":[]}\n')
            with open(os.path.join(folder, "water.bin"), "rb") as handle:
                self.assertEqual(zlib.compress(runs.tobytes(), 9), handle.read())


@unittest.skipUnless(os.path.exists(os.path.join(WORLD, "water.json")), "no baked world in this checkout")
class Shipped(unittest.TestCase):
    def test_every_step_of_the_shipped_water_is_of_its_kind(self):
        with open(os.path.join(WORLD, "water.json")) as handle:
            doc = json.load(handle)
        wrong = [(s["upper"], s["lower"], s["drop"], s["kind"]) for s in doc["steps"] if water_model.step_kind(float(s["drop"])) != s["kind"]]
        self.assertEqual(wrong, [], "steps whose kind is not step_kind(drop): %s" % wrong[:5])

    def test_a_step_is_classed_by_the_drop_it_ships(self):
        # a drop a hair under a bound is the bound once shipped: its kind must be the shipped value's (h's 3180/3187, 0.2996 as foam)
        for exact in (water_model.CASCADE_LEAST - 0.0004, water_model.FALL_LEAST - 0.0004, 0.29951, 1.19951):
            shipped = water_model.step_drop(exact)
            self.assertEqual(water_model.step_kind(shipped), water_model.step_kind(float(json.loads(json.dumps(shipped)))))
            self.assertEqual(shipped, round(exact, water_model.DROP_DIGITS))

    def test_every_step_writer_ships_step_drop(self):
        # the source of the class: a writer that rounds a step's drop itself (or classes it by its own bounds) ships a kind its drop
        # does not have; every step writer takes the drop from water_model.step_drop and the kind from step_kind
        root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
        stray = []
        for name in (os.path.join("bake", "water", "water_bake.py"), os.path.join("bake", "planes", "planes_faces.py"), os.path.join("bake/planes/planes_faces_stage.py")):
            with open(os.path.join(root, name)) as handle:
                text = handle.read()
            stray += ["%s: %s" % (name, m) for m in re.findall(r'"drop": round\(drop[^)]*\)|drop < 0\.3 else', text)]
        self.assertEqual(stray, [])


if __name__ == "__main__":
    unittest.main()


class Recount(unittest.TestCase):
    """water_model.recount(): each reach's points are the shipped labels' (the water stage counted before the planes stage drew its own
    water: 12583 read 16 with none, 117514 read 0 with 13)."""

    def test_points_follow_the_labels(self):
        doc = {"reaches": [{"id": 1, "points": 0}, {"id": 2, "points": 16}, {"id": 3}]}
        final = np.array([[1, 1, 0], [0, 0, 0]])
        water_model.recount(doc, final)
        self.assertEqual([r.get("points") for r in doc["reaches"]], [2, 0, None])
