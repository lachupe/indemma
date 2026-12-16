"""room.floor's read-back (docs/contracts/facts.json, Fable's review 2026-12-03): every bound the heights' story gives a floor is read back
from the floors the bake writes last (bake/tools/verify.py guarantee_faults(), heights.json story.guarantees from bake/land/story.py story_enforce()).

Several passes write a room's floor after the story (keep_statements, the water's levels, the frames' land, the planes); a later one
undoing an earlier one's guarantee (HS.706: the water's bank took a hand's floor down, FIX.533's ledge notch, FIX.607, FIX.618, FIX.366)
is a line of this list, kind by kind. Rules, not map state: the read-back's verdicts on a small baked folder, and that a bake's story
records its guarantees.

    python3 -m unittest tests.test_floor_guarantees
"""
# reads: world
import json
import os
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
os.environ.setdefault("PYTHONHASHSEED", "0")
from bake.tools import verify  # noqa: E402

HEIGHTS = os.path.join(ROOT, "data", "world", "heights.json")
KINDS = {"fall", "hill_face", "canyon_wall", "sea_cliff", "hand_drop", "hand_face_line", "kept_step", "flow"}


class ReadBack(unittest.TestCase):

    def test_each_bound_is_read_back_from_the_last_floors(self):
        doc = {"rooms": {"1": {"floor": 10.0}, "2": {"floor": 4.0}, "3": {"floor": 9.0}, "4": {"floor": 3.0}},
               "fixed": {"5": {"floor": 1.0}},
               "story": {"guarantees": [["hand_face_line", "1", "2", 6.0],      # 6.0 over: held
                                        ["fall", "3", "4", 6.5],                # 6.0 over, wants 6.5: broken
                                        ["kept_step", "1", "3", 1.0],           # 1.0 apart: held
                                        ["kept_step", "3", "4", 4.6],           # 6.0 apart: broken
                                        ["hill_face", "2", "5", 3.0],           # a fixed floor is a floor
                                        ["flow", "4", "3", 0.0],                # a river rising 6.0 downstream: broken
                                        ["fall", "1", "99", 1.0]]}}             # a room the bake wrote no floor for: not read
        with tempfile.TemporaryDirectory() as folder:
            with open(os.path.join(folder, "heights.json"), "w") as handle:
                json.dump(doc, handle)
            got = verify.guarantee_faults(folder)
        self.assertEqual({k: (held, len(broken)) for k, (held, broken) in got.items()},
                         {"fall": (0, 1), "flow": (0, 1), "hand_face_line": (1, 0), "hill_face": (1, 0), "kept_step": (1, 1)})
        self.assertIn("3-4", got["fall"][1][0])

    def test_a_bake_without_guarantees_reads_nothing(self):
        with tempfile.TemporaryDirectory() as folder:
            with open(os.path.join(folder, "heights.json"), "w") as handle:
                json.dump({"rooms": {}, "story": {}}, handle)
            self.assertEqual(verify.guarantee_faults(folder), {})


class Baked(unittest.TestCase):

    def test_the_bake_records_its_guarantees(self):
        """After a bake with this change: the story's guarantees are in heights.json, of the known kinds, each [kind, upper, lower, need]."""
        if not os.path.exists(HEIGHTS):
            self.skipTest("no baked heights.json in this checkout")
        with open(HEIGHTS, encoding="utf-8") as handle:
            story = json.load(handle).get("story") or {}
        if "guarantees" not in story:
            self.skipTest("a bake from before room.floor's read-back")
        rows = story["guarantees"]
        self.assertTrue(rows, "the story gave no bound at all")
        self.assertEqual({r[0] for r in rows} - KINDS, set())
        self.assertTrue(all(len(r) == 4 and isinstance(r[3], (int, float)) for r in rows))


if __name__ == "__main__":
    unittest.main()
